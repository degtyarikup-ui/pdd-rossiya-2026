#!/usr/bin/env python3
"""Generate 5 genuinely distinct multi-genre looping BGM tracks for Drive.

"Авторадио по сезонам" — every biome gets its own authentic genre, tempo,
groove, harmony, and bespoke instrument synthesis (plus Ardour WAV stems
AND multi-track Standard MIDI files for remixing with VST/LV2 plugins):

  1. summer    -> drive_bgm_summer.ogg  (116 BPM, 24 bars, Em)   Sunny Pop-Funk / Indie Drive
  2. autumn    -> drive_bgm_autumn.ogg  ( 92 BPM, 24 bars, Dm)   Golden Lo-Fi Hip-Hop / Jazz-Hop
  3. winter    -> drive_bgm_winter.ogg  (168 BPM, 32 bars, F#m)  Liquid DnB / Arctic Breakbeat
  4. neon_rain -> drive_bgm_night.ogg   (104 BPM, 24 bars, Cm)   Dark Synthwave / Midtempo Cyberpunk
  5. vice_city -> drive_bgm_vice.ogg    (136 BPM, 32 bars, Dm)   Blazing Drift Phonk (808 cowbell + slides)

Outputs:
  - game_godot/drive_sfx/drive_bgm_<slug>.ogg (Vorbis -q:a 4, strictly < 3 MB each)
  - output/drive_bgm_ardour/<slug>/ (git-ignored master WAV, 5 WAV stems, .mid, README_ARDOUR.txt)
"""
from __future__ import annotations

import math
import struct
import subprocess
import wave
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np

SR = 44100
PPQN = 480
ROOT = Path(__file__).resolve().parents[2]
SFX_DIR = ROOT / "game_godot" / "drive_sfx"
ARDOUR_ROOT = ROOT / "output" / "drive_bgm_ardour"
MAX_OGG_BYTES = 3 * 1024 * 1024


# --- MIDI Type 1 writer (pure Python, zero external dependencies) ---

@dataclass
class MidiNote:
    channel: int   # 0..15 (drums = 9)
    pitch: int     # 0..127
    velocity: int  # 1..127
    start_tick: int
    dur_tick: int


@dataclass
class MidiData:
    bpm: float
    bars: int
    title: str
    tracks: dict[str, list[MidiNote]] = field(default_factory=dict)

    def add(self, track_name: str, channel: int, pitch: int, vel: int, start_beat: float, dur_beat: float) -> None:
        lst = self.tracks.setdefault(track_name, [])
        st = max(0, int(round(start_beat * PPQN)))
        dt = max(12, int(round(dur_beat * PPQN)))
        lst.append(MidiNote(
            channel=max(0, min(15, channel)),
            pitch=max(0, min(127, int(pitch))),
            velocity=max(1, min(127, int(vel))),
            start_tick=st,
            dur_tick=dt,
        ))


def _vlq(value: int) -> bytes:
    value = max(0, int(value))
    out = [value & 0x7F]
    value >>= 7
    while value:
        out.append((value & 0x7F) | 0x80)
        value >>= 7
    out.reverse()
    return bytes(out)


def _midi_chunk(tag: bytes, payload: bytes) -> bytes:
    return tag + struct.pack(">I", len(payload)) + payload


def write_midi_file(path: Path, midi: MidiData) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    us_per_beat = int(round(60_000_000.0 / midi.bpm))

    # Track 0: tempo + time signature + title
    t0 = bytearray()
    name_bytes = midi.title.encode("ascii", "replace")
    t0 += b"\x00\xFF\x03" + _vlq(len(name_bytes)) + name_bytes
    t0 += b"\x00\xFF\x58\x04\x04\x02\x18\x08"  # 4/4
    t0 += b"\x00\xFF\x51\x03" + struct.pack(">I", us_per_beat)[1:]
    t0 += b"\x00\xFF\x2F\x00"
    chunks = [_midi_chunk(b"MTrk", bytes(t0))]

    loop_end_tick = midi.bars * 4 * PPQN
    for tname, notes in midi.tracks.items():
        events: list[tuple[int, int, bytes]] = []
        for n in notes:
            st = n.start_tick % loop_end_tick
            en = min(loop_end_tick, st + n.dur_tick)
            if en <= st:
                en = min(loop_end_tick, st + 12)
            # note_off priority 0, note_on priority 1 at identical tick
            events.append((st, 1, bytes([0x90 | n.channel, n.pitch, n.velocity])))
            events.append((en, 0, bytes([0x80 | n.channel, n.pitch, 0])))
        events.sort(key=lambda e: (e[0], e[1]))

        tb = bytearray()
        nb = tname.encode("ascii", "replace")
        tb += b"\x00\xFF\x03" + _vlq(len(nb)) + nb
        prev_tick = 0
        for tick, _, msg in events:
            tb += _vlq(tick - prev_tick) + msg
            prev_tick = tick
        tb += _vlq(max(0, loop_end_tick - prev_tick)) + b"\xFF\x2F\x00"
        chunks.append(_midi_chunk(b"MTrk", bytes(tb)))

    header = _midi_chunk(b"MThd", struct.pack(">HHH", 1, len(chunks), PPQN))
    path.write_bytes(header + b"".join(chunks))


# --- Shared circular DSP primitives (exact zero-seam wrap-around) ---

def midi_hz(note: float) -> float:
    return 440.0 * (2.0 ** ((note - 69.0) / 12.0))


def lp_fft(x: np.ndarray, cutoff_hz: float, order: int = 2) -> np.ndarray:
    cutoff_hz = max(35.0, min(cutoff_hz, SR * 0.46))
    freqs = np.fft.rfftfreq(x.shape[0], d=1.0 / SR)
    h = 1.0 / (1.0 + (freqs / cutoff_hz) ** order)
    out = np.empty_like(x)
    for ch in range(2):
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch]) * h, n=x.shape[0])
    return out


def bp_fft(x: np.ndarray, lo_hz: float, hi_hz: float) -> np.ndarray:
    freqs = np.fft.rfftfreq(x.shape[0], d=1.0 / SR)
    h_lp = 1.0 / (1.0 + (freqs / max(60.0, hi_hz)) ** 4)
    h_hp = 1.0 - 1.0 / (1.0 + (freqs / max(25.0, lo_hz)) ** 4)
    h = h_lp * h_hp
    out = np.empty_like(x)
    for ch in range(2):
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch]) * h, n=x.shape[0])
    return out


def ping_pong_delay(x: np.ndarray, delay_s: float, feedback: float, mix: float, lo_hz: float = 320.0, hi_hz: float = 4800.0) -> np.ndarray:
    n = x.shape[0]
    d = int(round(delay_s * SR))
    wet = np.zeros_like(x)
    in_l, in_r = x[:, 0], x[:, 1]
    gain = 1.0
    for tap in range(1, 7):
        shift = (d * tap) % n
        gain *= feedback
        if tap % 2 == 1:
            wet[:, 0] += np.roll(in_r, shift) * gain
            wet[:, 1] += np.roll(in_l, shift) * gain
        else:
            wet[:, 0] += np.roll(in_l, shift) * gain
            wet[:, 1] += np.roll(in_r, shift) * gain
    return x + bp_fft(wet, lo_hz, hi_hz) * mix


def room_reverb(x: np.ndarray, mix: float = 0.24, lo_hz: float = 220.0, hi_hz: float = 5800.0, scale_t: float = 1.0) -> np.ndarray:
    n = x.shape[0]
    taps = [
        (0.029, 0.34, 0.10),
        (0.043, 0.12, 0.32),
        (0.067, 0.26, 0.08),
        (0.097, 0.09, 0.24),
        (0.139, 0.20, 0.06),
        (0.193, 0.07, 0.18),
        (0.263, 0.14, 0.12),
        (0.347, 0.10, 0.14),
    ]
    wet = np.zeros_like(x)
    for dt, gl, gr in taps:
        s = int(round(dt * scale_t * SR)) % n
        wet[:, 0] += np.roll(x[:, 0], s) * gl + np.roll(x[:, 1], (s + 41) % n) * (gr * 0.5)
        wet[:, 1] += np.roll(x[:, 1], s) * gr + np.roll(x[:, 0], (s + 59) % n) * (gl * 0.5)
    return x + bp_fft(wet, lo_hz, hi_hz) * mix


def add_wrap(buf: np.ndarray, start_idx: int, clip: np.ndarray) -> None:
    n = buf.shape[0]
    length = clip.shape[0]
    if length >= n:
        buf += clip[:n]
        return
    start = start_idx % n
    end = start + length
    if end <= n:
        buf[start:end] += clip
    else:
        first = n - start
        buf[start:n] += clip[:first]
        buf[0:length - first] += clip[first:]


def bl_saw(phase: np.ndarray, harmonics: int = 10) -> np.ndarray:
    out = np.zeros_like(phase)
    for k in range(1, harmonics + 1):
        out += np.sin(2.0 * math.pi * k * phase) * (1.0 / k)
    return out * (2.0 / math.pi)


