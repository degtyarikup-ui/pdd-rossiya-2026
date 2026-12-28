#!/usr/bin/env python3
"""Generate 5 atmospheric AND high-drive looping BGM tracks for Drive,
mastered seamlessly through a real Ardour 9 studio bus session (2x-loop pass).

Every biome combines unmistakable seasonal atmosphere with genuine forward
racing momentum (124-172 BPM, 32-bar evolving highway arcs, turnaround fills):

  1. summer    -> drive_bgm_summer.ogg  (124 BPM, 32 bars, Em/G)  French House / Coastal Funk-Drive
  2. autumn    -> drive_bgm_autumn.ogg  (130 BPM, 32 bars, Dm/F)  Indie-Rock / Golden Highway Breakbeat
  3. winter    -> drive_bgm_winter.ogg  (172 BPM, 32 bars, F#m/A) Melodic Liquid DnB / Arctic Rush
  4. neon_rain -> drive_bgm_night.ogg   (128 BPM, 32 bars, Cm)    Cyberpunk Electro / Dark Outrun
  5. vice_city -> drive_bgm_vice.ogg    (142 BPM, 32 bars, Dm)    Drift Phonk x Miami Overdrive

Mastering pipeline:
  - Synthesize 5 clean stereo mixes (plus 5 stems & SMF Type 1 MIDI per biome).
  - Write each track as a 2x-concatenated seamless loop into a real Ardour 9
    session (`output/drive_bgm_ardour/DriveBGM_Master/DriveBGM_Master.ardour`).
  - Mount Ardour 9 ACE LV2 Master Bus chain:
      * ACE EQ (urn:ardour:a-eq): +1.2 dB @ 85 Hz, -2.5 dB @ 3.1 kHz, +1.2 dB @ 10.5 kHz
      * ACE Compressor (stereo): 2.6:1, thr -11 dB, att 14 ms, rel 85 ms, knee 3 dB, mak +2.5 dB
  - Export via `ardour9-export`, slice the SECOND pass [N : 2N] so compressor
    envelope is 100% continuous across the loop seam!
  - Loudness-match to ~-10.2 dBFS RMS (-1.0 dBFS peak ceiling), 4 ms raised-cosine
    boundary crossfade, assert Seam delta < 0.002 & OGG size < 3 MB.
"""
from __future__ import annotations

import math
import re
import shutil
import struct
import subprocess
import wave
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np

SR = 44100
PPQN = 480
SUPERCLOCK_PER_SAMPLE = 282_240_000 // SR  # 6400 ticks/sample @ 44.1 kHz
GUARD_S = 1.0
GUARD_SAMPLES = int(round(GUARD_S * SR))
ROOT = Path(__file__).resolve().parents[2]
SFX_DIR = ROOT / "game_godot" / "drive_sfx"
ARDOUR_ROOT = ROOT / "output" / "drive_bgm_ardour"
MASTER_SESSION_NAME = "DriveBGM_Master"
MASTER_SESSION_DIR = ARDOUR_ROOT / MASTER_SESSION_NAME
MAX_OGG_BYTES = 3 * 1024 * 1024


# --- MIDI Type 1 writer (pure Python, zero external deps) ---