def bl_sq(phase: np.ndarray, harmonics: int = 9) -> np.ndarray:
    out = np.zeros_like(phase)
    for k in range(1, harmonics + 1, 2):
        out += np.sin(2.0 * math.pi * k * phase) * (1.0 / k)
    return out * (4.0 / math.pi)


# --- Common drum/instrument synth helpers ---

def mk_kick(f_end: float = 48.0, f_sweep: float = 115.0, decay: float = 8.5, click: float = 0.22, drive: float = 1.25, dur: float = 0.38) -> np.ndarray:
    length = int(dur * SR)
    t = np.arange(length, dtype=np.float64) / SR
    f = f_end + f_sweep * np.exp(-t * 32.0) + 55.0 * np.exp(-t * 150.0)
    ph = np.cumsum(f) / SR
    body = np.sin(2.0 * math.pi * ph) * np.exp(-t * decay)
    ck = np.sin(2.0 * math.pi * 2350.0 * t) * np.exp(-t * 185.0) * click
    env = np.minimum(1.0, t / 0.0022)
    m = np.tanh((body * 1.15 + ck) * env * drive) * 0.88
    return np.column_stack([m, m])


def mk_snare(rng: np.random.Generator, body_hz: float = 195.0, body_decay: float = 20.0, noise_decay: float = 15.0, lo: float = 420.0, hi: float = 9500.0, dur: float = 0.24, drive: float = 1.2) -> np.ndarray:
    length = int(dur * SR)
    t = np.arange(length, dtype=np.float64) / SR
    f = body_hz + 90.0 * np.exp(-t * 50.0)
    body = np.sin(2.0 * math.pi * np.cumsum(f) / SR) * np.exp(-t * body_decay) * 0.65
    nenv = np.minimum(1.0, t / 0.0018) * np.exp(-t * noise_decay)
    out = np.column_stack([
        body + rng.uniform(-1.0, 1.0, length) * nenv * 0.58,
        body + rng.uniform(-1.0, 1.0, length) * nenv * 0.58,
    ])
    return np.tanh(bp_fft(out, lo, hi) * drive) * 0.54


def mk_rim(hz: float = 440.0, wood_hz: float = 1650.0) -> np.ndarray:
    length = int(0.08 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    s = np.sin(2.0 * math.pi * hz * t) * np.exp(-t * 78.0) * 0.62 + np.sin(2.0 * math.pi * wood_hz * t) * np.exp(-t * 140.0) * 0.44
    m = np.tanh(s * 1.35) * 0.38
    return np.column_stack([m, m])


def mk_hat(rng: np.random.Generator, dur: float, decay: float, bright: float = 1.0, lo: float = 4400.0, hi: float = 14800.0) -> np.ndarray:
    length = int(dur * SR)
    t = np.arange(length, dtype=np.float64) / SR
    env = np.minimum(1.0, t / 0.0015) * np.exp(-t * decay)
    out = np.zeros((length, 2), dtype=np.float64)
    for ch in range(2):
        n = rng.uniform(-1.0, 1.0, length)
        metal = (np.sin(2.0 * math.pi * 3420.0 * t) + np.sin(2.0 * math.pi * 5180.0 * t) + np.sin(2.0 * math.pi * 7620.0 * t)) * 0.08 * bright
        out[:, ch] = (n * 0.92 + metal) * env
    return bp_fft(out, lo, hi)


def mk_shaker(rng: np.random.Generator, lo: float = 5000.0, hi: float = 12200.0, gain: float = 0.18) -> np.ndarray:
    length = int(0.072 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    env = np.sin(np.pi * t / (length / SR)) ** 1.6
    out = np.column_stack([rng.uniform(-1.0, 1.0, length) * env, rng.uniform(-1.0, 1.0, length) * env])
    return bp_fft(out, lo, hi) * gain


def mk_clap(rng: np.random.Generator, lo: float = 650.0, hi: float = 7500.0) -> np.ndarray:
    length = int(0.22 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    out = np.zeros((length, 2), dtype=np.float64)
    for ch in range(2):
        noise = rng.uniform(-1.0, 1.0, length)
        env = np.zeros(length)
        for bt in (0.0, 0.010, 0.021, 0.032):
            dt = np.maximum(0.0, t - bt)
            env += np.where(t >= bt, np.exp(-dt * 120.0) * 0.62, 0.0)
        td = np.maximum(0.0, t - 0.025)
        env += np.where(t >= 0.025, np.exp(-td * 21.0) * 0.80, 0.0)
        out[:, ch] = noise * env
    return bp_fft(out, lo, hi) * 0.48


def karplus_strong_pluck(rng: np.random.Generator, hz: float, dur_s: float, damp: float = 0.992, mute: bool = False) -> np.ndarray:
    """Physically modeled plucked electric guitar string (clean funk Strat feel)."""
    length = int(round(dur_s * SR))
    period = max(8, int(round(SR / max(55.0, hz))))
    buf = rng.uniform(-1.0, 1.0, period)
    # Soften initial pick burst slightly for warm neck/bridge pickup tone
    buf = np.convolve(np.pad(buf, (1, 1), mode="wrap"), [0.25, 0.5, 0.25], mode="valid")
    out = np.empty(length, dtype=np.float64)
    d = 0.935 if mute else damp
    idx = 0
    prev = 0.0
    for i in range(length):
        cur = buf[idx]
        nxt = 0.5 * (cur + prev) * d
        buf[idx] = nxt
        prev = cur
        out[i] = cur
        idx = (idx + 1) % period
    # Apply subtle release fade
    fade = min(length, int(0.012 * SR))
    out[-fade:] *= np.linspace(1.0, 0.0, fade)
    return out


def mk_cowbell_808(hz: float, dur_s: float = 0.24) -> np.ndarray:
    """Authentic TR-808 Drift Phonk cowbell (classic 1.4815 harmonic pair)."""
    length = int(round(dur_s * SR))
    t = np.arange(length, dtype=np.float64) / SR
    sq1 = np.sign(np.sin(2.0 * math.pi * hz * t))
    sq2 = np.sign(np.sin(2.0 * math.pi * hz * 1.4815 * t))
    env_fast = np.exp(-t * 28.0) * 0.65
    env_body = np.exp(-t * 10.5) * 0.45
    env = np.minimum(1.0, t / 0.0012) * (env_fast + env_body)
    raw = (sq1 + sq2) * 0.5 * env
    # Resonant analog saturation gives that unmistakable Memphis cowbell bite
    shaped = np.tanh(raw * 1.85) * 0.72
    return np.column_stack([shaped, shaped])


def mk_sc_env(n: int, hit_positions: list[int], beat_s: float, depth: float = 0.55, rate: float = 10.0) -> np.ndarray:
    sc = np.ones(n, dtype=np.float64)
    blen = int(round(beat_s * SR))
    bt = np.arange(blen, dtype=np.float64) / SR
    curve = 1.0 - depth * np.exp(-bt * rate)
    hd = min(blen, int(0.004 * SR))
    curve[:hd] = np.linspace(1.0, curve[hd], hd)
    for pos in hit_positions:
        p = pos % n
        end = p + blen
        if end <= n:
            sc[p:end] = np.minimum(sc[p:end], curve)
    return sc


def make_track_spec_readme(biome: str, slug: str, genre: str, key_label: str, bpm: float, bars: int, loop_s: float) -> str:
    return (
        f"Drive BGM Stems + MIDI for Ardour — {biome} ({slug})\n"
        f"{'=' * 62}\n"
        f"Genre: {genre}\n"
        f"Tempo: {bpm:.0f} BPM | Time signature: 4/4 | Length: {bars} bars ({loop_s:.4f} s)\n"
        f"Key: {key_label}\n"
        "Format: 44.1 kHz, 16-bit PCM stereo WAV (seamless circular loop) + SMF Type 1 MIDI\n\n"
        "Import into Ardour:\n"
        f"1. Create a session at 44.1 kHz and set Tempo to {bpm:.0f} BPM (4/4).\n"
        "2. Drag 01_drums.wav .. 05_fx_ambience.wav onto stereo tracks at 01|01|0000.\n"
        f"3. Optional: import drive_bgm_{slug}.mid to replace/layer any part with VST/LV2 instruments.\n"
        f"4. Set Loop Range from 01|01|0000 to {bars + 1:02d}|01|0000 for seamless playback.\n"
        f"5. Export final loop as OGG Vorbis (< 3 MB) to:\n"
        f"   apps/russia/game_godot/drive_sfx/drive_bgm_{slug}.ogg\n"
    )


# ==============================================================================
# 1. SUMMER — Sunny Pop-Funk / Indie Drive (116 BPM, 24 bars, E minor / G major)
# ==============================================================================

def synth_summer_popfunk() -> tuple[float, int, str, str, list[np.ndarray], MidiData]:
    bpm, bars = 116.0, 24
    beat_s = 60.0 / bpm
    step_s = beat_s / 4.0
    bar_s = beat_s * 4.0
    n = int(round(bars * bar_s * SR))
    rng = np.random.default_rng(10101)
    midi = MidiData(bpm=bpm, bars=bars, title="Drive Summer Pop-Funk")

    # Em9 -> Cmaj7 -> Gmaj7 -> D6 / Am9 -> Em7 -> Cmaj7 -> B7sus4
    sec_a = [
        (40, [55, 59, 62, 66]),  # Em9
        (48, [55, 59, 60, 64]),  # Cmaj7
        (43, [54, 59, 62, 66]),  # Gmaj7
        (38, [54, 57, 59, 62]),  # D6
    ]
    sec_b = [
        (45, [55, 59, 60, 64]),  # Am9
        (40, [55, 59, 62, 64]),  # Em7
        (48, [55, 59, 60, 64]),  # Cmaj7
        (47, [54, 57, 59, 64]),  # B7sus4
    ]

    def prog(b: int) -> tuple[int, list[int]]:
        cyc = b % 16
        return sec_a[(b // 2) % 4] if cyc < 8 else sec_b[((b - 8) // 2) % 4]

    # Drums: live syncopated funk groove (NOT 4-on-the-floor!)
    drums = np.zeros((n, 2), dtype=np.float64)
    kick = mk_kick(54.0, 96.0, 9.8, 0.16, 1.18)
    snare = mk_snare(rng, 205.0, 21.0, 17.0, 380.0, 8800.0, 0.21)
    ch = mk_hat(rng, 0.055, 68.0, 0.72, 4200.0, 13200.0)
    oh = mk_hat(rng, 0.21, 15.0, 0.95, 4200.0, 13800.0)
    shaker = mk_shaker(rng, 5200.0, 12800.0, 0.20)
    kick_hits: list[int] = []
    kick_steps_a = [0, 6, 10]
    kick_steps_b = [0, 3, 6, 10, 14]

    for bar in range(bars):
        ks = kick_steps_a if bar % 2 == 0 else kick_steps_b
        is_fill = bar in (7, 15, 23)
        for s in ks:
            if is_fill and s >= 12:
                continue
            sw = 0.020 * step_s if (s % 2 == 1) else 0.0
            pos = int(round((bar * 16 + s) * step_s * SR + sw * SR))
            vel = 0.94 if s == 0 else 0.78
            add_wrap(drums, pos, kick * vel)
            kick_hits.append(pos)
            midi.add("Drums", 9, 36, int(vel * 118), bar * 4 + s * 0.25, 0.22)
        for s in (4, 12):
            pos = int(round((bar * 16 + s) * step_s * SR))
            add_wrap(drums, pos, snare * (0.94 if bar >= 4 else 0.78))
            midi.add("Drums", 9, 38, 108, bar * 4 + s * 0.25, 0.22)
        # Ghost snare hits for real drummer pocket
        for s in (7, 9, 15):
            if bar >= 4:
                sw = 0.024 * step_s
                pos = int(round((bar * 16 + s) * step_s * SR + sw * SR))
                add_wrap(drums, pos, snare * 0.22)
                midi.add("Drums", 9, 38, 42, bar * 4 + s * 0.25, 0.12)
        for s in range(16):
            sw = 0.026 * step_s if (s % 2 == 1) else 0.0
            pos = int(round((bar * 16 + s) * step_s * SR + sw * SR))
            if s == 14 and bar >= 4:
                add_wrap(drums, pos, oh * 0.24)
                midi.add("Drums", 9, 46, 86, bar * 4 + s * 0.25, 0.35)
            else:
                acc = 0.15 if s % 4 == 0 else (0.11 if s % 2 == 0 else 0.08)
                add_wrap(drums, pos, ch * acc)
                midi.add("Drums", 9, 42, int(acc * 520), bar * 4 + s * 0.25, 0.10)
            if bar >= 8:
                add_wrap(drums, pos, shaker * (0.65 if s % 2 == 0 else 1.0))
        if is_fill:
            for k, s in enumerate([12, 13, 14, 15]):
                pos = int(round((bar * 16 + s) * step_s * SR))
                add_wrap(drums, pos, snare * (0.48 + 0.14 * k))
                midi.add("Drums", 9, 38, 65 + 14 * k, bar * 4 + s * 0.25, 0.18)

    sc = mk_sc_env(n, kick_hits, beat_s, 0.44, 11.0)

    # Bouncy finger/slap electric bass
    bass = np.zeros((n, 2), dtype=np.float64)
    bpat = [
        (0.95, 0), (0.0, 0), (0.0, 0), (0.72, 0),
        (0.0, 0), (0.0, 0), (0.90, 12), (0.62, 10),
        (0.86, 0), (0.0, 0), (0.78, 7), (0.0, 0),
        (0.65, 0), (0.0, 0), (0.85, 12), (0.58, 7),
    ]
    blen = int(round(step_s * 1.45 * SR))
    tb = np.arange(blen, dtype=np.float64) / SR
    for bar in range(bars):
        root, _ = prog(bar)
        for s, (vel, offs) in enumerate(bpat):
            if vel <= 0.0:
                continue
            note = root + (offs if (bar >= 4 or offs == 0) else 0)
            hz = midi_hz(note)
            fund = np.sin(2.0 * math.pi * hz * tb) * 0.80
            h2 = np.sin(2.0 * math.pi * hz * 2.0 * tb) * np.exp(-tb * 14.0) * 0.40
            slap = np.sin(2.0 * math.pi * hz * 4.0 * tb) * np.exp(-tb * 28.0) * (0.28 if offs == 12 else 0.10)
            env = np.minimum(1.0, tb / 0.004) * np.exp(-tb * 8.6)
            mono = (fund + h2 + slap) * env * vel
            sw = 0.022 * step_s if (s % 2 == 1) else 0.0
            add_wrap(bass, int(round((bar * 16 + s) * step_s * SR + sw * SR)), np.column_stack([mono, mono]))
            midi.add("Bass", 0, note, int(vel * 112), bar * 4 + s * 0.25, 0.30)
    bass = lp_fft(bass, 860.0) * sc[:, None] * 0.48

    # Karplus-Strong clean funk rhythm guitar ("chicka-wacka" muted strums + bright chord skanks)
    guitar = np.zeros((n, 2), dtype=np.float64)
    # (step, is_muted)
    gpat = [(0, False), (2, True), (3, False), (6, False), (7, True), (10, False), (11, True), (14, False)]
    for bar in range(bars):
        _, notes = prog(bar)
        lvl = 0.62 if bar < 4 else (0.86 if bar < 16 else 0.96)
        for s, is_mute in gpat:
            dur = 0.11 if is_mute else 0.28
            strum_buf = np.zeros((int(round((dur + 0.04) * SR)), 2), dtype=np.float64)
            for idx, note in enumerate(notes):
                hz = midi_hz(note + 12)
                g_str = karplus_strong_pluck(rng, hz, dur, damp=0.989, mute=is_mute)
                offs = int(idx * 0.006 * SR)  # Slight upward/downward guitar strum stagger
                pan = 0.24 + 0.14 * idx
                end = min(strum_buf.shape[0], offs + g_str.shape[0])
                seg = g_str[:end - offs]
                strum_buf[offs:end, 0] += seg * (1.0 - pan) * 0.34
                strum_buf[offs:end, 1] += seg * pan * 0.34
                if not is_mute:
                    midi.add("FunkGuitar", 1, note + 12, int(lvl * 88), bar * 4 + s * 0.25, 0.35)
            sw = 0.022 * step_s if (s % 2 == 1) else 0.0
            add_wrap(guitar, int(round((bar * 16 + s) * step_s * SR + sw * SR)), strum_buf * lvl)
    guitar = room_reverb(bp_fft(guitar, 480.0, 5200.0), 0.22) * 0.62

    # Sunny Wurlitzer / summer brass-synth hook
    lead = np.zeros((n, 2), dtype=np.float64)
    hook_a = [(76, 0, 3), (79, 3, 3), (78, 6, 2), (74, 8, 4), (71, 12, 4), (72, 16, 4), (76, 20, 4), (79, 24, 6), (78, 30, 2)]
    hook_b = [(79, 0, 3), (83, 3, 3), (81, 6, 2), (79, 8, 4), (76, 12, 4), (74, 16, 3), (76, 19, 3), (79, 22, 2), (78, 24, 8)]
    for b0 in range(0, bars, 4):
        if b0 < 4:
            continue
        phrase = hook_a if (b0 % 16) < 8 else hook_b
        lvl = 0.72 if b0 < 12 else 0.94
        for note, s_off, s_len in phrase:
            l_samp = int(round(s_len * step_s * SR * 0.92))
            tl = np.arange(l_samp, dtype=np.float64) / SR
            hz = midi_hz(note)
            # Warm Wurlitzer tine + bright harmonic bark
            trem = 0.90 + 0.10 * np.sin(2.0 * math.pi * 5.2 * tl)
            mod = np.sin(2.0 * math.pi * hz * 6.0 * tl) * np.exp(-tl * 26.0) * 0.34
            sig = (np.sin(2.0 * math.pi * hz * tl + mod) * 0.72 + np.sin(2.0 * math.pi * hz * 2.0 * tl) * 0.24 * np.exp(-tl * 8.0))
            env = np.minimum(1.0, tl / 0.008) * np.exp(-tl * 3.0) * np.minimum(1.0, (l_samp / SR - tl) / 0.025)
            clip = sig * env * trem * lvl * 0.56
            pos = int(round((b0 * 16 + s_off) * step_s * SR))
            add_wrap(lead, pos, np.column_stack([clip * 0.85, clip * 1.0]))
            midi.add("WurlitzerHook", 2, note, int(lvl * 96), b0 * 4 + s_off * 0.25, s_len * 0.24)
    lead = room_reverb(ping_pong_delay(bp_fft(lead, 380.0, 4800.0), beat_s * 0.5, 0.34, 0.32), 0.24) * 0.65

    # Warm sunny tambourine / air ambience
    fx = np.zeros((n, 2), dtype=np.float64)
    down_len = int(1.6 * SR)
    td = np.arange(down_len, dtype=np.float64) / SR
    for bar in (0, 8, 16):
        ns = np.column_stack([rng.uniform(-1.0, 1.0, down_len), rng.uniform(-1.0, 1.0, down_len)])
        add_wrap(fx, int(round(bar * bar_s * SR)), bp_fft(ns * (np.minimum(1.0, td / 0.02) * np.exp(-td * 2.1))[:, None], 1100.0, 9200.0) * 0.16)
    fx = room_reverb(fx, 0.25)

    return bpm, bars, "E minor / G major", "Sunny Pop-Funk / Indie Drive", [drums, bass, guitar, lead, fx], midi


# ==============================================================================
# 2. AUTUMN — Golden Lo-Fi Hip-Hop / Jazz-Hop (92 BPM, 24 bars, D minor)
# ==============================================================================

def synth_autumn_lofi() -> tuple[float, int, str, str, list[np.ndarray], MidiData]:
    bpm, bars = 92.0, 24
    beat_s = 60.0 / bpm
    step_s = beat_s / 4.0
    bar_s = beat_s * 4.0
    n = int(round(bars * bar_s * SR))
    rng = np.random.default_rng(20202)
    midi = MidiData(bpm=bpm, bars=bars, title="Drive Autumn Lo-Fi Jazz-Hop")

    # Dm9 -> G13 -> Cmaj9 -> A7alt / Bbmaj7 -> Am7 -> Gm9 -> C13
    sec_a = [
        (38, [53, 57, 60, 64]),  # Dm9
        (43, [53, 59, 62, 64]),  # G13
        (36, [52, 55, 59, 62]),  # Cmaj9
        (45, [55, 58, 61, 64]),  # A7alt
    ]
    sec_b = [
        (46, [53, 57, 58, 62]),  # Bbmaj7
        (45, [55, 57, 60, 64]),  # Am7
        (43, [53, 57, 58, 62]),  # Gm9
        (48, [52, 55, 58, 62]),  # C13
    ]

    def prog(b: int) -> tuple[int, list[int]]:
        cyc = b % 16
        return sec_a[(b // 2) % 4] if cyc < 8 else sec_b[((b - 8) // 2) % 4]

    # Dusty boom-bap swung drums
    drums = np.zeros((n, 2), dtype=np.float64)
    kick = mk_kick(47.0, 82.0, 8.8, 0.08, 1.15, 0.34)
    snare = mk_snare(rng, 178.0, 22.0, 19.0, 280.0, 5200.0, 0.22, 1.1)
    rim = mk_rim(410.0, 1380.0)
    ch = mk_hat(rng, 0.055, 70.0, 0.25, 2800.0, 9200.0)
    kick_hits: list[int] = []
    for bar in range(bars):
        k_steps = [0, 7, 10] if bar % 2 == 0 else [0, 10, 14]
        for s in k_steps:
            # Heavy laid-back lo-fi pocket swing
            sw = 0.065 * step_s if (s % 2 == 1) else 0.0
            pos = int(round((bar * 16 + s) * step_s * SR + sw * SR))
            vel = 0.92 if s == 0 else 0.72
            add_wrap(drums, pos, kick * vel)
            kick_hits.append(pos)
            midi.add("Drums", 9, 36, int(vel * 112), bar * 4 + s * 0.25, 0.28)
        for s in (4, 12):
            pos = int(round((bar * 16 + s) * step_s * SR + 0.014 * SR))  # Slightly behind beat
            add_wrap(drums, pos, snare * 0.72)
            add_wrap(drums, pos, rim * 0.56)
            midi.add("Drums", 9, 38, 96, bar * 4 + s * 0.25, 0.24)
        for s in range(0, 16, 2):
            sw = 0.055 * step_s if (s % 4 == 2) else 0.0
            pos = int(round((bar * 16 + s) * step_s * SR + sw * SR))
            acc = 0.14 if s % 4 == 0 else 0.10
            add_wrap(drums, pos, ch * acc)
            midi.add("Drums", 9, 42, int(acc * 480), bar * 4 + s * 0.25, 0.14)
    drums = lp_fft(drums, 6800.0)

    sc = mk_sc_env(n, kick_hits, beat_s, 0.42, 7.5)

    # Deep warm muted upright / P-bass
    bass = np.zeros((n, 2), dtype=np.float64)
    blen = int(round(beat_s * 1.4 * SR))
    tb = np.arange(blen, dtype=np.float64) / SR
    for bar in range(bars):
        root, _ = prog(bar)
        for s, vel in ((0, 0.95), (6, 0.72), (10, 0.85)):
            note = root + (7 if s == 10 and bar % 2 == 1 else 0)
            hz = midi_hz(note)
            sig = (np.sin(2.0 * math.pi * hz * tb) * 0.88 + np.sin(2.0 * math.pi * hz * 2.0 * tb) * 0.22 * np.exp(-tb * 9.0))
            env = np.minimum(1.0, tb / 0.012) * np.exp(-tb * 3.8)
            sw = 0.05 * step_s if (s % 2 == 1) else 0.0
            m = sig * env * vel
            add_wrap(bass, int(round((bar * 16 + s) * step_s * SR + sw * SR)), np.column_stack([m, m]))
            midi.add("Bass", 0, note, int(vel * 102), bar * 4 + s * 0.25, 1.1)
    bass = lp_fft(bass, 360.0) * sc[:, None] * 0.56

    # Lush detuned Lo-Fi Rhodes electric piano with gentle tape wow/flutter
    chords = np.zeros((n, 2), dtype=np.float64)
    clen = int(round(bar_s * 1.05 * SR))
    tc = np.arange(clen, dtype=np.float64) / SR
    cenv = np.minimum(1.0, tc / 0.018) * np.exp(-tc * 1.45) * np.minimum(1.0, (bar_s * 1.05 - tc) / 0.08)
    for bar in range(bars):
        _, notes = prog(bar)
        # Re-attack gently on bar downbeat and syncopated 8th push
        for s_off, lvl in ((0, 0.95), (10, 0.58)):
            wow = 0.0028 * np.sin(2.0 * math.pi * 0.42 * tc + bar)
            cl = np.zeros(clen, dtype=np.float64)
            cr = np.zeros(clen, dtype=np.float64)
            for idx, note in enumerate(notes):
                hz = midi_hz(note)
                ph = np.cumsum(hz * (1.0 + wow)) / SR
                tine = np.sin(2.0 * math.pi * ph) * 0.80 + np.sin(2.0 * math.pi * ph * 2.0) * 0.16 * np.exp(-tc * 10.0)
                tine += np.sin(2.0 * math.pi * ph * 7.0) * 0.06 * np.exp(-tc * 24.0)
                pan = 0.28 + 0.44 * (idx / max(1, len(notes) - 1))
                cl += tine * (1.0 - pan) * 0.26
                cr += tine * pan * 0.26
                midi.add("LoFiRhodes", 1, note, int(lvl * 80), bar * 4 + s_off * 0.25, 1.8 if s_off == 0 else 1.1)
            add_wrap(chords, int(round((bar * 16 + s_off) * step_s * SR)), np.column_stack([cl, cr]) * cenv[:, None] * lvl)
    chords = room_reverb(bp_fft(chords, 180.0, 2900.0), 0.36, 220.0, 4200.0, 1.2) * (0.68 + 0.32 * sc)[:, None] * 0.54

    # Soft breathy jazz flute / mellow lo-fi melody
    lead = np.zeros((n, 2), dtype=np.float64)
    mel_a = [(74, 2, 4), (72, 6, 2), (69, 8, 6), (67, 16, 4), (69, 20, 4), (72, 24, 6), (70, 30, 2)]
    mel_b = [(77, 2, 4), (76, 6, 2), (72, 8, 4), (69, 12, 4), (70, 16, 4), (69, 20, 2), (67, 22, 2), (65, 24, 8)]
    for b0 in range(0, bars, 4):
        if b0 < 4:
            continue
        phrase = mel_a if (b0 % 16) < 8 else mel_b
        for note, s_off, s_len in phrase:
            l_s = int(round(s_len * step_s * SR * 0.96))
            tl = np.arange(l_s, dtype=np.float64) / SR
            hz = midi_hz(note)
            vib = np.sin(2.0 * math.pi * 4.8 * tl) * 0.004 * np.minimum(1.0, tl / 0.18)
            ph = np.cumsum(hz * (1.0 + vib)) / SR
            breath = rng.uniform(-1.0, 1.0, l_s) * np.exp(-tl * 8.0) * 0.05
            sig = np.sin(2.0 * math.pi * ph) * 0.82 + np.sin(2.0 * math.pi * ph * 2.0) * 0.10 + breath
            env = np.minimum(1.0, tl / 0.035) * np.minimum(1.0, (l_s / SR - tl) / 0.09)
            clip = sig * env * 0.42
            add_wrap(lead, int(round((b0 * 16 + s_off) * step_s * SR)), np.column_stack([clip * 0.88, clip]))
            midi.add("JazzFlute", 2, note, 84, b0 * 4 + s_off * 0.25, s_len * 0.24)
    lead = room_reverb(ping_pong_delay(bp_fft(lead, 340.0, 3400.0), beat_s * 0.75, 0.42, 0.36, 300.0, 3200.0), 0.34, 260.0, 4200.0) * 0.62

    # Warm circular vinyl crackle & dusty tape ambience
    fx = np.zeros((n, 2), dtype=np.float64)
    hiss = rng.normal(0.0, 0.008, (n, 2))
    pops_idx = rng.integers(0, n, size=int(bars * 7))
    hiss[pops_idx, 0] += rng.uniform(-0.12, 0.12, pops_idx.shape[0])
    hiss[pops_idx, 1] += rng.uniform(-0.12, 0.12, pops_idx.shape[0])
    fx = bp_fft(hiss, 900.0, 5600.0) * 0.55

    return bpm, bars, "D minor / F major", "Golden Lo-Fi Hip-Hop / Jazz-Hop", [drums, bass, chords, lead, fx], midi


# ==============================================================================
# 3. WINTER — Liquid DnB / Arctic Breakbeat (168 BPM, 32 bars, F# minor)
# ==============================================================================

def synth_winter_liquiddnb() -> tuple[float, int, str, str, list[np.ndarray], MidiData]:
    bpm, bars = 168.0, 32
    beat_s = 60.0 / bpm
    step_s = beat_s / 4.0
    bar_s = beat_s * 4.0
    n = int(round(bars * bar_s * SR))
    rng = np.random.default_rng(30303)
    midi = MidiData(bpm=bpm, bars=bars, title="Drive Winter Liquid DnB")

    # F#m9 -> Dmaj7 -> Aadd9 -> E6 / Bm9 -> F#m7 -> Dmaj7 -> C#7sus4
    sec_a = [
        (42, [57, 61, 64, 66, 68]),  # F#m9
        (38, [54, 57, 61, 62, 66]),  # Dmaj7
        (45, [57, 59, 61, 64, 69]),  # Aadd9
        (40, [56, 59, 61, 64, 68]),  # E6
    ]
    sec_b = [
        (47, [57, 59, 62, 66, 69]),  # Bm9
        (42, [54, 57, 61, 64, 69]),  # F#m7
        (38, [54, 57, 61, 62, 66]),  # Dmaj7
        (49, [56, 59, 61, 66, 68]),  # C#7sus4
    ]

    def prog(b: int) -> tuple[int, list[int]]:
        cyc = b % 16
        return sec_a[(b // 2) % 4] if cyc < 8 else sec_b[((b - 8) // 2) % 4]

    # Silky Liquid DnB breakbeat (kick 0, 10; crisp snare 4, 12; rolling ghosts 7, 9, 15)
    drums = np.zeros((n, 2), dtype=np.float64)
    kick = mk_kick(52.0, 128.0, 11.5, 0.24, 1.25, 0.28)
    snare = mk_snare(rng, 240.0, 26.0, 20.0, 520.0, 11500.0, 0.17, 1.22)
    ch = mk_hat(rng, 0.048, 76.0, 1.45, 5200.0, 16200.0)
    ride = mk_hat(rng, 0.16, 18.0, 1.75, 5600.0, 16500.0)
    kick_hits: list[int] = []

    for bar in range(bars):
        intro = bar < 4
        is_fill = bar in (7, 15, 23, 31)
        for s in (0, 10):
            if intro and s == 10:
                continue
            pos = int(round((bar * 16 + s) * step_s * SR))
            add_wrap(drums, pos, kick * (0.68 if intro else 0.90))
            kick_hits.append(pos)
            midi.add("Drums", 9, 36, 82 if intro else 112, bar * 4 + s * 0.25, 0.20)
        for s in (4, 12):
            pos = int(round((bar * 16 + s) * step_s * SR))
            add_wrap(drums, pos, snare * (0.52 if intro else 0.88))
            midi.add("Drums", 9, 38, 68 if intro else 108, bar * 4 + s * 0.25, 0.18)
        if not intro:
            for s in (7, 9, 15):
                pos = int(round((bar * 16 + s) * step_s * SR))
                add_wrap(drums, pos, snare * 0.28)
                midi.add("Drums", 9, 38, 48, bar * 4 + s * 0.25, 0.12)
        for s in range(0, 16, 2):
            pos = int(round((bar * 16 + s) * step_s * SR))
            add_wrap(drums, pos, ch * (0.14 if s % 4 == 2 else 0.09))
            midi.add("Drums", 9, 42, 72 if s % 4 == 2 else 52, bar * 4 + s * 0.25, 0.10)
            if bar >= 16 and s % 4 == 0:
                add_wrap(drums, pos, ride * 0.15)
                midi.add("Drums", 9, 51, 68, bar * 4 + s * 0.25, 0.30)
        if is_fill:
            for k, s in enumerate((12, 13, 14, 15)):
                pos = int(round((bar * 16 + s) * step_s * SR))
                add_wrap(drums, pos, snare * (0.45 + 0.14 * k))

    sc = mk_sc_env(n, kick_hits, beat_s * 0.75, 0.48, 12.0)

    # Pure velvety deep sustained sub-bass (half-time floating feel)
    bass = np.zeros((n, 2), dtype=np.float64)
    blen = int(round(bar_s * 2.0 * SR))
    tb = np.arange(blen, dtype=np.float64) / SR
    benv = np.minimum(1.0, tb / 0.04) * np.minimum(1.0, (bar_s * 2.0 - tb) / 0.06)
    for b0 in range(0, bars, 2):
        root, _ = prog(b0)
        hz = midi_hz(root - 12 if root > 45 else root)
        sub = np.sin(2.0 * math.pi * hz * tb) * 0.88 + np.sin(2.0 * math.pi * hz * 2.0 * tb) * 0.14
        m = sub * benv * (0.72 if b0 < 4 else 1.0)
        add_wrap(bass, int(round(b0 * bar_s * SR)), np.column_stack([m, m]))
        midi.add("SubBass", 0, root - 12 if root > 45 else root, 104, b0 * 4, 7.8)
    bass = lp_fft(bass, 210.0) * sc[:, None] * 0.56

    # Wide airy arctic atmosphere pad
    chords = np.zeros((n, 2), dtype=np.float64)
    plen = int(round(bar_s * 2.0 * SR))
    tp = np.arange(plen, dtype=np.float64) / SR
    penv = np.minimum(1.0, tp / 0.25) * np.minimum(1.0, (bar_s * 2.0 - tp) / 0.30)
    for b0 in range(0, bars, 2):
        _, notes = prog(b0)
        pl = np.zeros(plen, dtype=np.float64)
        pr = np.zeros(plen, dtype=np.float64)
        for idx, note in enumerate(notes):
            hz = midi_hz(note + (12 if idx >= 2 else 0))
            det = 0.0042 + 0.001 * (idx % 3)
            s1 = np.sin(2.0 * math.pi * hz * (1.0 - det) * tp) + 0.24 * bl_saw(hz * (1.0 - det) * tp, 4)
            s2 = np.sin(2.0 * math.pi * hz * (1.0 + det) * tp) + 0.24 * bl_saw(hz * (1.0 + det) * tp, 4)
            pan = 0.22 + 0.56 * (idx / max(1, len(notes) - 1))
            pl += (s1 * (1.0 - pan) + s2 * pan * 0.5) * 0.20
            pr += (s2 * pan + s1 * (1.0 - pan) * 0.5) * 0.20
            midi.add("FrostPad", 1, note, 68, b0 * 4, 7.8)
        add_wrap(chords, int(round(b0 * bar_s * SR)), np.column_stack([pl, pr]) * penv[:, None])
    chords = room_reverb(bp_fft(chords, 300.0, 5200.0), 0.42, 340.0, 7600.0, 1.35) * (0.58 + 0.42 * sc)[:, None] * 0.40

    # Shimmering crystalline celesta / EP arpeggio
    arp = np.zeros((n, 2), dtype=np.float64)
    alen = int(round(beat_s * 1.4 * SR))
    ta = np.arange(alen, dtype=np.float64) / SR
    aenv = np.minimum(1.0, ta / 0.003) * np.exp(-ta * 6.5)
    motif = [0, 2, 4, 3, 1, 4, 2, 3]
    for bar in range(bars):
        _, chord = prog(bar)
        steps = [0, 4, 8, 12] if bar < 8 else [0, 2, 4, 6, 8, 10, 12, 14]
        lvl = 0.58 if bar < 8 else 0.88
        for idx, s in enumerate(steps):
            note = chord[motif[(idx + bar) % len(motif)] % len(chord)] + 12 + (12 if bar >= 16 and idx % 3 == 2 else 0)
            hz = midi_hz(note)
            mod = np.sin(2.0 * math.pi * hz * 3.0 * ta) * np.exp(-ta * 24.0) * 0.58
            sig = (np.sin(2.0 * math.pi * hz * ta + mod) + 0.16 * np.sin(2.0 * math.pi * hz * 4.0 * ta) * np.exp(-ta * 18.0)) * aenv * lvl
            pan = 0.25 + 0.50 * (0.5 + 0.5 * math.sin(s * 0.85 + bar * 0.4))
            add_wrap(arp, int(round((bar * 16 + s) * step_s * SR)), np.column_stack([sig * (1.0 - pan), sig * pan]))
            midi.add("CelestaArp", 2, note, int(lvl * 88), bar * 4 + s * 0.25, 0.45)
    arp = room_reverb(ping_pong_delay(bp_fft(arp, 520.0, 9600.0), beat_s * 0.75, 0.50, 0.52, 480.0, 9200.0), 0.38, 420.0, 8600.0, 1.3) * 0.44

    # Frost wind shimmer FX
    fx = np.zeros((n, 2), dtype=np.float64)
    rlen = int(round(4.0 * bar_s * SR))
    tr = np.arange(rlen, dtype=np.float64) / (rlen - 1)
    for target in (16, 32):
        ns = np.column_stack([rng.uniform(-1.0, 1.0, rlen), rng.uniform(-1.0, 1.0, rlen)])
        env = (tr ** 2.2) * np.minimum(1.0, (1.0 - tr) / 0.04)
        add_wrap(fx, int(round(target * bar_s * SR)) - rlen, bp_fft(ns * env[:, None], 1400.0, 8800.0) * 0.18)
    fx = room_reverb(fx, 0.38, 500.0, 9000.0)

    return bpm, bars, "F# minor / A major", "Liquid DnB / Arctic Breakbeat", [drums, bass, chords, arp, fx], midi


# ==============================================================================
# 4. NEON RAIN — Dark Synthwave / Midtempo Cyberpunk (104 BPM, 24 bars, C minor)
# ==============================================================================

def synth_night_darksynth() -> tuple[float, int, str, str, list[np.ndarray], MidiData]:
    bpm, bars = 104.0, 24
    beat_s = 60.0 / bpm
    step_s = beat_s / 4.0
    bar_s = beat_s * 4.0
    n = int(round(bars * bar_s * SR))
    rng = np.random.default_rng(40404)
    midi = MidiData(bpm=bpm, bars=bars, title="Drive Night Dark Synthwave")

    # Cm9 -> Abmaj7 -> Fm9 -> G7#5 / Ebmaj7 -> Bb -> Cm9 -> G7sus4
    sec_a = [
        (36, [51, 55, 58, 62]),  # Cm9
        (44, [51, 56, 60, 63]),  # Abmaj7
        (41, [51, 53, 56, 60]),  # Fm9
        (43, [53, 55, 59, 63]),  # G7#5
    ]
    sec_b = [
        (39, [51, 55, 58, 62]),  # Ebmaj7
        (46, [53, 58, 62, 65]),  # Bb
        (36, [51, 55, 58, 62]),  # Cm9
        (43, [53, 55, 60, 62]),  # G7sus4
    ]

    def prog(b: int) -> tuple[int, list[int]]:
        cyc = b % 16
        return sec_a[(b // 2) % 4] if cyc < 8 else sec_b[((b - 8) // 2) % 4]

    # Heavy midtempo stomp kick + massive dark reverberant snare
    drums = np.zeros((n, 2), dtype=np.float64)
    kick = mk_kick(41.0, 112.0, 6.2, 0.20, 1.40, 0.44)
    snare = mk_snare(rng, 168.0, 14.0, 9.5, 220.0, 7800.0, 0.34, 1.38)
    snare = room_reverb(np.pad(snare, ((0, int(0.18 * SR)), (0, 0))), 0.42, 220.0, 5600.0, 1.35)
    ch = mk_hat(rng, 0.06, 62.0, 0.48, 3200.0, 11200.0)
    kick_hits: list[int] = []

    for bar in range(bars):
        for beat in range(4):
            pos = int(round((bar * 4 + beat) * beat_s * SR))
            add_wrap(drums, pos, kick * 0.96)
            kick_hits.append(pos)
            midi.add("Drums", 9, 36, 118, bar * 4 + beat, 0.35)
            if beat in (1, 3):
                add_wrap(drums, pos, snare * 0.78)
                midi.add("Drums", 9, 38, 114, bar * 4 + beat, 0.40)
        for s in range(0, 16, 2):
            pos = int(round((bar * 16 + s) * step_s * SR))
            add_wrap(drums, pos, ch * (0.14 if s % 4 == 2 else 0.09))
            midi.add("Drums", 9, 42, 72 if s % 4 == 2 else 52, bar * 4 + s * 0.25, 0.14)

    sc = mk_sc_env(n, kick_hits, beat_s, 0.66, 8.2)

    # Growling analog Moog-style dark 8th-note Reese bass
    bass = np.zeros((n, 2), dtype=np.float64)
    blen = int(round(step_s * 2.15 * SR))
    tb = np.arange(blen, dtype=np.float64) / SR
    for bar in range(bars):
        root, _ = prog(bar)
        for s in range(0, 16, 2):
            note = root + (12 if s == 14 and bar >= 8 else 0)
            hz = midi_hz(note)
            sub = np.sin(2.0 * math.pi * hz * tb) * 0.66
            s1 = bl_saw(np.cumsum(np.full(blen, hz * 1.009)) / SR, 10)
            s2 = bl_saw(np.cumsum(np.full(blen, hz * 0.991)) / SR, 10)
            env = np.minimum(1.0, tb / 0.006) * np.exp(-tb * 4.8)
            vel = 0.85 if s % 4 == 2 else 0.95
            add_wrap(bass, int(round((bar * 16 + s) * step_s * SR)), np.column_stack([(sub + s1 * 0.44) * env * vel, (sub + s2 * 0.44) * env * vel]))
            midi.add("ReeseBass", 0, note, int(vel * 112), bar * 4 + s * 0.25, 0.45)
    bass = np.tanh(lp_fft(bass, 560.0) * 1.35) * sc[:, None] * 0.48

    # Blade-Runner detuned analog brass/pad swells
    chords = np.zeros((n, 2), dtype=np.float64)
    plen = int(round(bar_s * 2.0 * SR))
    tp = np.arange(plen, dtype=np.float64) / SR
    penv = np.minimum(1.0, tp / 0.28) * np.minimum(1.0, (bar_s * 2.0 - tp) / 0.30)
    for b0 in range(0, bars, 2):
        _, notes = prog(b0)
        pl = np.zeros(plen, dtype=np.float64)
        pr = np.zeros(plen, dtype=np.float64)
        for idx, note in enumerate(notes):
            hz = midi_hz(note)
            det = 0.008 + 0.0015 * (idx % 3)
            s1 = bl_saw(hz * (1.0 - det) * tp, 8)
            s2 = bl_saw(hz * (1.0 + det) * tp, 8)
            pan = 0.22 + 0.56 * (idx / max(1, len(notes) - 1))
            pl += (s1 * (1.0 - pan) + s2 * pan * 0.55) * 0.20
            pr += (s2 * pan + s1 * (1.0 - pan) * 0.55) * 0.20
            midi.add("NoirBrassPad", 1, note, 84, b0 * 4, 7.6)
        add_wrap(chords, int(round(b0 * bar_s * SR)), np.column_stack([pl, pr]) * penv[:, None])
    chords = room_reverb(bp_fft(chords, 160.0, 2100.0), 0.42, 180.0, 4400.0, 1.4) * (0.42 + 0.58 * sc)[:, None] * 0.46

    # Brooding cyberpunk synth lead
    lead = np.zeros((n, 2), dtype=np.float64)
    lead_a = [(72, 0, 6), (70, 6, 2), (67, 8, 8), (68, 16, 6), (67, 22, 2), (63, 24, 8)]
    lead_b = [(75, 0, 6), (74, 6, 2), (70, 8, 8), (72, 16, 4), (74, 20, 4), (71, 24, 8)]
    for b0 in range(0, bars, 4):
        if b0 < 4:
            continue
        phrase = lead_a if (b0 % 16) < 8 else lead_b
        for note, s_off, s_len in phrase:
            l_s = int(round(s_len * step_s * SR * 0.96))
            tl = np.arange(l_s, dtype=np.float64) / SR
            hz = midi_hz(note)
            vib = np.sin(2.0 * math.pi * 4.5 * tl) * 0.0045 * np.minimum(1.0, tl / 0.22)
            ph1 = np.cumsum(hz * (1.0 + vib) * 1.006) / SR
            ph2 = np.cumsum(hz * (1.0 + vib) * 0.994) / SR
            sig = bl_saw(ph1, 8) * 0.54 + bl_sq(ph2, 6) * 0.34
            env = np.minimum(1.0, tl / 0.025) * np.minimum(1.0, (l_s / SR - tl) / 0.08)
            clip = sig * env * 0.48
            add_wrap(lead, int(round((b0 * 16 + s_off) * step_s * SR)), np.column_stack([clip * 0.92, clip]))
            midi.add("NoirLead", 2, note, 92, b0 * 4 + s_off * 0.25, s_len * 0.24)
    lead = room_reverb(ping_pong_delay(bp_fft(lead, 260.0, 4400.0), beat_s * 0.75, 0.50, 0.46, 260.0, 3800.0), 0.36, 220.0, 4800.0, 1.35) * 0.54

    # Soft dark rain/city drone texture
    fx = np.zeros((n, 2), dtype=np.float64)
    rain = np.column_stack([rng.normal(0.0, 0.025, n), rng.normal(0.0, 0.025, n)])
    fx = bp_fft(rain, 1200.0, 5200.0) * 0.42

    return bpm, bars, "C minor", "Dark Synthwave / Midtempo Cyberpunk", [drums, bass, chords, lead, fx], midi


# ==============================================================================
# 5. VICE CITY — Blazing Drift Phonk (136 BPM, 32 bars, D minor / Phrygian)
# ==============================================================================

def synth_vice_phonk() -> tuple[float, int, str, str, list[np.ndarray], MidiData]:
    bpm, bars = 136.0, 32
    beat_s = 60.0 / bpm
    step_s = beat_s / 4.0
    bar_s = beat_s * 4.0
    n = int(round(bars * bar_s * SR))
    rng = np.random.default_rng(50505)
    midi = MidiData(bpm=bpm, bars=bars, title="Drive Vice City Drift Phonk")

    # Dark Memphis Phonk progression: Dm -> Bb -> Gm -> A / Dm -> F -> Bb -> A7
    sec_a = [
        (38, [50, 53, 57]),  # Dm
        (34, [46, 50, 53]),  # Bb
        (43, [55, 58, 62]),  # Gm
        (33, [45, 49, 52]),  # A
    ]
    sec_b = [
        (38, [50, 53, 57]),  # Dm
        (41, [53, 57, 60]),  # F
        (34, [46, 50, 53]),  # Bb
        (33, [45, 49, 55]),  # A7
    ]

    def prog(b: int) -> tuple[int, list[int]]:
        cyc = b % 16
        return sec_a[(b // 2) % 4] if cyc < 8 else sec_b[((b - 8) // 2) % 4]

    # Clipped Phonk kick + snappy Memphis trap snare/clap + razor rolling trap hats & triplet bursts!
    drums = np.zeros((n, 2), dtype=np.float64)
    kick = mk_kick(46.0, 145.0, 10.5, 0.34, 1.85, 0.30)
    snare = mk_snare(rng, 210.0, 22.0, 18.0, 360.0, 11800.0, 0.22, 1.55)
    clap = mk_clap(rng, 780.0, 9200.0)
    ch = mk_hat(rng, 0.042, 85.0, 1.35, 5400.0, 16500.0)
    oh = mk_hat(rng, 0.16, 20.0, 1.5, 5200.0, 16500.0)
    kick_hits: list[int] = []

    for bar in range(bars):
        breakdown = 16 <= bar < 20
        is_fill = bar in (7, 15, 19, 31)
        k_steps = [0, 3, 6, 10] if (bar % 2 == 0) else [0, 6, 10, 14]
        for s in k_steps:
            if breakdown and s != 0:
                continue
            pos = int(round((bar * 16 + s) * step_s * SR))
            add_wrap(drums, pos, kick * 0.96)
            kick_hits.append(pos)
            midi.add("Drums", 9, 36, 124, bar * 4 + s * 0.25, 0.22)
        # Half-time trap snare/clap backbeat on beat 3 (step 8) + crisp accent on step 12 in drop
        sn_steps = [8] if breakdown else [4, 12] if bar >= 20 else [8]
        for s in sn_steps:
            pos = int(round((bar * 16 + s) * step_s * SR))
            add_wrap(drums, pos, snare * 0.92)
            add_wrap(drums, pos, clap * 0.56)
            midi.add("Drums", 9, 38, 120, bar * 4 + s * 0.25, 0.22)
        # Razor-sharp trap hi-hats + signature 32nd-note / triplet rolls
        for s in range(16):
            if breakdown and s % 2 == 1:
                continue
            pos = int(round((bar * 16 + s) * step_s * SR))
            if s == 6 and not breakdown:
                add_wrap(drums, pos, oh * 0.24)
                midi.add("Drums", 9, 46, 98, bar * 4 + s * 0.25, 0.28)
            else:
                acc = 0.19 if s % 4 == 0 else (0.14 if s % 2 == 0 else 0.10)
                add_wrap(drums, pos, ch * acc)
                midi.add("Drums", 9, 42, int(acc * 580), bar * 4 + s * 0.25, 0.08)
        if not breakdown and (bar % 2 == 1):
            # Signature fast Phonk hi-hat roll burst at beat 4
            for r in range(6):
                rpos = int(round((bar * 16 + 12) * step_s * SR + r * (step_s * 0.5) * SR))
                add_wrap(drums, rpos, ch * (0.14 + 0.02 * r))
                midi.add("Drums", 9, 42, 86 + r * 6, bar * 4 + 3.0 + r * 0.125, 0.08)
        if is_fill:
            for k in range(4):
                pos = int(round((bar * 16 + 12 + k) * step_s * SR))
                add_wrap(drums, pos, snare * (0.58 + 0.15 * k))
                midi.add("Drums", 9, 38, 76 + k * 14, bar * 4 + (12 + k) * 0.25, 0.14)

    sc = mk_sc_env(n, kick_hits, beat_s * 0.8, 0.72, 11.5)

    # Massive distorted 808 sub-bass with pitch glides/slides!
    bass = np.zeros((n, 2), dtype=np.float64)
    for bar in range(bars):
        root, _ = prog(bar)
        events = [(0, 6, 0, 0), (6, 4, 0, 12 if bar >= 8 else 0), (10, 6, 0, -5 if bar % 4 == 3 else 0)]
        for s_off, s_len, semi_a, semi_b in events:
            blen = int(round(s_len * step_s * SR * 0.98))
            tb = np.arange(blen, dtype=np.float64) / SR
            f0 = midi_hz(root + semi_a)
            f1 = midi_hz(root + semi_b)
            # Smooth exponential glide during the last 35% of the note
            gt = np.clip((tb / max(0.05, tb[-1]) - 0.65) / 0.35, 0.0, 1.0)
            freq = f0 * ((f1 / f0) ** gt)
            ph = np.cumsum(freq) / SR
            sub = np.sin(2.0 * math.pi * ph) + 0.24 * np.sin(2.0 * math.pi * ph * 2.0)
            env = np.minimum(1.0, tb / 0.004) * np.exp(-tb * 2.1)
            # Heavy phonk saturation makes 808 punch on phone speakers too!
            grit = np.tanh(sub * env * 2.55) * 0.68
            pos = int(round((bar * 16 + s_off) * step_s * SR))
            add_wrap(bass, pos, np.column_stack([grit, grit]))
            midi.add("808Bass", 0, root + semi_a, 120, bar * 4 + s_off * 0.25, s_len * 0.24)
    bass = lp_fft(bass, 420.0) * sc[:, None] * 0.72

    # Menacing dark Memphis choir/synth stab pad
    chords = np.zeros((n, 2), dtype=np.float64)
    plen = int(round(bar_s * 2.0 * SR))
    tp = np.arange(plen, dtype=np.float64) / SR
    penv = np.minimum(1.0, tp / 0.16) * np.minimum(1.0, (bar_s * 2.0 - tp) / 0.22)
    for b0 in range(0, bars, 2):
        _, notes = prog(b0)
        pl = np.zeros(plen, dtype=np.float64)
        pr = np.zeros(plen, dtype=np.float64)
        for idx, note in enumerate(notes):
            hz = midi_hz(note)
            s1 = bl_saw(hz * 0.993 * tp, 6)
            s2 = bl_saw(hz * 1.007 * tp, 6)
            pl += (s1 * 0.7 + s2 * 0.3) * 0.18
            pr += (s2 * 0.7 + s1 * 0.3) * 0.18
            midi.add("MemphisPad", 1, note, 74, b0 * 4, 7.6)
        add_wrap(chords, int(round(b0 * bar_s * SR)), np.column_stack([pl, pr]) * penv[:, None])
    chords = room_reverb(bp_fft(chords, 210.0, 1800.0), 0.38, 220.0, 3200.0, 1.3) * (0.44 + 0.56 * sc)[:, None] * 0.34

    # Iconic TR-808 Drift Phonk COWBELL lead riff (double-octave drop on bars 20..31!)
    cowbell = np.zeros((n, 2), dtype=np.float64)
    # Catchy menacing D-minor Phrygian cowbell riff (midi, step, dur_steps)
    riff_a = [
        (62, 0, 2), (65, 2, 2), (67, 4, 2), (68, 6, 2), (67, 8, 2), (65, 10, 2), (64, 12, 2), (62, 14, 2),
        (62, 16, 2), (65, 18, 2), (69, 20, 2), (68, 22, 2), (67, 24, 3), (65, 27, 2), (64, 29, 3),
    ]
    riff_b = [
        (62, 0, 2), (69, 2, 2), (68, 4, 2), (67, 6, 2), (65, 8, 2), (67, 10, 2), (64, 12, 2), (61, 14, 2),
        (62, 16, 2), (65, 18, 2), (67, 20, 2), (70, 22, 2), (69, 24, 2), (68, 26, 2), (67, 28, 2), (64, 30, 2),
    ]
    for b0 in range(0, bars, 2):
        # Bars 16..19 dark 808-only tension drop (sparse cowbell echo)
        if 16 <= b0 < 20:
            clip = mk_cowbell_808(midi_hz(62), 0.28) * 0.45
            add_wrap(cowbell, int(round(b0 * bar_s * SR)), clip)
            midi.add("808Cowbell", 2, 62, 86, b0 * 4, 0.45)
            continue
        riff = riff_a if (b0 % 8) < 4 else riff_b
        double_oct = b0 >= 20
        lvl = 0.78 if b0 < 4 else (0.94 if not double_oct else 1.05)
        for note, s_off, s_len in riff:
            hz = midi_hz(note)
            cb_dur = max(0.18, s_len * step_s * 1.1)
            cb = mk_cowbell_808(hz, cb_dur)
            if double_oct:
                cb = cb * 0.78 + mk_cowbell_808(hz * 2.0, cb_dur) * 0.34
            pos = int(round((b0 * 16 + s_off) * step_s * SR))
            add_wrap(cowbell, pos, cb * lvl * 0.62)
            midi.add("808Cowbell", 2, note, int(min(127, lvl * 112)), b0 * 4 + s_off * 0.25, s_len * 0.22)
    cowbell = room_reverb(bp_fft(cowbell, 460.0, 6200.0), 0.24, 420.0, 5600.0, 0.85)
    cowbell = ping_pong_delay(cowbell, step_s * 3.0, 0.26, 0.22, 480.0, 4800.0) * 0.82

    # Dark riser sweep into drop at bar 20 and loop wrap bar 32
    fx = np.zeros((n, 2), dtype=np.float64)
    rlen = int(round(2.0 * bar_s * SR))
    tr = np.arange(rlen, dtype=np.float64) / (rlen - 1)
    for target in (8, 20, 32):
        ns = np.column_stack([rng.uniform(-1.0, 1.0, rlen), rng.uniform(-1.0, 1.0, rlen)])
        env = (tr ** 2.6) * np.minimum(1.0, (1.0 - tr) / 0.025)
        add_wrap(fx, int(round(target * bar_s * SR)) - rlen, bp_fft(ns * env[:, None], 500.0, 8200.0) * 0.22)
    fx = room_reverb(fx, 0.28)

    return bpm, bars, "D minor / Phrygian", "Drift Phonk (808 cowbell + distorted glides)", [drums, bass, chords, cowbell, fx], midi


TRACK_BUILDERS = [
    ("summer", "summer", synth_summer_popfunk),
    ("autumn", "autumn", synth_autumn_lofi),
    ("winter", "winter", synth_winter_liquiddnb),
    ("neon_rain", "night", synth_night_darksynth),
    ("vice_city", "vice", synth_vice_phonk),
]

STEM_NAMES = [
    "01_drums.wav",
    "02_bass.wav",
    "03_chords.wav",
    "04_lead.wav",
    "05_fx_ambience.wav",
]


def write_wav_stereo(path: Path, data: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(data, -0.999, 0.999)
    pcm_i16 = (pcm * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm_i16.tobytes())


def main() -> None:
    print(f"Generating {len(TRACK_BUILDERS)} multi-genre tracks (WAV stems + MIDI + OGG < 3 MB)...")
    for biome, slug, builder in TRACK_BUILDERS:
        bpm, bars, key_label, genre_label, stems, midi = builder()
        loop_s = (60.0 / bpm) * 4.0 * bars
        print(f"\n[{biome}] '{slug}' — {genre_label} | {bpm:.0f} BPM, {bars} bars ({loop_s:.2f}s), {key_label}")

        raw_mix = sum(stems)
        # Loudness-matched mastering: gentle soft-saturation targeting ~-10.8 dBFS RMS at -1.0 dBFS peak
        target_rms = 10.0 ** (-10.8 / 20.0)
        drive = 1.15
        for _ in range(4):
            sat_try = np.tanh(raw_mix * drive) / np.tanh(drive)
            p_try = float(np.max(np.abs(sat_try)))
            norm_try = sat_try * ((0.89 / p_try) if p_try > 1e-6 else 1.0)
            cur_rms = float(np.sqrt(np.mean(norm_try ** 2))) + 1e-9
            if abs(20.0 * math.log10(cur_rms / target_rms)) < 0.45:
                break
            drive = max(0.8, min(3.4, drive * (target_rms / cur_rms) ** 1.15))
        sat = np.tanh(raw_mix * drive) / np.tanh(drive)
        peak = float(np.max(np.abs(sat)))
        scale = (0.89 / peak) if peak > 1e-6 else 1.0
        master = sat * scale

        # Gentle 4 ms circular micro-crossfade across loop boundary -> zero click
        xfade = 176
        ramp = 0.5 * (1.0 - np.cos(np.linspace(0.0, math.pi, xfade)))
        seam_avg = (master[0] + master[-1]) * 0.5
        master[:xfade] = master[:xfade] * ramp[:, None] + seam_avg * (1.0 - ramp[:, None])
        master[-xfade:] = master[-xfade:] * ramp[::-1, None] + seam_avg * (1.0 - ramp[::-1, None])

        seam_l = abs(float(master[0, 0] - master[-1, 0]))
        seam_r = abs(float(master[0, 1] - master[-1, 1]))
        rms_db = 20.0 * math.log10(float(np.sqrt(np.mean(master ** 2))) + 1e-9)
        print(f"  Master RMS: {rms_db:.2f} dBFS | Seam delta L/R: {seam_l:.5f} / {seam_r:.5f}")
        if seam_l >= 0.002 or seam_r >= 0.002:
            raise RuntimeError(f"{slug} seam delta too high: {seam_l:.5f} / {seam_r:.5f}")

        ardour_dir = ARDOUR_ROOT / slug
        ardour_dir.mkdir(parents=True, exist_ok=True)
        master_wav = ardour_dir / f"drive_bgm_{slug}_master.wav"
        write_wav_stereo(master_wav, master)
        for sname, sdata in zip(STEM_NAMES, stems):
            write_wav_stereo(ardour_dir / sname, sdata * scale)
        midi_path = ardour_dir / f"drive_bgm_{slug}.mid"
        write_midi_file(midi_path, midi)
        (ardour_dir / "README_ARDOUR.txt").write_text(
            make_track_spec_readme(biome, slug, genre_label, key_label, bpm, bars, loop_s),
            encoding="utf-8",
        )
        print(f"  MIDI exported: {midi_path.name} ({midi_path.stat().st_size:,} bytes)")

        out_ogg = SFX_DIR / f"drive_bgm_{slug}.ogg"
        out_ogg.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-i", str(master_wav), "-c:a", "libvorbis", "-q:a", "4", str(out_ogg)],
            check=True,
        )
        size_bytes = out_ogg.stat().st_size
        size_mb = size_bytes / (1024.0 * 1024.0)
        print(f"  Encoded {out_ogg.name} -> {size_bytes:,} bytes ({size_mb:.2f} MB)")
        if size_bytes >= MAX_OGG_BYTES:
            raise RuntimeError(f"{out_ogg.name} exceeded 3 MB limit: {size_mb:.2f} MB")

    print("\nAll 5 multi-genre BGM tracks + WAV stems + MIDI files generated successfully!")


if __name__ == "__main__":
    main()