@dataclass
class MidiNote:
    channel: int
    pitch: int
    velocity: int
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
        lst.append(MidiNote(
            channel=max(0, min(15, channel)),
            pitch=max(0, min(127, int(pitch))),
            velocity=max(1, min(127, int(vel))),
            start_tick=max(0, int(round(start_beat * PPQN))),
            dur_tick=max(12, int(round(dur_beat * PPQN))),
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
    t0 = bytearray()
    nb0 = midi.title.encode("ascii", "replace")
    t0 += b"\x00\xFF\x03" + _vlq(len(nb0)) + nb0
    t0 += b"\x00\xFF\x58\x04\x04\x02\x18\x08"
    t0 += b"\x00\xFF\x51\x03" + struct.pack(">I", us_per_beat)[1:]
    t0 += b"\x00\xFF\x2F\x00"
    chunks = [_midi_chunk(b"MTrk", bytes(t0))]
    loop_end_tick = midi.bars * 4 * PPQN
    for tname, notes in midi.tracks.items():
        events: list[tuple[int, int, bytes]] = []
        for n in notes:
            st = n.start_tick % loop_end_tick
            en = min(loop_end_tick, max(st + 12, st + n.dur_tick))
            events.append((st, 1, bytes([0x90 | n.channel, n.pitch, n.velocity])))
            events.append((en, 0, bytes([0x80 | n.channel, n.pitch, 0])))
        events.sort(key=lambda e: (e[0], e[1]))
        tb = bytearray()
        nb = tname.encode("ascii", "replace")
        tb += b"\x00\xFF\x03" + _vlq(len(nb)) + nb
        prev = 0
        for tick, _, msg in events:
            tb += _vlq(tick - prev) + msg
            prev = tick
        tb += _vlq(max(0, loop_end_tick - prev)) + b"\xFF\x2F\x00"
        chunks.append(_midi_chunk(b"MTrk", bytes(tb)))
    path.write_bytes(_midi_chunk(b"MThd", struct.pack(">HHH", 1, len(chunks), PPQN)) + b"".join(chunks))


# --- Shared circular DSP primitives (zero loop seam) ---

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


def ping_pong_delay(x: np.ndarray, delay_s: float, feedback: float, mix: float, lo_hz: float = 320.0, hi_hz: float = 5200.0) -> np.ndarray:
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
        (0.029, 0.34, 0.10), (0.043, 0.12, 0.32), (0.067, 0.26, 0.08), (0.097, 0.09, 0.24),
        (0.139, 0.20, 0.06), (0.193, 0.07, 0.18), (0.263, 0.14, 0.12), (0.347, 0.10, 0.14),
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


# --- Drum & instrument synth helpers ---

def mk_kick(f_end: float = 48.0, f_sweep: float = 122.0, decay: float = 8.8, click: float = 0.25, drive: float = 1.32, dur: float = 0.36) -> np.ndarray:
    length = int(dur * SR)
    t = np.arange(length, dtype=np.float64) / SR
    f = f_end + f_sweep * np.exp(-t * 32.0) + 60.0 * np.exp(-t * 150.0)
    ph = np.cumsum(f) / SR
    body = np.sin(2.0 * math.pi * ph) * np.exp(-t * decay)
    ck = np.sin(2.0 * math.pi * 2450.0 * t) * np.exp(-t * 185.0) * click
    env = np.minimum(1.0, t / 0.0020)
    m = np.tanh((body * 1.18 + ck) * env * drive) * 0.90
    return np.column_stack([m, m])


def mk_snare(rng: np.random.Generator, body_hz: float = 200.0, body_decay: float = 20.0, noise_decay: float = 15.0, lo: float = 380.0, hi: float = 10200.0, dur: float = 0.24, drive: float = 1.32) -> np.ndarray:
    length = int(dur * SR)
    t = np.arange(length, dtype=np.float64) / SR
    f = body_hz + 95.0 * np.exp(-t * 50.0)
    body = np.sin(2.0 * math.pi * np.cumsum(f) / SR) * np.exp(-t * body_decay) * 0.70
    nenv = np.minimum(1.0, t / 0.0016) * np.exp(-t * noise_decay)
    out = np.column_stack([
        body + rng.uniform(-1.0, 1.0, length) * nenv * 0.62,
        body + rng.uniform(-1.0, 1.0, length) * nenv * 0.62,
    ])
    return np.tanh(bp_fft(out, lo, hi) * drive) * 0.56


def mk_gated_snare(rng: np.random.Generator, body_hz: float = 190.0, gate_s: float = 0.175) -> np.ndarray:
    length = int(0.28 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    f = body_hz + 125.0 * np.exp(-t * 48.0)
    body = np.sin(2.0 * math.pi * np.cumsum(f) / SR) * np.exp(-t * 17.5) * 0.74
    gate = np.where(t < gate_s, 1.0, np.exp(-(t - gate_s) * 85.0))
    nenv = np.minimum(1.0, t / 0.0018) * (0.58 + 0.42 * np.exp(-t * 6.5)) * gate
    out = np.column_stack([
        body + rng.uniform(-1.0, 1.0, length) * nenv * 0.65,
        body + rng.uniform(-1.0, 1.0, length) * nenv * 0.65,
    ])
    return np.tanh(bp_fft(out, 210.0, 9600.0) * 1.40) * 0.56


def mk_clap(rng: np.random.Generator, lo: float = 650.0, hi: float = 7800.0) -> np.ndarray:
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
        env += np.where(t >= 0.025, np.exp(-td * 20.0) * 0.82, 0.0)
        out[:, ch] = noise * env
    return bp_fft(out, lo, hi) * 0.50


def mk_tom(f_start: float, f_end: float) -> np.ndarray:
    length = int(0.24 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    f = f_end + (f_start - f_end) * np.exp(-t * 24.0)
    ph = np.cumsum(f) / SR
    sig = np.sin(2.0 * math.pi * ph) * np.exp(-t * 11.0) * np.minimum(1.0, t / 0.002)
    m = np.tanh(sig * 1.38) * 0.56
    return np.column_stack([m, m])


def mk_hat(rng: np.random.Generator, dur: float, decay: float, bright: float = 1.0, lo: float = 4400.0, hi: float = 15200.0) -> np.ndarray:
    length = int(dur * SR)
    t = np.arange(length, dtype=np.float64) / SR
    env = np.minimum(1.0, t / 0.0014) * np.exp(-t * decay)
    out = np.zeros((length, 2), dtype=np.float64)
    for ch in range(2):
        n = rng.uniform(-1.0, 1.0, length)
        metal = (np.sin(2.0 * math.pi * 3420.0 * t) + np.sin(2.0 * math.pi * 5180.0 * t) + np.sin(2.0 * math.pi * 7620.0 * t)) * 0.08 * bright
        out[:, ch] = (n * 0.92 + metal) * env
    return bp_fft(out, lo, hi)


def mk_shaker(rng: np.random.Generator, lo: float = 5200.0, hi: float = 12800.0, gain: float = 0.20) -> np.ndarray:
    length = int(0.068 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    env = np.sin(np.pi * t / (length / SR)) ** 1.6
    out = np.column_stack([rng.uniform(-1.0, 1.0, length) * env, rng.uniform(-1.0, 1.0, length) * env])
    return bp_fft(out, lo, hi) * gain


def karplus_strong_pluck(rng: np.random.Generator, hz: float, dur_s: float, damp: float = 0.992, mute: bool = False, drive: float = 1.0) -> np.ndarray:
    length = int(round(dur_s * SR))
    period = max(8, int(round(SR / max(55.0, hz))))
    buf = rng.uniform(-1.0, 1.0, period)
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
    fade = min(length, int(0.012 * SR))
    out[-fade:] *= np.linspace(1.0, 0.0, fade)
    if drive > 1.01:
        out = np.tanh(out * drive) / math.tanh(drive)
    return out


def mk_cowbell_808(hz: float, dur_s: float = 0.22) -> np.ndarray:
    length = int(round(dur_s * SR))
    t = np.arange(length, dtype=np.float64) / SR
    sq1 = np.sign(np.sin(2.0 * math.pi * hz * t))
    sq2 = np.sign(np.sin(2.0 * math.pi * hz * 1.4815 * t))
    env = np.minimum(1.0, t / 0.0012) * (np.exp(-t * 28.0) * 0.65 + np.exp(-t * 10.5) * 0.45)
    shaped = np.tanh((sq1 + sq2) * 0.5 * env * 1.9) * 0.74
    return np.column_stack([shaped, shaped])


def mk_sc_env(n: int, hit_positions: list[int], beat_s: float, depth: float = 0.58, rate: float = 10.5) -> np.ndarray:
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


def mk_risers_and_crashes(rng: np.random.Generator, n: int, bar_s: float, target_bars: tuple[int, ...], crash_bars: tuple[int, ...], lo_hz: float = 700.0, hi_hz: float = 9200.0) -> np.ndarray:
    fx = np.zeros((n, 2), dtype=np.float64)
    dlen = int(round(1.9 * SR))
    td = np.arange(dlen, dtype=np.float64) / SR
    for b in crash_bars:
        ns = np.column_stack([rng.uniform(-1.0, 1.0, dlen), rng.uniform(-1.0, 1.0, dlen)])
        env = np.minimum(1.0, td / 0.022) * np.exp(-td * 1.85)
        add_wrap(fx, int(round(b * bar_s * SR)), bp_fft(ns * env[:, None], lo_hz, hi_hz) * 0.22)
    rlen = int(round(2.0 * bar_s * SR))
    tr = np.arange(rlen, dtype=np.float64) / (rlen - 1)
    for b in target_bars:
        ns = np.column_stack([rng.uniform(-1.0, 1.0, rlen), rng.uniform(-1.0, 1.0, rlen)])
        env = (tr ** 2.4) * np.minimum(1.0, (1.0 - tr) / 0.025)
        sw = np.sin(2.0 * math.pi * np.cumsum(260.0 + 1850.0 * (tr ** 2.0)) / SR) * 0.13
        clip = bp_fft(ns * env[:, None], 600.0, 8400.0) * 0.18 + np.column_stack([sw * env, sw * env])
        add_wrap(fx, int(round(b * bar_s * SR)) - rlen, clip)
    return room_reverb(fx, 0.26)


def make_track_readme(biome: str, slug: str, genre: str, key_label: str, bpm: float, bars: int, loop_s: float) -> str:
    return (
        f"Drive BGM Stems + MIDI (Ardour 9 Mastered) — {biome} ({slug})\n"
        f"{'=' * 64}\n"
        f"Genre: {genre}\n"
        f"Tempo: {bpm:.0f} BPM | 4/4 | {bars} bars ({loop_s:.4f} s) | Key: {key_label}\n"
        "Mastering: Ardour 9 DriveBGM_Master (ACE EQ + ACE Compressor stereo, 2x-pass seamless loop)\n\n"
        f"Master session: {MASTER_SESSION_DIR / (MASTER_SESSION_NAME + '.ardour')}\n"
        f"Export target: apps/russia/game_godot/drive_sfx/drive_bgm_{slug}.ogg (< 3 MB)\n"
    )


# ==============================================================================
# 1. SUMMER — Driving French House / Coastal Funk-Drive (124 BPM, 32 bars, Em/G)
# ==============================================================================

def synth_summer() -> tuple[float, int, str, str, list[np.ndarray], MidiData]:
    bpm, bars = 124.0, 32
    beat_s = 60.0 / bpm
    step_s = beat_s / 4.0
    bar_s = beat_s * 4.0
    n = int(round(bars * bar_s * SR))
    rng = np.random.default_rng(202601)
    midi = MidiData(bpm=bpm, bars=bars, title="Drive Summer French House Funk")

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

    drums = np.zeros((n, 2), dtype=np.float64)
    kick = mk_kick(50.0, 122.0, 8.6, 0.24, 1.32)
    clap = mk_clap(rng, 700.0, 8200.0)
    snare = mk_snare(rng, 210.0, 22.0, 17.0, 420.0, 9200.0, 0.19)
    ch = mk_hat(rng, 0.056, 66.0, 0.95, 4400.0, 14200.0)
    oh = mk_hat(rng, 0.22, 16.0, 1.25, 4400.0, 14800.0)
    shaker = mk_shaker(rng, 5400.0, 13000.0, 0.21)
    kick_hits: list[int] = []

    for bar in range(bars):
        is_fill = bar in (7, 15, 23, 31)
        for beat in range(4):
            pos = int(round((bar * 4 + beat) * beat_s * SR))
            if not (is_fill and beat == 3):
                add_wrap(drums, pos, kick * 0.94)
                kick_hits.append(pos)
                midi.add("Drums", 9, 36, 120, bar * 4 + beat, 0.25)
            elif bar == 31:
                add_wrap(drums, pos, kick * 0.78)
                add_wrap(drums, pos + int(0.5 * beat_s * SR), kick * 0.90)
            if beat in (1, 3):
                add_wrap(drums, pos, clap * 0.92)
                add_wrap(drums, pos, snare * 0.50)
                midi.add("Drums", 9, 38, 110, bar * 4 + beat, 0.20)
            if bar >= 4:
                add_wrap(drums, pos + int(round(0.5 * beat_s * SR)), oh * (0.23 if bar < 16 else 0.28))
                midi.add("Drums", 9, 46, 92, bar * 4 + beat + 0.5, 0.25)
        for s in range(16):
            sw = 0.014 * step_s if (s % 2 == 1) else 0.0
            pos = int(round((bar * 16 + s) * step_s * SR + sw * SR))
            acc = 0.16 if s % 4 == 2 else (0.10 if s % 2 == 0 else 0.12)
            add_wrap(drums, pos, ch * acc)
            if bar >= 8:
                add_wrap(drums, pos, shaker * (0.65 if s % 2 == 0 else 1.05))
        if is_fill:
            for k in range(4):
                add_wrap(drums, int(round((bar * 16 + 12 + k) * step_s * SR)), snare * (0.48 + 0.16 * k))

    sc = mk_sc_env(n, kick_hits, beat_s, 0.64, 10.2)

    # Bouncy driving 16th octave French-house slap bass
    bass = np.zeros((n, 2), dtype=np.float64)
    bpat = [
        (0.92, 0), (0.0, 0), (0.84, 12), (0.72, 0),
        (0.0, 0), (0.78, 0), (0.94, 12), (0.62, 10),
        (0.90, 0), (0.0, 0), (0.82, 12), (0.70, 7),
        (0.0, 0), (0.86, 0), (0.88, 12), (0.68, 7),
    ]
    blen = int(round(step_s * 1.24 * SR))
    tb = np.arange(blen, dtype=np.float64) / SR
    for bar in range(bars):
        root, _ = prog(bar)
        energy = 0.88 if bar < 8 else (1.0 if bar < 24 else 1.08)
        for s, (vel, offs) in enumerate(bpat):
            if vel <= 0.0:
                continue
            note = root + (offs if (bar >= 4 or offs == 0) else 0)
            hz = midi_hz(note)
            sub = np.sin(2.0 * math.pi * hz * tb) * 0.78
            saw_l = bl_saw(np.cumsum(np.full(blen, hz * 1.004)) / SR, 8)
            saw_r = bl_saw(np.cumsum(np.full(blen, hz * 0.996)) / SR, 8)
            env = np.minimum(1.0, tb / 0.004) * np.exp(-tb * 9.8)
            bright = 0.30 + 0.32 * np.exp(-tb * 18.0)
            add_wrap(bass, int(round((bar * 16 + s) * step_s * SR)), np.column_stack([(sub + saw_l * bright) * env * vel * energy, (sub + saw_r * bright) * env * vel * energy]))
            midi.add("SlapBass", 0, note, int(vel * 116), bar * 4 + s * 0.25, 0.24)
    bass = lp_fft(bass, 840.0) * sc[:, None] * 0.46

    # Karplus-Strong clean Stratocaster funk rhythm guitar + uplifting disco stabs
    guitar = np.zeros((n, 2), dtype=np.float64)
    gpat = [(0, False), (2, True), (3, False), (6, False), (7, True), (10, False), (11, True), (14, False)]
    for bar in range(bars):
        _, notes = prog(bar)
        lvl = 0.74 if bar < 8 else (0.92 if bar < 24 else 1.02)
        for s, is_mute in gpat:
            dur = 0.10 if is_mute else 0.24
            buf = np.zeros((int(round((dur + 0.04) * SR)), 2), dtype=np.float64)
            for idx, note in enumerate(notes):
                g_str = karplus_strong_pluck(rng, midi_hz(note + 12), dur, damp=0.990, mute=is_mute)
                offs = int(idx * 0.005 * SR)
                pan = 0.22 + 0.18 * idx
                end = min(buf.shape[0], offs + g_str.shape[0])
                seg = g_str[:end - offs]
                buf[offs:end, 0] += seg * (1.0 - pan) * 0.36
                buf[offs:end, 1] += seg * pan * 0.36
                if not is_mute:
                    midi.add("FunkGuitar", 1, note + 12, int(lvl * 88), bar * 4 + s * 0.25, 0.28)
            add_wrap(guitar, int(round((bar * 16 + s) * step_s * SR)), buf * lvl)
    guitar = room_reverb(bp_fft(guitar, 460.0, 5600.0), 0.22) * (0.58 + 0.42 * sc)[:, None] * 0.62

    # Bright coastal French-house hook (Wurlitzer + glossy synth brass!)
    lead = np.zeros((n, 2), dtype=np.float64)
    hook_a = [(76, 0, 3), (79, 3, 3), (78, 6, 2), (74, 8, 4), (71, 12, 4), (72, 16, 4), (76, 20, 4), (79, 24, 6), (78, 30, 2)]
    hook_b = [(79, 0, 3), (83, 3, 3), (81, 6, 2), (79, 8, 4), (76, 12, 4), (74, 16, 3), (76, 19, 3), (79, 22, 2), (83, 24, 8)]
    for b0 in range(0, bars, 4):
        phrase = hook_a if (b0 % 16) < 8 else hook_b
        lvl = 0.56 if b0 < 8 else (0.86 if b0 < 16 else 1.0)
        for note, s_off, s_len in phrase:
            ls = int(round(s_len * step_s * SR * 0.94))
            tl = np.arange(ls, dtype=np.float64) / SR
            hz = midi_hz(note)
            mod = np.sin(2.0 * math.pi * hz * 6.0 * tl) * np.exp(-tl * 26.0) * 0.30
            wurl = np.sin(2.0 * math.pi * hz * tl + mod) * 0.62 + bl_saw(hz * 1.004 * tl, 6) * 0.26
            env = np.minimum(1.0, tl / 0.008) * np.exp(-tl * 2.4) * np.minimum(1.0, (ls / SR - tl) / 0.025)
            clip = wurl * env * lvl * 0.52
            add_wrap(lead, int(round((b0 * 16 + s_off) * step_s * SR)), np.column_stack([clip * 0.88, clip]))
            midi.add("SummerLead", 2, note, int(lvl * 102), b0 * 4 + s_off * 0.25, s_len * 0.24)
    lead = room_reverb(ping_pong_delay(bp_fft(lead, 420.0, 5600.0), beat_s * 0.75, 0.38, 0.36), 0.24) * (0.68 + 0.32 * sc)[:, None] * 0.66

    fx = mk_risers_and_crashes(rng, n, bar_s, (8, 16, 24, 32), (0, 8, 16, 24))
    return bpm, bars, "E minor / G major", "Driving French House / Coastal Funk-Drive", [drums, bass, guitar, lead, fx], midi


# ==============================================================================
# 2. AUTUMN — Driving Indie-Rock / Golden Highway Breakbeat (130 BPM, 32 bars, Dm/F)
# ==============================================================================

def synth_autumn() -> tuple[float, int, str, str, list[np.ndarray], MidiData]:
    bpm, bars = 130.0, 32
    beat_s = 60.0 / bpm
    step_s = beat_s / 4.0
    bar_s = beat_s * 4.0
    n = int(round(bars * bar_s * SR))
    rng = np.random.default_rng(202602)
    midi = MidiData(bpm=bpm, bars=bars, title="Drive Autumn Indie-Rock Highway")

    sec_a = [
        (38, [53, 57, 60, 62]),  # Dm9
        (46, [53, 58, 62, 65]),  # Bbmaj7
        (43, [53, 55, 58, 62]),  # Gm9
        (48, [55, 58, 60, 64]),  # C9
    ]
    sec_b = [
        (46, [53, 58, 62, 65]),  # Bbmaj7
        (45, [55, 57, 60, 64]),  # Am7
        (43, [53, 55, 58, 62]),  # Gm9
        (45, [55, 57, 62, 64]),  # A7sus4
    ]

    def prog(b: int) -> tuple[int, list[int]]:
        cyc = b % 16
        return sec_a[(b // 2) % 4] if cyc < 8 else sec_b[((b - 8) // 2) % 4]

    # Propulsive 130 BPM live-style rock-breakbeat drum kit
    drums = np.zeros((n, 2), dtype=np.float64)
    kick = mk_kick(52.0, 118.0, 9.2, 0.24, 1.30)
    snare = mk_snare(rng, 198.0, 19.0, 14.5, 340.0, 9800.0, 0.23, 1.35)
    ride = mk_hat(rng, 0.19, 14.5, 1.35, 4200.0, 13800.0)
    ch = mk_hat(rng, 0.055, 62.0, 0.85, 3800.0, 13200.0)
    tom_h = mk_tom(220.0, 130.0)
    tom_l = mk_tom(155.0, 88.0)
    kick_hits: list[int] = []

    for bar in range(bars):
        is_fill = bar in (7, 15, 23, 31)
        ks = [0, 6, 8, 10] if bar % 2 == 0 else [0, 3, 6, 10, 14]
        for s in ks:
            if is_fill and s >= 12:
                continue
            pos = int(round((bar * 16 + s) * step_s * SR))
            add_wrap(drums, pos, kick * (0.96 if s in (0, 8) else 0.82))
            kick_hits.append(pos)
            midi.add("Drums", 9, 36, 118 if s in (0, 8) else 98, bar * 4 + s * 0.25, 0.22)
        for s in (4, 12):
            if is_fill and s == 12:
                continue
            pos = int(round((bar * 16 + s) * step_s * SR))
            add_wrap(drums, pos, snare * 0.94)
            midi.add("Drums", 9, 38, 116, bar * 4 + s * 0.25, 0.22)
        for s in (7, 15):
            if not is_fill:
                add_wrap(drums, int(round((bar * 16 + s) * step_s * SR)), snare * 0.26)
        # Driving 8th-note ride/hat rush
        for s in range(0, 16, 2):
            pos = int(round((bar * 16 + s) * step_s * SR))
            if bar >= 8:
                add_wrap(drums, pos, ride * (0.21 if s % 4 == 0 else 0.16))
            add_wrap(drums, pos, ch * (0.14 if s % 4 == 0 else 0.10))
            midi.add("Drums", 9, 51 if bar >= 8 else 42, 86, bar * 4 + s * 0.25, 0.18)
        if is_fill:
            for k, (st, clip) in enumerate([(10, snare * 0.72), (11, snare * 0.80), (12, tom_h), (13, tom_h * 0.9), (14, tom_l), (15, tom_l * 1.05)]):
                add_wrap(drums, int(round((bar * 16 + st) * step_s * SR)), clip)

    sc = mk_sc_env(n, kick_hits, beat_s * 0.85, 0.44, 10.5)

    # Relentless driving 8th-note picked rock bassline
    bass = np.zeros((n, 2), dtype=np.float64)
    blen = int(round(step_s * 1.95 * SR))
    tb = np.arange(blen, dtype=np.float64) / SR
    for bar in range(bars):
        root, _ = prog(bar)
        for idx, s in enumerate(range(0, 16, 2)):
            note = root + (7 if idx == 6 and bar % 2 == 1 else (12 if idx == 7 and bar >= 16 else 0))
            hz = midi_hz(note)
            sig = np.sin(2.0 * math.pi * hz * tb) * 0.72 + bl_saw(hz * tb, 7) * 0.36
            env = np.minimum(1.0, tb / 0.004) * np.exp(-tb * 7.2)
            vel = 0.96 if idx % 2 == 0 else 0.82
            m = np.tanh(sig * env * vel * 1.35) * 0.78
            add_wrap(bass, int(round((bar * 16 + s) * step_s * SR)), np.column_stack([m, m]))
            midi.add("RockBass", 0, note, int(vel * 116), bar * 4 + s * 0.25, 0.45)
    bass = lp_fft(bass, 820.0) * sc[:, None] * 0.50

    # Warm slightly overdriven Karplus-Strong rhythm guitar chords + golden Rhodes layer
    guitar = np.zeros((n, 2), dtype=np.float64)
    strum_steps = [0, 3, 6, 8, 10, 12, 14]
    for bar in range(bars):
        _, notes = prog(bar)
        lvl = 0.76 if bar < 8 else (0.94 if bar < 24 else 1.05)
        for s in strum_steps:
            dur = 0.34 if s in (0, 8) else 0.22
            buf = np.zeros((int(round((dur + 0.04) * SR)), 2), dtype=np.float64)
            for idx, note in enumerate(notes):
                g_str = karplus_strong_pluck(rng, midi_hz(note), dur, damp=0.992, mute=False, drive=2.0)
                offs = int(idx * 0.006 * SR)
                pan = 0.18 + 0.21 * idx
                end = min(buf.shape[0], offs + g_str.shape[0])
                seg = g_str[:end - offs]
                buf[offs:end, 0] += seg * (1.0 - pan) * 0.32
                buf[offs:end, 1] += seg * pan * 0.32
                midi.add("DriveGuitar", 1, note, int(lvl * 88), bar * 4 + s * 0.25, 0.45)
            add_wrap(guitar, int(round((bar * 16 + s) * step_s * SR)), buf * lvl)
    guitar = room_reverb(bp_fft(guitar, 280.0, 4200.0), 0.26) * 0.58

    # Nostalgic soaring autumn road-trip synth/guitar lead
    lead = np.zeros((n, 2), dtype=np.float64)
    mel_a = [(74, 0, 4), (77, 4, 2), (76, 6, 2), (74, 8, 4), (69, 12, 4), (70, 16, 4), (74, 20, 4), (72, 24, 6), (74, 30, 2)]
    mel_b = [(77, 0, 3), (81, 3, 3), (79, 6, 2), (77, 8, 4), (74, 12, 4), (76, 16, 4), (77, 20, 4), (76, 24, 4), (73, 28, 4)]
    for b0 in range(0, bars, 4):
        phrase = mel_a if (b0 % 16) < 8 else mel_b
        lvl = 0.62 if b0 < 8 else (0.90 if b0 < 24 else 1.04)
        for note, s_off, s_len in phrase:
            ls = int(round(s_len * step_s * SR * 0.96))
            tl = np.arange(ls, dtype=np.float64) / SR
            hz = midi_hz(note)
            vib = np.sin(2.0 * math.pi * 5.2 * tl) * 0.004 * np.minimum(1.0, tl / 0.14)
            ph1 = np.cumsum(hz * (1.0 + vib) * 1.004) / SR
            ph2 = np.cumsum(hz * (1.0 + vib) * 0.996) / SR
            sig = bl_saw(ph1, 8) * 0.48 + np.sin(2.0 * math.pi * ph2) * 0.45
            env = np.minimum(1.0, tl / 0.014) * np.minimum(1.0, (ls / SR - tl) / 0.04)
            clip = np.tanh(sig * env * 1.3) * lvl * 0.48
            add_wrap(lead, int(round((b0 * 16 + s_off) * step_s * SR)), np.column_stack([clip * 0.92, clip]))
            midi.add("AutumnLead", 2, note, int(lvl * 102), b0 * 4 + s_off * 0.25, s_len * 0.24)
    lead = room_reverb(ping_pong_delay(bp_fft(lead, 360.0, 4800.0), beat_s * 0.75, 0.40, 0.36), 0.28) * 0.64

    fx = mk_risers_and_crashes(rng, n, bar_s, (8, 16, 24, 32), (0, 8, 16, 24), 600.0, 8600.0)
    return bpm, bars, "D minor / F major", "Driving Indie-Rock / Golden Highway Breakbeat", [drums, bass, guitar, lead, fx], midi


# ==============================================================================
# 3. WINTER — High-Energy Melodic Liquid DnB / Arctic Rush (172 BPM, 32 bars, F#m)
# ==============================================================================

def synth_winter() -> tuple[float, int, str, str, list[np.ndarray], MidiData]:
    bpm, bars = 172.0, 32
    beat_s = 60.0 / bpm
    step_s = beat_s / 4.0
    bar_s = beat_s * 4.0
    n = int(round(bars * bar_s * SR))
    rng = np.random.default_rng(202603)
    midi = MidiData(bpm=bpm, bars=bars, title="Drive Winter Liquid DnB Rush")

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

    drums = np.zeros((n, 2), dtype=np.float64)
    kick = mk_kick(50.0, 140.0, 11.5, 0.28, 1.38, 0.26)
    snare = mk_snare(rng, 245.0, 26.0, 20.0, 520.0, 12200.0, 0.17, 1.36)
    ch = mk_hat(rng, 0.044, 78.0, 1.55, 5200.0, 16500.0)
    ride = mk_hat(rng, 0.15, 19.0, 1.85, 5800.0, 16500.0)
    shaker = mk_shaker(rng, 6400.0, 15800.0, 0.18)
    kick_hits: list[int] = []

    for bar in range(bars):
        is_fill = bar in (7, 15, 23, 31)
        for s in (0, 10):
            pos = int(round((bar * 16 + s) * step_s * SR))
            add_wrap(drums, pos, kick * 0.94)
            kick_hits.append(pos)
            midi.add("Drums", 9, 36, 118, bar * 4 + s * 0.25, 0.18)
        for s in (4, 12):
            pos = int(round((bar * 16 + s) * step_s * SR))
            add_wrap(drums, pos, snare * 0.94)
            midi.add("Drums", 9, 38, 114, bar * 4 + s * 0.25, 0.18)
        # Rapid rolling 16th ghost snares drive the rush!
        for s in (7, 9, 15):
            add_wrap(drums, int(round((bar * 16 + s) * step_s * SR)), snare * 0.34)
        for s in range(16):
            pos = int(round((bar * 16 + s) * step_s * SR))
            if s % 2 == 0:
                add_wrap(drums, pos, ch * (0.16 if s % 4 == 2 else 0.11))
                if bar >= 8:
                    add_wrap(drums, pos, ride * (0.19 if s % 4 == 0 else 0.12))
            if bar >= 16:
                add_wrap(drums, pos, shaker * (0.70 if s % 2 == 0 else 1.0))
        if is_fill:
            for k, s in enumerate((12, 13, 14, 15)):
                add_wrap(drums, int(round((bar * 16 + s) * step_s * SR)), snare * (0.50 + 0.16 * k))

    sc = mk_sc_env(n, kick_hits, beat_s * 0.72, 0.56, 12.5)

    # Animated moving Reese + deep sub-bassline (rhythmic dotted-8th push!)
    bass = np.zeros((n, 2), dtype=np.float64)
    bpat = [(0, 6, 0), (6, 4, 7), (10, 6, 0)]
    for bar in range(bars):
        root, _ = prog(bar)
        base = root - 12 if root > 45 else root
        for s_off, s_len, offs in bpat:
            note = base + (offs if (bar % 2 == 1 and s_off == 6) else (12 if bar >= 16 and s_off == 10 else 0))
            blen = int(round(s_len * step_s * SR * 0.96))
            tb = np.arange(blen, dtype=np.float64) / SR
            hz = midi_hz(note)
            sub = np.sin(2.0 * math.pi * hz * tb) * 0.80
            s1 = bl_saw(np.cumsum(np.full(blen, hz * 1.006)) / SR, 7)
            s2 = bl_saw(np.cumsum(np.full(blen, hz * 0.994)) / SR, 7)
            env = np.minimum(1.0, tb / 0.006) * np.minimum(1.0, (blen / SR - tb) / 0.03)
            add_wrap(bass, int(round((bar * 16 + s_off) * step_s * SR)), np.column_stack([(sub + s1 * 0.36) * env, (sub + s2 * 0.36) * env]))
            midi.add("ReeseSub", 0, note, 112, bar * 4 + s_off * 0.25, s_len * 0.23)
    bass = lp_fft(bass, 440.0) * sc[:, None] * 0.52

    # Shimmering arctic glass-string pad
    chords = np.zeros((n, 2), dtype=np.float64)
    plen = int(round(bar_s * 2.0 * SR))
    tp = np.arange(plen, dtype=np.float64) / SR
    penv = np.minimum(1.0, tp / 0.16) * np.minimum(1.0, (bar_s * 2.0 - tp) / 0.22)
    for b0 in range(0, bars, 2):
        _, notes = prog(b0)
        pl = np.zeros(plen, dtype=np.float64)
        pr = np.zeros(plen, dtype=np.float64)
        for idx, note in enumerate(notes):
            hz = midi_hz(note + (12 if idx >= 2 else 0))
            det = 0.0045 + 0.0012 * (idx % 3)
            s1 = np.sin(2.0 * math.pi * hz * (1.0 - det) * tp) + 0.28 * bl_saw(hz * (1.0 - det) * tp, 5)
            s2 = np.sin(2.0 * math.pi * hz * (1.0 + det) * tp) + 0.28 * bl_saw(hz * (1.0 + det) * tp, 5)
            pan = 0.20 + 0.60 * (idx / max(1, len(notes) - 1))
            pl += (s1 * (1.0 - pan) + s2 * pan * 0.5) * 0.19
            pr += (s2 * pan + s1 * (1.0 - pan) * 0.5) * 0.19
            midi.add("ArcticPad", 1, note, 74, b0 * 4, 7.6)
        add_wrap(chords, int(round(b0 * bar_s * SR)), np.column_stack([pl, pr]) * penv[:, None])
    chords = room_reverb(bp_fft(chords, 300.0, 5600.0), 0.36, 320.0, 7800.0, 1.25) * (0.50 + 0.50 * sc)[:, None] * 0.38

    # Sparkling celesta arps + soaring uplifting liquid piano/synth lead
    lead = np.zeros((n, 2), dtype=np.float64)
    alen = int(round(beat_s * 1.15 * SR))
    ta = np.arange(alen, dtype=np.float64) / SR
    aenv = np.minimum(1.0, ta / 0.0025) * np.exp(-ta * 7.8)
    motif = [0, 2, 4, 3, 1, 4, 2, 3]
    for bar in range(bars):
        _, chord = prog(bar)
        steps = [0, 2, 4, 6, 8, 10, 12, 14]
        lvl = 0.68 if bar < 8 else (0.88 if bar < 24 else 1.0)
        for idx, s in enumerate(steps):
            note = chord[motif[(idx + bar) % len(motif)] % len(chord)] + 12 + (12 if bar >= 16 and idx % 3 == 2 else 0)
            hz = midi_hz(note)
            mod = np.sin(2.0 * math.pi * hz * 3.0 * ta) * np.exp(-ta * 24.0) * 0.58
            sig = (np.sin(2.0 * math.pi * hz * ta + mod) + 0.18 * np.sin(2.0 * math.pi * hz * 2.0 * ta)) * aenv * lvl
            pan = 0.25 + 0.50 * (0.5 + 0.5 * math.sin(s * 0.85 + bar * 0.4))
            add_wrap(lead, int(round((bar * 16 + s) * step_s * SR)), np.column_stack([sig * (1.0 - pan), sig * pan]))
            midi.add("CelestaRush", 2, note, int(lvl * 90), bar * 4 + s * 0.25, 0.35)
    lead = room_reverb(ping_pong_delay(bp_fft(lead, 500.0, 9400.0), beat_s * 0.75, 0.48, 0.48, 460.0, 8800.0), 0.34, 380.0, 8200.0) * 0.48

    fx = mk_risers_and_crashes(rng, n, bar_s, (8, 16, 24, 32), (0, 8, 16, 24), 1100.0, 11000.0)
    return bpm, bars, "F# minor / A major", "High-Energy Melodic Liquid DnB / Arctic Rush", [drums, bass, chords, lead, fx], midi


# ==============================================================================
# 4. NEON RAIN — High-Energy Cyberpunk Electro / Dark Outrun (128 BPM, 32 bars, Cm)
# ==============================================================================

def synth_night() -> tuple[float, int, str, str, list[np.ndarray], MidiData]:
    bpm, bars = 128.0, 32
    beat_s = 60.0 / bpm
    step_s = beat_s / 4.0
    bar_s = beat_s * 4.0
    n = int(round(bars * bar_s * SR))
    rng = np.random.default_rng(202604)
    midi = MidiData(bpm=bpm, bars=bars, title="Drive Night Cyberpunk Electro")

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

    drums = np.zeros((n, 2), dtype=np.float64)
    kick = mk_kick(44.0, 128.0, 7.6, 0.24, 1.42, 0.36)
    snare = mk_gated_snare(rng, 182.0, 0.165)
    ch = mk_hat(rng, 0.052, 68.0, 0.90, 3800.0, 13800.0)
    oh = mk_hat(rng, 0.19, 18.0, 1.15, 3800.0, 14200.0)
    kick_hits: list[int] = []

    for bar in range(bars):
        is_fill = bar in (7, 15, 23, 31)
        for beat in range(4):
            pos = int(round((bar * 4 + beat) * beat_s * SR))
            if not (is_fill and beat == 3):
                add_wrap(drums, pos, kick * 0.96)
                kick_hits.append(pos)
                midi.add("Drums", 9, 36, 120, bar * 4 + beat, 0.28)
            elif bar == 31:
                add_wrap(drums, pos, kick * 0.80)
                add_wrap(drums, pos + int(0.5 * beat_s * SR), kick * 0.92)
            if beat in (1, 3) and not (is_fill and beat == 3):
                add_wrap(drums, pos, snare * 0.90)
                midi.add("Drums", 9, 38, 114, bar * 4 + beat, 0.26)
            if bar >= 4:
                add_wrap(drums, pos + int(round(0.5 * beat_s * SR)), oh * 0.22)
        for s in range(16):
            pos = int(round((bar * 16 + s) * step_s * SR))
            add_wrap(drums, pos, ch * (0.17 if s % 4 == 2 else (0.11 if s % 2 == 0 else 0.13)))
        if is_fill:
            for k in range(4):
                add_wrap(drums, int(round((bar * 16 + 12 + k) * step_s * SR)), snare * (0.50 + 0.15 * k))

    sc = mk_sc_env(n, kick_hits, beat_s, 0.68, 9.6)

    # Relentless rolling 16th analog Moog/Reese bass with smooth 4-bar circular filter sweep!
    bass = np.zeros((n, 2), dtype=np.float64)
    blen = int(round(step_s * 1.12 * SR))
    tb = np.arange(blen, dtype=np.float64) / SR
    for bar in range(bars):
        root, _ = prog(bar)
        for s in range(16):
            vel = 0.64 if s % 4 == 0 else (0.92 if s % 4 == 2 else 0.78)
            note = root + (12 if s in (7, 14) and bar >= 8 else 0)
            hz = midi_hz(note)
            sub = np.sin(2.0 * math.pi * hz * tb) * 0.70
            s1 = bl_saw(np.cumsum(np.full(blen, hz * 1.008)) / SR, 9)
            s2 = bl_saw(np.cumsum(np.full(blen, hz * 0.992)) / SR, 9)
            env = np.minimum(1.0, tb / 0.004) * np.exp(-tb * 10.5)
            add_wrap(bass, int(round((bar * 16 + s) * step_s * SR)), np.column_stack([(sub + s1 * 0.44) * env * vel, (sub + s2 * 0.44) * env * vel]))
            midi.add("Reese16th", 0, note, int(vel * 116), bar * 4 + s * 0.25, 0.22)
    bass_lo = lp_fft(bass, 420.0)
    bass_hi = lp_fft(bass, 1080.0)
    lfo = (0.5 - 0.5 * np.cos(2.0 * math.pi * np.arange(n) / (4.0 * bar_s * SR)))[:, None]
    bass = np.tanh((bass_lo * (1.0 - lfo) + bass_hi * lfo) * 1.32) * sc[:, None] * 0.48

    # Sweeping Blade-Runner dark brass pads
    chords = np.zeros((n, 2), dtype=np.float64)
    plen = int(round(bar_s * 2.0 * SR))
    tp = np.arange(plen, dtype=np.float64) / SR
    penv = np.minimum(1.0, tp / 0.18) * np.minimum(1.0, (bar_s * 2.0 - tp) / 0.22)
    for b0 in range(0, bars, 2):
        _, notes = prog(b0)
        pl = np.zeros(plen, dtype=np.float64)
        pr = np.zeros(plen, dtype=np.float64)
        for idx, note in enumerate(notes):
            hz = midi_hz(note)
            det = 0.0075 + 0.0014 * (idx % 3)
            s1 = bl_saw(hz * (1.0 - det) * tp, 8)
            s2 = bl_saw(hz * (1.0 + det) * tp, 8)
            pan = 0.24 + 0.52 * (idx / max(1, len(notes) - 1))
            pl += (s1 * (1.0 - pan) + s2 * pan * 0.55) * 0.19
            pr += (s2 * pan + s1 * (1.0 - pan) * 0.55) * 0.19
            midi.add("NoirPad", 1, note, 82, b0 * 4, 7.6)
        add_wrap(chords, int(round(b0 * bar_s * SR)), np.column_stack([pl, pr]) * penv[:, None])
    chords = room_reverb(bp_fft(chords, 170.0, 2300.0), 0.36, 190.0, 4600.0, 1.25) * (0.40 + 0.60 * sc)[:, None] * 0.40

    # Pulsing neon 16th arp + electrifying midnight highway lead
    lead = np.zeros((n, 2), dtype=np.float64)
    alen = int(round(step_s * 1.35 * SR))
    ta = np.arange(alen, dtype=np.float64) / SR
    aenv = np.minimum(1.0, ta / 0.003) * np.exp(-ta * 11.0)
    motif = [0, 2, 3, 1, 2, 3, 0, 2]
    for bar in range(bars):
        _, chord = prog(bar)
        steps = [0, 2, 3, 6, 8, 10, 11, 14] if bar < 16 else [0, 2, 3, 4, 6, 8, 10, 11, 12, 14, 15]
        lvl = 0.65 if bar < 8 else (0.86 if bar < 24 else 0.98)
        for idx, s in enumerate(steps):
            note = chord[motif[(idx + bar) % len(motif)] % len(chord)] + 12 + (12 if bar >= 16 and s in (3, 11, 15) else 0)
            hz = midi_hz(note)
            sig = (bl_saw(hz * 1.005 * ta, 6) * 0.56 + bl_sq(hz * 0.995 * ta, 5) * 0.32) * aenv * lvl
            pan = 0.30 + 0.40 * (0.5 + 0.5 * math.sin(s * 0.8))
            add_wrap(lead, int(round((bar * 16 + s) * step_s * SR)), np.column_stack([sig * (1.0 - pan), sig * pan]))
            midi.add("NeonArp", 2, note, int(lvl * 90), bar * 4 + s * 0.25, 0.26)
    lead = room_reverb(ping_pong_delay(bp_fft(lead, 380.0, 5600.0), beat_s * 0.75, 0.46, 0.44, 340.0, 5000.0), 0.28) * (0.64 + 0.36 * sc)[:, None] * 0.44

    fx = mk_risers_and_crashes(rng, n, bar_s, (8, 16, 24, 32), (0, 8, 16, 24), 600.0, 7600.0)
    return bpm, bars, "C minor", "High-Energy Cyberpunk Electro / Dark Outrun", [drums, bass, chords, lead, fx], midi


# ==============================================================================
# 5. VICE CITY — Turbocharged Drift Phonk x Miami Overdrive (142 BPM, 32 bars, Dm)
# ==============================================================================

def synth_vice() -> tuple[float, int, str, str, list[np.ndarray], MidiData]:
    bpm, bars = 142.0, 32
    beat_s = 60.0 / bpm
    step_s = beat_s / 4.0
    bar_s = beat_s * 4.0
    n = int(round(bars * bar_s * SR))
    rng = np.random.default_rng(202605)
    midi = MidiData(bpm=bpm, bars=bars, title="Drive Vice City Drift Phonk Overdrive")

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

    drums = np.zeros((n, 2), dtype=np.float64)
    kick = mk_kick(46.0, 152.0, 10.5, 0.36, 1.92, 0.29)
    snare = mk_snare(rng, 215.0, 22.0, 18.0, 360.0, 12200.0, 0.21, 1.62)
    clap = mk_clap(rng, 780.0, 9600.0)
    ch = mk_hat(rng, 0.040, 86.0, 1.45, 5400.0, 16500.0)
    oh = mk_hat(rng, 0.16, 20.0, 1.60, 5200.0, 16500.0)
    kick_hits: list[int] = []

    for bar in range(bars):
        breakdown = bar in (16, 17)
        is_fill = bar in (7, 15, 17, 31)
        k_steps = [0, 3, 6, 10] if (bar % 2 == 0) else [0, 4, 6, 10, 14]
        for s in k_steps:
            if breakdown and s != 0:
                continue
            pos = int(round((bar * 16 + s) * step_s * SR))
            add_wrap(drums, pos, kick * 0.96)
            kick_hits.append(pos)
            midi.add("Drums", 9, 36, 124, bar * 4 + s * 0.25, 0.20)
        sn_steps = [8] if (breakdown or bar < 4) else [4, 12]
        for s in sn_steps:
            pos = int(round((bar * 16 + s) * step_s * SR))
            add_wrap(drums, pos, snare * 0.94)
            add_wrap(drums, pos, clap * 0.58)
            midi.add("Drums", 9, 38, 122, bar * 4 + s * 0.25, 0.22)
        for s in range(16):
            if breakdown and s % 2 == 1:
                continue
            pos = int(round((bar * 16 + s) * step_s * SR))
            if s == 6 and not breakdown:
                add_wrap(drums, pos, oh * 0.25)
            else:
                add_wrap(drums, pos, ch * (0.20 if s % 4 == 0 else (0.14 if s % 2 == 0 else 0.10)))
        # Razor-sharp triplet/32nd trap hat bursts!
        if not breakdown and (bar % 2 == 1):
            for r in range(6):
                add_wrap(drums, int(round((bar * 16 + 12) * step_s * SR + r * (step_s * 0.5) * SR)), ch * (0.15 + 0.02 * r))
        if is_fill:
            for k in range(4):
                add_wrap(drums, int(round((bar * 16 + 12 + k) * step_s * SR)), snare * (0.60 + 0.15 * k))

    sc = mk_sc_env(n, kick_hits, beat_s * 0.78, 0.72, 12.0)

    # Massive distorted gliding 808 sub-bass with clear midrange growl
    bass = np.zeros((n, 2), dtype=np.float64)
    for bar in range(bars):
        root, _ = prog(bar)
        events = [(0, 6, 0, 0), (6, 4, 0, 12 if bar >= 4 else 0), (10, 6, 0, -5 if bar % 4 == 3 else 0)]
        for s_off, s_len, sa, sb in events:
            blen = int(round(s_len * step_s * SR * 0.96))
            tb = np.arange(blen, dtype=np.float64) / SR
            f0, f1 = midi_hz(root + sa), midi_hz(root + sb)
            gt = np.clip((tb / max(0.05, tb[-1]) - 0.62) / 0.38, 0.0, 1.0)
            ph = np.cumsum(f0 * ((f1 / f0) ** gt)) / SR
            sub = np.sin(2.0 * math.pi * ph) + 0.28 * np.sin(2.0 * math.pi * ph * 2.0)
            env = np.minimum(1.0, tb / 0.0035) * np.exp(-tb * 2.2)
            grit = np.tanh(sub * env * 2.7) * 0.70
            add_wrap(bass, int(round((bar * 16 + s_off) * step_s * SR)), np.column_stack([grit, grit]))
            midi.add("808Glide", 0, root + sa, 122, bar * 4 + s_off * 0.25, s_len * 0.24)
    bass = lp_fft(bass, 480.0) * sc[:, None] * 0.70

    # Bold 80s Miami sunset poly-brass stabs layered with dark Memphis pad
    chords = np.zeros((n, 2), dtype=np.float64)
    stab_len = int(round(0.36 * SR))
    ts = np.arange(stab_len, dtype=np.float64) / SR
    st_env = np.minimum(1.0, ts / 0.010) * np.exp(-ts * 5.6)
    for bar in range(bars):
        _, notes = prog(bar)
        for s in ([0, 6] if bar % 2 == 0 else [0, 10]):
            sl = np.zeros(stab_len, dtype=np.float64)
            sr = np.zeros(stab_len, dtype=np.float64)
            for note in notes:
                hz = midi_hz(note + 12)
                sl += bl_saw(hz * 1.005 * ts, 7) * 0.16
                sr += bl_saw(hz * 0.995 * ts, 7) * 0.16
            add_wrap(chords, int(round((bar * 16 + s) * step_s * SR)), np.column_stack([sl, sr]) * st_env[:, None] * (0.95 if bar >= 18 else 0.72))
            midi.add("MiamiBrass", 1, notes[0] + 12, 92, bar * 4 + s * 0.25, 0.75)
    chords = room_reverb(bp_fft(chords, 240.0, 3600.0), 0.30) * (0.48 + 0.52 * sc)[:, None] * 0.42

    # Iconic TR-808 Drift Phonk cowbell anthem (double-octave overdrive drop on bars 18..31!)
    cowbell = np.zeros((n, 2), dtype=np.float64)
    riff_a = [
        (62, 0, 2), (65, 2, 2), (67, 4, 2), (68, 6, 2), (67, 8, 2), (65, 10, 2), (64, 12, 2), (62, 14, 2),
        (62, 16, 2), (65, 18, 2), (69, 20, 2), (68, 22, 2), (67, 24, 3), (65, 27, 2), (64, 29, 3),
    ]
    riff_b = [
        (62, 0, 2), (69, 2, 2), (68, 4, 2), (67, 6, 2), (65, 8, 2), (67, 10, 2), (64, 12, 2), (61, 14, 2),
        (62, 16, 2), (65, 18, 2), (67, 20, 2), (70, 22, 2), (69, 24, 2), (68, 26, 2), (67, 28, 2), (64, 30, 2),
    ]
    for b0 in range(0, bars, 2):
        if b0 == 16:
            add_wrap(cowbell, int(round(b0 * bar_s * SR)), mk_cowbell_808(midi_hz(62), 0.28) * 0.50)
            midi.add("808Cowbell", 2, 62, 92, b0 * 4, 0.45)
            continue
        riff = riff_a if (b0 % 8) < 4 else riff_b
        double_oct = b0 >= 18
        lvl = 0.86 if b0 < 4 else (0.96 if not double_oct else 1.06)
        for note, s_off, s_len in riff:
            hz = midi_hz(note)
            cb_dur = max(0.16, s_len * step_s * 1.1)
            cb = mk_cowbell_808(hz, cb_dur)
            if double_oct:
                cb = cb * 0.78 + mk_cowbell_808(hz * 2.0, cb_dur) * 0.36
            add_wrap(cowbell, int(round((b0 * 16 + s_off) * step_s * SR)), cb * lvl * 0.62)
            midi.add("808Cowbell", 2, note, int(min(127, lvl * 116)), b0 * 4 + s_off * 0.25, s_len * 0.22)
    cowbell = ping_pong_delay(room_reverb(bp_fft(cowbell, 460.0, 6400.0), 0.22, 420.0, 5800.0, 0.85), step_s * 3.0, 0.26, 0.22) * 0.82

    fx = mk_risers_and_crashes(rng, n, bar_s, (8, 18, 32), (0, 18))
    return bpm, bars, "D minor / Phrygian", "Turbocharged Drift Phonk x Miami Overdrive", [drums, bass, chords, cowbell, fx], midi


TRACK_BUILDERS = [
    ("summer", "summer", synth_summer),
    ("autumn", "autumn", synth_autumn),
    ("winter", "winter", synth_winter),
    ("neon_rain", "night", synth_night),
    ("vice_city", "vice", synth_vice),
]

STEM_NAMES = ["01_drums.wav", "02_bass.wav", "03_chords.wav", "04_lead.wav", "05_fx_ambience.wav"]


def write_wav_stereo(path: Path, data: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = (np.clip(data, -0.999, 0.999) * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def master_via_ardour_2x(rendered: list[tuple[str, str, np.ndarray]]) -> dict[str, np.ndarray]:
    """Master all 5 tracks through Ardour 9's real ACE EQ + ACE Compressor stereo bus.
    Writes each track as a 2x-concatenated loop so slicing the SECOND pass [N : 2N]
    preserves exact compressor continuity across the loop seam!
    """
    stage_root = ARDOUR_ROOT / "_stage"
    if stage_root.exists():
        shutil.rmtree(stage_root)
    stage_sess = stage_root / MASTER_SESSION_NAME
    stage_root.mkdir(parents=True, exist_ok=True)

    lua_script = f"""
create_session("{stage_sess.as_posix()}", "{MASTER_SESSION_NAME}", {SR})
local master = Session:master_out()
local p_eq = ARDOUR.LuaAPI.new_plugin(Session, "urn:ardour:a-eq", ARDOUR.PluginType.LV2, "")
local p_cmp = ARDOUR.LuaAPI.new_plugin(Session, "urn:ardour:a-comp#stereo", ARDOUR.PluginType.LV2, "")
assert(not p_eq:isnil(), "ACE EQ missing")
assert(not p_cmp:isnil(), "ACE Comp missing")
master:add_processor_by_index(p_eq, 0, nil, true)
master:add_processor_by_index(p_cmp, 1, nil, true)

-- ACE EQ: +1.2 dB @ 85 Hz (drive), -2.5 dB @ 3.1 kHz (anti-fatigue), +1.2 dB @ 10.5 kHz (air)
ARDOUR.LuaAPI.set_processor_param(p_eq, 0, 85.0)
ARDOUR.LuaAPI.set_processor_param(p_eq, 1, 1.2)
ARDOUR.LuaAPI.set_processor_param(p_eq, 8, 3100.0)
ARDOUR.LuaAPI.set_processor_param(p_eq, 9, -2.5)
ARDOUR.LuaAPI.set_processor_param(p_eq, 10, 1.3)
ARDOUR.LuaAPI.set_processor_param(p_eq, 14, 10500.0)
ARDOUR.LuaAPI.set_processor_param(p_eq, 15, 1.2)

-- ACE Compressor (stereo): punchy bus glue (att=14ms, rel=85ms, kn=3, rat=2.6, thr=-11dB, mak=+2.5dB)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 0, 14.0)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 1, 85.0)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 2, 3.0)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 3, 2.6)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 4, -11.0)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 5, 2.5)

local tl = Session:new_audio_track(2, 2, ARDOUR.RouteGroup(), 1, "DriveBGM", ARDOUR.PresentationInfo.max_order, ARDOUR.TrackMode.Normal, true)
assert(not tl:empty(), "Track creation failed")
Session:save_state("")
close_session()
"""
    lua_path = ARDOUR_ROOT / "_build_bgm_master.lua"
    lua_path.write_text(lua_script, encoding="utf-8")
    print("\n[Ardour 9] Creating DriveBGM_Master session with ACE EQ + ACE Compressor...")
    subprocess.run(["ardour9-lua", str(lua_path)], check=True, capture_output=True, text=True)
    lua_path.unlink(missing_ok=True)

    audio_dir = stage_sess / "interchange" / MASTER_SESSION_NAME / "audiofiles"
    audio_dir.mkdir(parents=True, exist_ok=True)

    slots: list[tuple[str, str, int, int, int]] = []  # (slug, wav_name, single_n, doubled_n, start_s)
    cursor = 0
    for biome, slug, mix in rendered:
        # Headroom to -3 dBFS before Ardour bus compressor
        pk = float(np.max(np.abs(mix)))
        pre = mix * ((0.70 / pk) if pk > 1e-6 else 1.0)
        doubled = np.concatenate([pre, pre], axis=0)
        wav_name = f"bgm_2x_{slug}.wav"
        write_wav_stereo(audio_dir / wav_name, doubled)
        slots.append((slug, wav_name, mix.shape[0], doubled.shape[0], cursor))
        cursor += doubled.shape[0] + GUARD_SAMPLES

    if MASTER_SESSION_DIR.exists():
        shutil.rmtree(MASTER_SESSION_DIR)
    shutil.move(str(stage_sess), str(MASTER_SESSION_DIR))
    shutil.rmtree(stage_root, ignore_errors=True)

    ardour_xml = MASTER_SESSION_DIR / f"{MASTER_SESSION_NAME}.ardour"
    xml_text = ardour_xml.read_text(encoding="utf-8")
    m_id = re.search(r'id-counter="(\d+)"', xml_text)
    if not m_id:
        raise RuntimeError("Missing id-counter in DriveBGM_Master.ardour")
    next_id = int(m_id.group(1)) + 10

    def alloc_id() -> int:
        nonlocal next_id
        v = next_id
        next_id += 1
        return v

    src_lines = ["  <Sources>"]
    reg_lines = ["  <Regions>"]
    pl_regions = []
    loc_lines = [
        "  <Locations>",
        f'    <Location id="{alloc_id()}" name="session" start="a0" end="a{cursor * SUPERCLOCK_PER_SAMPLE}" flags="IsSessionRange" locked="0" timestamp="1735370000" cue="0"/>',
    ]

    for idx, (slug, wav_name, _sn, dn, start_sample) in enumerate(slots):
        s0, s1 = alloc_id(), alloc_id()
        rwf, rpl = alloc_id(), alloc_id()
        stem = Path(wav_name).stem
        len_ticks = dn * SUPERCLOCK_PER_SAMPLE
        pos_ticks = start_sample * SUPERCLOCK_PER_SAMPLE
        for ch, sid in ((0, s0), (1, s1)):
            src_lines.append(
                f'    <Source name="{wav_name}" type="audio" flags="" id="{sid}" '
                f'natural-position="a0" channel="{ch}" origin="{wav_name}" gain="1"/>'
            )
        # Ardour 9 timecnt format: position="a0" length="a<len>@a<pos>" ancestral-length="a0@a0"
        reg_lines.append(
            f'    <Region name="{stem}" muted="0" opaque="1" locked="0" video-locked="0" '
            f'automatic="0" whole-file="1" import="0" external="0" sync-marked="0" left-of-split="0" '
            f'right-of-split="0" hidden="0" position-locked="0" valid-transients="0" start="a0" '
            f'length="a{len_ticks}@a0" sync-position="a0" ancestral-start="a0" ancestral-length="a0@a0" '
            f'stretch="1" shift="1" layering-index="0" tags="" contents="0" rgroup="0" '
            f'id="{rwf}" type="audio" first-edit="nothing" source-0="{s0}" source-1="{s1}" '
            f'master-source-0="{s0}" master-source-1="{s1}" channels="2" position="a0"/>'
        )
        pl_regions.append(
            f'      <Region name="{slug}_2x" muted="0" opaque="1" locked="0" video-locked="0" '
            f'automatic="0" whole-file="0" import="0" external="0" sync-marked="0" left-of-split="0" '
            f'right-of-split="0" hidden="0" position-locked="0" valid-transients="0" start="a0" '
            f'length="a{len_ticks}@a{pos_ticks}" sync-position="a0" ancestral-start="a0" ancestral-length="a0@a0" '
            f'stretch="1" shift="1" layering-index="{idx}" tags="" contents="0" rgroup="0" '
            f'id="{rpl}" type="audio" first-edit="nothing" source-0="{s0}" source-1="{s1}" '
            f'master-source-0="{s0}" master-source-1="{s1}" channels="2" position="a{pos_ticks}"/>'
        )
        loc_lines.append(
            f'    <Location id="{alloc_id()}" name="{slug}" start="a{pos_ticks}" end="a{pos_ticks}" flags="IsMark" locked="0" timestamp="{1735370000 + idx}" cue="0"/>'
        )

    src_lines.append("  </Sources>")
    reg_lines.append("  </Regions>")
    loc_lines.append("  </Locations>")

    xml_text = xml_text.replace("  <Sources/>", "\n".join(src_lines), 1)
    xml_text = xml_text.replace("  <Regions/>", "\n".join(reg_lines), 1)
    xml_text = xml_text.replace("  <Locations/>", "\n".join(loc_lines), 1)
    xml_text = re.sub(
        r'(<Playlist id="\d+" name="DriveBGM\.1"[^>]*?)/>',
        lambda m: m.group(1) + ">\n" + "\n".join(pl_regions) + "\n    </Playlist>",
        xml_text,
        count=1,
    )
    xml_text = re.sub(r'id-counter="\d+"', f'id-counter="{next_id}"', xml_text, count=1)
    ardour_xml.write_text(xml_text, encoding="utf-8")

    master_out = ARDOUR_ROOT / "drive_bgm_ardour_bus.wav"
    master_out.unlink(missing_ok=True)
    print(f"[Ardour 9] Exporting 2x-loop master bus ({cursor / SR:.1f}s) via ardour9-export...")
    exp = subprocess.run(
        ["ardour9-export", "-b", "16", "-s", str(SR), "-o", str(master_out), str(MASTER_SESSION_DIR), MASTER_SESSION_NAME],
        stdin=subprocess.DEVNULL,
        capture_output=True,
        text=True,
        timeout=120,
    )
    if exp.returncode != 0 or not master_out.exists():
        raise RuntimeError(f"ardour9-export failed (code {exp.returncode}):\n{exp.stdout}\n{exp.stderr}")

    with wave.open(str(master_out), "rb") as wf:
        ch = wf.getnchannels()
        raw = np.frombuffer(wf.readframes(wf.getnframes()), dtype="<i2").reshape(-1, ch).astype(np.float64) / 32767.0
    if ch == 1:
        raw = np.column_stack([raw[:, 0], raw[:, 0]])

    mastered: dict[str, np.ndarray] = {}
    for slug, _wav_name, sn, _dn, start_sample in slots:
        # Slice the SECOND pass [start + N : start + 2N] so ACE Compressor state wraps seamlessly!
        p2_start = start_sample + sn
        p2_end = p2_start + sn
        seg = raw[p2_start:p2_end].copy()
        if seg.shape[0] < sn:
            raise RuntimeError(f"Ardour export truncated for {slug}: got {seg.shape[0]} < {sn}")
        pk = float(np.max(np.abs(seg)))
        if pk <= 0.15:
            raise RuntimeError(f"Ardour rendered too-quiet track {slug}: peak={pk:.4f}")
        mastered[slug] = seg
    return mastered


def main() -> None:
    print(f"Generating {len(TRACK_BUILDERS)} atmospheric + high-drive BGM tracks...")
    meta: list[tuple[str, str, float, int, str, str, list[np.ndarray], MidiData]] = []
    pre_mixes: list[tuple[str, str, np.ndarray]] = []
    for biome, slug, builder in TRACK_BUILDERS:
        bpm, bars, key_label, genre_label, stems, midi = builder()
        loop_s = (60.0 / bpm) * 4.0 * bars
        print(f"  [{biome}] '{slug}' — {genre_label} | {bpm:.0f} BPM, {bars} bars ({loop_s:.2f}s), {key_label}")
        raw_mix = sum(stems)
        meta.append((biome, slug, bpm, bars, key_label, genre_label, stems, midi))
        pre_mixes.append((biome, slug, raw_mix))

    mastered_map = master_via_ardour_2x(pre_mixes)
    target_rms = 10.0 ** (-10.2 / 20.0)

    print("\nFinalizing loudness-matched seamless loops & encoding OGG (< 3 MB):")
    for biome, slug, bpm, bars, key_label, genre_label, stems, midi in meta:
        loop_s = (60.0 / bpm) * 4.0 * bars
        seg = mastered_map[slug]

        # Gentle loudness match toward -10.2 dBFS RMS with -1.0 dBFS peak ceiling
        drive = 1.0
        cur_rms = float(np.sqrt(np.mean(seg ** 2))) + 1e-9
        if cur_rms < target_rms * 0.94:
            for _ in range(5):
                sat = np.tanh(seg * drive) / np.tanh(drive)
                sat *= 0.89 / (float(np.max(np.abs(sat))) + 1e-9)
                r = float(np.sqrt(np.mean(sat ** 2))) + 1e-9
                if r >= target_rms * 0.95 or drive >= 3.2:
                    break
                drive = min(3.2, drive * (target_rms / r) ** 1.2)
            out = sat
        else:
            out = seg * min(0.89 / (float(np.max(np.abs(seg))) + 1e-9), target_rms / cur_rms)

        # Gentle 4 ms circular micro-crossfade across sample boundary -> exact zero click
        xfade = 176
        ramp = 0.5 * (1.0 - np.cos(np.linspace(0.0, math.pi, xfade)))
        avg = (out[0] + out[-1]) * 0.5
        out[:xfade] = out[:xfade] * ramp[:, None] + avg * (1.0 - ramp[:, None])
        out[-xfade:] = out[-xfade:] * ramp[::-1, None] + avg * (1.0 - ramp[::-1, None])

        sl = abs(float(out[0, 0] - out[-1, 0]))
        sr_d = abs(float(out[0, 1] - out[-1, 1]))
        rms_db = 20.0 * math.log10(float(np.sqrt(np.mean(out ** 2))) + 1e-9)
        peak_db = 20.0 * math.log10(float(np.max(np.abs(out))) + 1e-9)
        if sl >= 0.002 or sr_d >= 0.002:
            raise RuntimeError(f"{slug} loop seam delta too high: {sl:.5f}/{sr_d:.5f}")

        ardour_dir = ARDOUR_ROOT / slug
        ardour_dir.mkdir(parents=True, exist_ok=True)
        master_wav = ardour_dir / f"drive_bgm_{slug}_master.wav"
        write_wav_stereo(master_wav, out)
        stem_scale = float(np.sqrt(np.mean(out ** 2))) / (float(np.sqrt(np.mean(sum(stems) ** 2))) + 1e-9)
        for sname, sdata in zip(STEM_NAMES, stems):
            write_wav_stereo(ardour_dir / sname, np.clip(sdata * stem_scale, -0.99, 0.99))
        write_midi_file(ardour_dir / f"drive_bgm_{slug}.mid", midi)
        (ardour_dir / "README_ARDOUR.txt").write_text(
            make_track_readme(biome, slug, genre_label, key_label, bpm, bars, loop_s),
            encoding="utf-8",
        )

        out_ogg = SFX_DIR / f"drive_bgm_{slug}.ogg"
        out_ogg.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(master_wav), "-c:a", "libvorbis", "-q:a", "4", str(out_ogg)], check=True)
        size_b = out_ogg.stat().st_size
        print(f"  {slug:7s} | {bpm:3.0f} BPM | RMS={rms_db:6.2f} dBFS | Peak={peak_db:5.2f} dBFS | Seam={sl:.5f}/{sr_d:.5f} | OGG={size_b/1048576:.2f} MB")
        if size_b >= MAX_OGG_BYTES:
            raise RuntimeError(f"{out_ogg.name} exceeded 3 MB: {size_b/1048576:.2f} MB")

    print("\nAll 5 high-drive atmospheric BGM tracks mastered via Ardour 9 successfully!")


if __name__ == "__main__":
    main()
