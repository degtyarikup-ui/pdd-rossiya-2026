#!/usr/bin/env python3
"""Generate 5 brand-new, studio-sampled atmospheric + high-drive BGM tracks
for Drive using FluidSynth 2.6.3 + MuseScore General Studio SoundFont (.sf3),
clean per-stem mixing, and gentle breathable Ardour 9 mastering (2x-loop pass).

All 5 tracks are completely new compositions (new keys, chords, melodies, grooves)
with REAL sampled acoustic & electric instruments (no harsh raw oscillators!):

  1. summer    -> drive_bgm_summer.ogg  (122 BPM, 32 bars, G major)   Sunlit Jazz-Fusion / Gran Turismo Highway
  2. autumn    -> drive_bgm_autumn.ogg  (126 BPM, 32 bars, A minor)   Cinematic Strings-Breakbeat / Golden Horizon
  3. winter    -> drive_bgm_winter.ogg  (136 BPM, 32 bars, B minor)   Nordic Trance-Orchestra / Snowstorm Express
  4. neon_rain -> drive_bgm_night.ogg   (124 BPM, 32 bars, F minor)   Tokyo Midnight Acid-Jazz / Future Bass-House
  5. vice_city -> drive_bgm_vice.ogg    (148 BPM, 32 bars, C# minor)  Miami Turbo Eurobeat / Electro-Funk Overdrive

Outputs:
  - game_godot/drive_sfx/drive_bgm_<slug>.ogg (Vorbis -q:a 4, strictly < 3 MB each)
  - output/drive_bgm_ardour/<slug>/ (git-ignored stems, master WAV, .mid, README_ARDOUR.txt)
  - output/drive_bgm_ardour/DriveBGM_Master/DriveBGM_Master.ardour (real Ardour 9 session)
"""
from __future__ import annotations

import math
import re
import shutil
import struct
import subprocess
import tempfile
import wave
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np

SR = 44100
PPQN = 480
SUPERCLOCK_PER_SAMPLE = 282_240_000 // SR  # 6400 ticks/sample @ 44.1 kHz
GUARD_SAMPLES = int(round(1.0 * SR))

ROOT = Path(__file__).resolve().parents[2]
SF_PATH = ROOT / "scratch" / "soundfonts" / "MuseScore_General.sf3"
SFX_DIR = ROOT / "game_godot" / "drive_sfx"
ARDOUR_ROOT = ROOT / "output" / "drive_bgm_ardour"
MASTER_SESSION_NAME = "DriveBGM_Master"
MASTER_SESSION_DIR = ARDOUR_ROOT / MASTER_SESSION_NAME
MAX_OGG_BYTES = 3 * 1024 * 1024


# --- MIDI Type 1 builder with Program Changes, CC7/CC10/CC11 & pitch-clean looping ---

@dataclass
class MidiEvent:
    tick: int
    order: int
    payload: bytes


@dataclass
class StemMidi:
    name: str
    channel: int     # 0..15 (drums = 9)
    program: int     # GM program 0..127
    bank_msb: int = 0
    pan: int = 64
    volume: int = 112
    events: list[MidiEvent] = field(default_factory=list)

    def note(self, pitch: int, vel: int, start_beat: float, dur_beat: float, ch: int | None = None) -> None:
        c = self.channel if ch is None else ch
        st = max(0, int(round(start_beat * PPQN)))
        en = max(st + 18, int(round((start_beat + dur_beat) * PPQN)))
        p = max(0, min(127, int(pitch)))
        v = max(1, min(127, int(vel)))
        self.events.append(MidiEvent(st, 2, bytes([0x90 | c, p, v])))
        self.events.append(MidiEvent(en, 1, bytes([0x80 | c, p, 0])))


def _vlq(val: int) -> bytes:
    val = max(0, int(val))
    out = [val & 0x7F]
    val >>= 7
    while val:
        out.append((val & 0x7F) | 0x80)
        val >>= 7
    out.reverse()
    return bytes(out)


def _chunk(tag: bytes, data: bytes) -> bytes:
    return tag + struct.pack(">I", len(data)) + data


def _build_track_bytes(stem: StemMidi, loop_ticks: int, repeat: int) -> bytes:
    all_ev: list[MidiEvent] = []
    # Setup Bank Select (skip MSB for drums Ch 9 so FluidSynth uses standard drum bank 128), Program, Pan, Volume
    if stem.channel != 9 and stem.bank_msb > 0:
        all_ev.append(MidiEvent(0, 0, bytes([0xB0 | stem.channel, 0, stem.bank_msb & 0x7F])))
    all_ev.append(MidiEvent(0, 0, bytes([0xC0 | stem.channel, stem.program & 0x7F])))
    all_ev.append(MidiEvent(0, 0, bytes([0xB0 | stem.channel, 7, max(1, min(127, stem.volume))])))
    all_ev.append(MidiEvent(0, 0, bytes([0xB0 | stem.channel, 10, max(0, min(127, stem.pan))])))
    all_ev.append(MidiEvent(0, 0, bytes([0xB0 | stem.channel, 11, 127])))

    for r in range(repeat):
        off = r * loop_ticks
        for ev in stem.events:
            if ev.tick < loop_ticks * 2:  # keep natural short tails into next pass
                all_ev.append(MidiEvent(ev.tick + off, ev.order, ev.payload))
    all_ev.sort(key=lambda e: (e.tick, e.order))

    tb = bytearray()
    nb = stem.name.encode("ascii", "replace")
    tb += b"\x00\xFF\x03" + _vlq(len(nb)) + nb
    prev = 0
    for ev in all_ev:
        tb += _vlq(ev.tick - prev) + ev.payload
        prev = ev.tick
    end_tick = max(prev, repeat * loop_ticks)
    tb += _vlq(end_tick - prev) + b"\xFF\x2F\x00"
    return _chunk(b"MTrk", bytes(tb))


def write_midi(path: Path, title: str, bpm: float, bars: int, stems: list[StemMidi], repeat: int = 1) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    us_per_beat = int(round(60_000_000.0 / bpm))
    loop_ticks = bars * 4 * PPQN
    t0 = bytearray()
    tb_title = title.encode("ascii", "replace")
    t0 += b"\x00\xFF\x03" + _vlq(len(tb_title)) + tb_title
    t0 += b"\x00\xFF\x58\x04\x04\x02\x18\x08"
    t0 += b"\x00\xFF\x51\x03" + struct.pack(">I", us_per_beat)[1:]
    t0 += b"\x00\xFF\x2F\x00"
    tracks = [_chunk(b"MTrk", bytes(t0))]
    for s in stems:
        tracks.append(_build_track_bytes(s, loop_ticks, repeat))
    path.write_bytes(_chunk(b"MThd", struct.pack(">HHH", 1, len(tracks), PPQN)) + b"".join(tracks))


# --- Clean FluidSynth 2x-pass stem rendering + subtle studio DSP ---

def render_stem_2x(stem_group: list[StemMidi], title: str, bpm: float, bars: int, single_n: int, tmp_dir: Path, gain: float = 0.85) -> np.ndarray:
    """Render a stem (one or more layered MIDI channels) as a 2x loop in FluidSynth
    and slice the SECOND pass [N : 2N] so real acoustic tails wrap seamlessly!"""
    mid_path = tmp_dir / f"{title}.mid"
    wav_path = tmp_dir / f"{title}.wav"
    write_midi(mid_path, title, bpm, bars, stem_group, repeat=2)
    subprocess.run(
        [
            "fluidsynth", "-ni", "-q",
            "-T", "wav",
            "-F", str(wav_path),
            "-r", str(SR),
            "-g", f"{gain:.2f}",
            "-o", "synth.reverb.active=0",
            "-o", "synth.chorus.active=0",
            "-o", "synth.polyphony=256",
            str(SF_PATH),
            str(mid_path),
        ],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    with wave.open(str(wav_path), "rb") as wf:
        ch = wf.getnchannels()
        frames = wf.getnframes()
        raw = np.frombuffer(wf.readframes(frames), dtype="<i2").reshape(-1, ch).astype(np.float64) / 32767.0
    if ch == 1:
        raw = np.column_stack([raw[:, 0], raw[:, 0]])
    need = single_n * 2
    if raw.shape[0] < need:
        pad = np.zeros((need - raw.shape[0], 2), dtype=np.float64)
        raw = np.concatenate([raw, pad], axis=0)
    return raw[single_n:need].copy()


def fft_hp(x: np.ndarray, cutoff_hz: float, order: int = 4) -> np.ndarray:
    freqs = np.fft.rfftfreq(x.shape[0], d=1.0 / SR)
    h = 1.0 - 1.0 / (1.0 + (freqs / max(20.0, cutoff_hz)) ** order)
    out = np.empty_like(x)
    for ch in range(2):
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch]) * h, n=x.shape[0])
    return out


def fft_lp(x: np.ndarray, cutoff_hz: float, order: int = 3) -> np.ndarray:
    freqs = np.fft.rfftfreq(x.shape[0], d=1.0 / SR)
    h = 1.0 / (1.0 + (freqs / max(40.0, cutoff_hz)) ** order)
    out = np.empty_like(x)
    for ch in range(2):
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch]) * h, n=x.shape[0])
    return out


def fft_bell(x: np.ndarray, freq_hz: float, gain_db: float, bw: float = 0.65) -> np.ndarray:
    freqs = np.fft.rfftfreq(x.shape[0], d=1.0 / SR)
    safe_f = np.maximum(freqs, 1.0)
    dist = np.log2(safe_f / freq_hz) / max(0.1, bw)
    gain = 10.0 ** ((gain_db * np.exp(-0.5 * dist * dist)) / 20.0)
    out = np.empty_like(x)
    for ch in range(2):
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch]) * gain, n=x.shape[0])
    return out


def bp_fft(x: np.ndarray, lo_hz: float, hi_hz: float) -> np.ndarray:
    return fft_lp(fft_hp(x, lo_hz, 4), hi_hz, 4)


def ping_pong_delay(x: np.ndarray, delay_s: float, feedback: float, mix: float) -> np.ndarray:
    n = x.shape[0]
    d = int(round(delay_s * SR))
    wet = np.zeros_like(x)
    in_l, in_r = x[:, 0], x[:, 1]
    g = 1.0
    for tap in range(1, 6):
        sh = (d * tap) % n
        g *= feedback
        if tap % 2 == 1:
            wet[:, 0] += np.roll(in_r, sh) * g
            wet[:, 1] += np.roll(in_l, sh) * g
        else:
            wet[:, 0] += np.roll(in_l, sh) * g
            wet[:, 1] += np.roll(in_r, sh) * g
    return x + bp_fft(wet, 320.0, 4800.0) * mix


def studio_reverb(x: np.ndarray, mix: float = 0.18, scale_t: float = 1.0) -> np.ndarray:
    n = x.shape[0]
    taps = [
        (0.023, 0.32, 0.08), (0.037, 0.10, 0.30), (0.059, 0.25, 0.07), (0.089, 0.08, 0.23),
        (0.127, 0.19, 0.06), (0.179, 0.07, 0.17), (0.241, 0.13, 0.10), (0.311, 0.09, 0.12),
    ]
    wet = np.zeros_like(x)
    for dt, gl, gr in taps:
        s = int(round(dt * scale_t * SR)) % n
        wet[:, 0] += np.roll(x[:, 0], s) * gl + np.roll(x[:, 1], (s + 37) % n) * (gr * 0.45)
        wet[:, 1] += np.roll(x[:, 1], s) * gr + np.roll(x[:, 0], (s + 53) % n) * (gl * 0.45)
    return x + bp_fft(wet, 240.0, 5600.0) * mix


def make_light_sidechain(n: int, kick_beats: list[float], beat_s: float, depth: float = 0.34) -> np.ndarray:
    sc = np.ones(n, dtype=np.float64)
    blen = int(round(beat_s * SR))
    bt = np.arange(blen, dtype=np.float64) / SR
    curve = 1.0 - depth * np.exp(-bt * 10.5)
    hd = min(blen, int(0.005 * SR))
    curve[:hd] = np.linspace(1.0, curve[hd], hd)
    for b in kick_beats:
        p = int(round(b * beat_s * SR)) % n
        end = p + blen
        if end <= n:
            sc[p:end] = np.minimum(sc[p:end], curve)
    return sc


def rms_norm(x: np.ndarray, target_rms: float) -> np.ndarray:
    r = float(np.sqrt(np.mean(x ** 2)))
    if r < 1e-6:
        return x
    return x * (target_rms / r)


@dataclass
class TrackPlan:
    biome: str
    slug: str
    title: str
    genre: str
    key_label: str
    bpm: float
    bars: int
    drum_stems: list[StemMidi]
    bass_stems: list[StemMidi]
    harmony_stems: list[StemMidi]
    lead_stems: list[StemMidi]
    accent_stems: list[StemMidi]
    kick_beats: list[float]
    sc_depth: float = 0.34
    bass_lp: float = 520.0
    lead_delay_beats: float = 0.75
    lead_delay_mix: float = 0.22
    harm_rev: float = 0.20
    lead_rev: float = 0.24
    accent_rev: float = 0.30
    # Stem balance weights (relative RMS before final Ardour master)
    w_drums: float = 0.20
    w_bass: float = 0.16
    w_harm: float = 0.11
    w_lead: float = 0.13
    w_accent: float = 0.08


# GM Drum Note reference:
# 36=Kick1, 35=Kick2, 37=SideStick, 38=Snare1, 40=Snare2, 39=Clap,
# 42=CHat, 44=PHat, 46=OHat, 49=Crash1, 57=Crash2, 51=Ride1, 53=RideBell,
# 41=LowFloorTom, 45=LowTom, 47=MidTom, 48=HiMidTom, 50=HiTom,
# 54=Tambourine, 69=Cabasa, 70=Maracas, 62=MuteHiConga, 63=OpenHiConga, 64=LowConga


# ==============================================================================
# 1. SUMMER — Sunlit Jazz-Fusion / Gran Turismo Highway (122 BPM, 32 bars, G major)
# ==============================================================================

def plan_summer() -> TrackPlan:
    bpm, bars = 122.0, 32
    # Gmaj9 -> Bm7 -> Cmaj9 -> D13 | Em9 -> A13 -> Cmaj9 -> D9sus4
    sec_a = [
        (43, [54, 57, 59, 62, 66]),  # Gmaj9
        (47, [54, 57, 59, 62, 66]),  # Bm7
        (48, [55, 59, 62, 64, 67]),  # Cmaj9
        (50, [54, 59, 60, 64, 67]),  # D13
    ]
    sec_b = [
        (40, [55, 59, 62, 64, 66]),  # Em9
        (45, [55, 59, 61, 64, 66]),  # A13
        (48, [55, 59, 62, 64, 67]),  # Cmaj9
        (50, [55, 57, 60, 64, 67]),  # D9sus4
    ]

    def prog(b: int):
        cyc = b % 16
        return sec_a[(b // 2) % 4] if cyc < 8 else sec_b[((b - 8) // 2) % 4]

    drums = StemMidi("RoomDrums", 9, 8, pan=64, volume=118)
    perc = StemMidi("LatinPerc", 9, 8, pan=68, volume=92)
    bass = StemMidi("SlapBass", 0, 36, pan=64, volume=118)
    ep = StemMidi("ElectricPiano", 1, 4, pan=52, volume=102)
    bpno = StemMidi("BrightPiano", 2, 1, pan=78, volume=94)
    sax = StemMidi("AltoSax", 3, 65, pan=62, volume=112)
    gtr = StemMidi("CleanGuitar", 4, 27, pan=84, volume=100)
    brass = StemMidi("BrassSection", 5, 61, pan=64, volume=104)
    kicks: list[float] = []

    for bar in range(bars):
        b0 = bar * 4.0
        fill = bar in (7, 15, 23, 31)
        if bar in (0, 8, 16, 24):
            drums.note(49, 102, b0, 1.5)
        ks = [0.0, 1.5, 2.0, 3.5] if bar % 2 == 0 else [0.0, 0.75, 1.5, 2.5, 3.5]
        for k in ks:
            if fill and k >= 3.0:
                continue
            drums.note(36, 114 if k in (0.0, 2.0) else 94, b0 + k, 0.25)
            kicks.append(b0 + k)
        for sn in (1.0, 3.0):
            if fill and sn == 3.0:
                continue
            drums.note(38, 108, b0 + sn, 0.22)
        for gh in (1.75, 2.25, 3.75):
            if not fill:
                drums.note(38, 42, b0 + gh, 0.12)
        for s in range(16):
            st = b0 + s * 0.25
            if s == 14:
                drums.note(46, 86, st, 0.35)
            elif s % 2 == 0:
                drums.note(42 if bar < 16 else 51, 88 if s % 4 == 0 else 66, st, 0.16)
            else:
                drums.note(42, 48, st, 0.10)
            if bar >= 4:
                perc.note(70, 68 if s % 2 == 1 else 46, st, 0.10)
            if bar >= 8 and s in (2, 6, 10, 13, 15):
                perc.note(63 if s in (6, 13) else 62, 82, st, 0.20)
        if fill:
            for j, (pt, off) in enumerate([(48, 3.0), (48, 3.25), (45, 3.5), (41, 3.75)]):
                drums.note(pt, 96 + j * 5, b0 + off, 0.22)

        root, chord = prog(bar)
        # Bouncy jazz-fusion slap bassline
        bpat = [(0.0, 0.4, 0, 112), (0.75, 0.22, 12, 92), (1.0, 0.22, 0, 74), (1.5, 0.42, 7, 100),
                (2.0, 0.35, 0, 108), (2.5, 0.22, 10, 86), (2.75, 0.22, 12, 96), (3.25, 0.22, 7, 84), (3.5, 0.42, 12, 98)]
        for off, dur, semi, vel in bpat:
            bass.note(root - 12 + semi if root > 46 else root + semi, vel, b0 + off, dur)

        # Sunny EP + Bright Piano syncopated fusion comping
        comp_hits = [(0.0, 0.7), (0.75, 0.4), (1.5, 0.8), (2.5, 0.6), (3.25, 0.5)]
        for off, dur in comp_hits:
            for idx, nt in enumerate(chord):
                ep.note(nt, 78 if off in (0.0, 2.5) else 66, b0 + off, dur)
                if bar >= 8 and idx >= 1 and off in (0.75, 2.5, 3.25):
                    bpno.note(nt + 12, 72, b0 + off, dur * 0.65)

        # Punchy Brass Section highway stabs
        if bar >= 4:
            bhits = [(0.0, 0.45), (1.5, 0.35)] if bar % 2 == 0 else [(0.75, 0.35), (2.5, 0.60)]
            if bar in (15, 31):
                bhits.append((3.5, 0.45))
            for off, dur in bhits:
                for nt in chord[1:]:
                    brass.note(nt + 12, 92 if bar >= 16 else 78, b0 + off, dur)

    # Joyful Gran Turismo style Alto Sax & Clean Guitar trading melody!
    sax_a = [(71, 0.0, 0.75), (74, 0.75, 0.5), (78, 1.25, 0.75), (76, 2.0, 1.0), (74, 3.0, 0.75),
             (71, 4.0, 1.0), (69, 5.0, 0.5), (71, 5.5, 0.5), (74, 6.0, 1.5),
             (76, 8.0, 0.75), (79, 8.75, 0.5), (81, 9.25, 0.75), (79, 10.0, 1.0), (76, 11.0, 0.75),
             (74, 12.0, 1.0), (76, 13.0, 0.5), (78, 13.5, 0.5), (79, 14.0, 1.75)]
    sax_b = [(79, 0.0, 0.75), (83, 0.75, 0.5), (81, 1.25, 0.75), (79, 2.0, 1.0), (76, 3.0, 0.75),
             (73, 4.0, 1.0), (76, 5.0, 0.5), (79, 5.5, 0.5), (81, 6.0, 1.5),
             (79, 8.0, 0.75), (76, 8.75, 0.5), (74, 9.25, 0.75), (76, 10.0, 0.75), (79, 10.75, 0.75),
             (81, 12.0, 1.25), (79, 13.5, 0.5), (78, 14.0, 1.75)]
    for b0 in range(0, bars, 4):
        phrase = sax_a if (b0 % 16) < 8 else sax_b
        use_gtr = (b0 % 8) == 4 and b0 < 24
        target = gtr if use_gtr else sax
        for nt, off, dur in phrase:
            target.note(nt, 104 if b0 >= 16 else 92, b0 * 4.0 + off, dur)
            if b0 >= 24:
                gtr.note(nt - 12 if use_gtr else nt, 78, b0 * 4.0 + off + 0.01, dur)

    return TrackPlan(
        biome="summer", slug="summer", title="Drive Summer Jazz-Fusion",
        genre="Sunlit Jazz-Fusion / Gran Turismo Highway", key_label="G major / E minor",
        bpm=bpm, bars=bars,
        drum_stems=[drums, perc], bass_stems=[bass], harmony_stems=[ep, bpno],
        lead_stems=[sax, gtr], accent_stems=[brass],
        kick_beats=kicks, sc_depth=0.28, bass_lp=760.0,
        lead_delay_beats=0.75, lead_delay_mix=0.20, harm_rev=0.18, lead_rev=0.22, accent_rev=0.24,
        w_drums=0.19, w_bass=0.15, w_harm=0.10, w_lead=0.14, w_accent=0.08,
    )


# ==============================================================================
# 2. AUTUMN — Cinematic Strings-Breakbeat / Golden Horizon (126 BPM, 32 bars, Am)
# ==============================================================================

def plan_autumn() -> TrackPlan:
    bpm, bars = 126.0, 32
    # Am9 -> Fmaj7 -> Dm9 -> E7sus4 | Fmaj7 -> G6 -> Em7 -> Am9
    sec_a = [
        (45, [57, 60, 64, 67, 71]),  # Am9
        (41, [53, 57, 60, 64, 69]),  # Fmaj7
        (50, [57, 60, 62, 65, 69]),  # Dm9
        (40, [52, 57, 59, 62, 69]),  # E7sus4
    ]
    sec_b = [
        (41, [53, 57, 60, 64, 69]),  # Fmaj7
        (43, [55, 59, 62, 64, 67]),  # G6
        (40, [55, 59, 62, 64, 67]),  # Em7
        (45, [57, 60, 64, 67, 71]),  # Am9
    ]

    def prog(b: int):
        cyc = b % 16
        return sec_a[(b // 2) % 4] if cyc < 8 else sec_b[((b - 8) // 2) % 4]

    drums = StemMidi("PowerBreakDrums", 9, 16, pan=64, volume=118)
    bass = StemMidi("FingerBass", 0, 33, pan=64, volume=116)
    ac_gtr = StemMidi("SteelGuitar", 1, 25, pan=44, volume=102)
    piano = StemMidi("GrandPiano", 2, 0, pan=70, volume=114)
    strings = StemMidi("StringEnsemble", 3, 48, pan=64, volume=106)
    kicks: list[float] = []

    for bar in range(bars):
        b0 = bar * 4.0
        fill = bar in (7, 15, 23, 31)
        if bar in (0, 8, 16, 24):
            drums.note(49, 108, b0, 1.8)
        # Propulsive breakbeat drive
        ks = [0.0, 1.5, 2.5] if bar % 2 == 0 else [0.0, 0.75, 2.5, 3.25]
        for k in ks:
            if fill and k >= 3.0:
                continue
            drums.note(36, 118 if k == 0.0 else 98, b0 + k, 0.25)
            kicks.append(b0 + k)
        for sn in (1.0, 3.0):
            if fill and sn == 3.0:
                continue
            drums.note(38, 114, b0 + sn, 0.24)
        for gh in (1.75, 2.25):
            drums.note(38, 48, b0 + gh, 0.12)
        for s in range(8):
            st = b0 + s * 0.5
            drums.note(51 if bar >= 8 else 42, 92 if s % 2 == 0 else 72, st, 0.22)
            if bar >= 16:
                drums.note(54, 58, st + 0.25, 0.12)
        if fill:
            for j, (pt, off) in enumerate([(38, 3.0), (48, 3.25), (45, 3.5), (41, 3.75)]):
                drums.note(pt, 100 + j * 4, b0 + off, 0.20)

        root, chord = prog(bar)
        b_root = root - 12 if root > 46 else root
        # Driving 8th-note warm electric bassline
        for s in range(8):
            nt = b_root + (7 if s == 6 and bar % 2 == 1 else (12 if s == 7 and bar >= 16 else 0))
            bass.note(nt, 110 if s % 2 == 0 else 88, b0 + s * 0.5, 0.44)

        # Sparkling Acoustic Steel Guitar driving arpeggio
        arp_idx = [0, 2, 3, 4, 2, 3, 1, 2]
        for s in range(8):
            nt = chord[arp_idx[(s + bar) % len(arp_idx)] % len(chord)]
            ac_gtr.note(nt, 84 if s % 2 == 0 else 68, b0 + s * 0.5, 0.48)
            if bar >= 8 and s in (1, 3, 5, 7):
                ac_gtr.note(nt + 12, 60, b0 + s * 0.5 + 0.25, 0.24)

        # Driving rhythmic Grand Piano chords (energetic Golden Horizon pulse!)
        if bar % 2 == 0:
            for nt in chord:
                strings.note(nt + (12 if bar >= 16 and nt < 64 else 0), 82 if bar < 8 else (98 if bar < 16 else 112), b0, 7.8)
        for st in (0.0, 0.75, 1.5, 2.0, 2.75, 3.5):
            lvl = 94 if st in (0.0, 2.0) else 78
            piano.note(chord[0] - 12, lvl, b0 + st, 0.42)
            for nt in chord[1:4]:
                piano.note(nt, lvl - 8, b0 + st, 0.42)

    # Emotional soaring Grand Piano melody octaves on top!
    mel_a = [(76, 0.0, 0.75), (79, 0.75, 0.5), (76, 1.25, 0.75), (72, 2.0, 1.0), (74, 3.0, 0.75),
             (72, 4.0, 1.0), (69, 5.0, 1.0), (72, 6.0, 1.75),
             (74, 8.0, 0.75), (77, 8.75, 0.5), (76, 9.25, 0.75), (74, 10.0, 1.0), (72, 11.0, 0.75),
             (71, 12.0, 1.25), (74, 13.5, 0.5), (76, 14.0, 1.75)]
    mel_b = [(77, 0.0, 0.75), (81, 0.75, 0.5), (79, 1.25, 0.75), (76, 2.0, 1.0), (74, 3.0, 0.75),
             (79, 4.0, 1.0), (76, 5.0, 0.75), (74, 5.75, 0.75), (76, 6.5, 1.25),
             (74, 8.0, 0.75), (71, 8.75, 0.5), (74, 9.25, 0.75), (76, 10.0, 1.0), (79, 11.0, 0.75),
             (81, 12.0, 1.5), (79, 13.5, 0.5), (76, 14.0, 1.75)]
    for b0 in range(0, bars, 4):
        phrase = mel_a if (b0 % 16) < 8 else mel_b
        for nt, off, dur in phrase:
            vel = 104 if b0 >= 8 else 88
            piano.note(nt, vel, b0 * 4.0 + off, dur)
            if b0 >= 16:
                piano.note(nt - 12, vel - 16, b0 * 4.0 + off, dur)

    return TrackPlan(
        biome="autumn", slug="autumn", title="Drive Autumn Strings Breakbeat",
        genre="Cinematic Strings-Breakbeat / Golden Horizon Drive", key_label="A minor",
        bpm=bpm, bars=bars,
        drum_stems=[drums], bass_stems=[bass], harmony_stems=[ac_gtr],
        lead_stems=[piano], accent_stems=[strings],
        kick_beats=kicks, sc_depth=0.30, bass_lp=620.0,
        lead_delay_beats=0.75, lead_delay_mix=0.22, harm_rev=0.22, lead_rev=0.24, accent_rev=0.36,
        w_drums=0.19, w_bass=0.16, w_harm=0.10, w_lead=0.14, w_accent=0.10,
    )


# ==============================================================================
# 3. WINTER — Nordic Trance-Orchestra / Snowstorm Express (136 BPM, 32 bars, Bm)
# ==============================================================================

def plan_winter() -> TrackPlan:
    bpm, bars = 136.0, 32
    # Bm9 -> Gmaj7 -> Dmaj9 -> A6 | Em9 -> Bm7 -> Gmaj7 -> F#7sus4
    sec_a = [
        (47, [57, 59, 62, 66, 69]),  # Bm9
        (43, [55, 59, 62, 66, 69]),  # Gmaj7
        (38, [54, 57, 61, 62, 66]),  # Dmaj9
        (45, [57, 61, 64, 66, 69]),  # A6
    ]
    sec_b = [
        (40, [55, 59, 62, 64, 66]),  # Em9
        (47, [57, 59, 62, 66, 69]),  # Bm7
        (43, [55, 59, 62, 66, 69]),  # Gmaj7
        (42, [54, 59, 61, 64, 69]),  # F#7sus4
    ]

    def prog(b: int):
        cyc = b % 16
        return sec_a[(b // 2) % 4] if cyc < 8 else sec_b[((b - 8) // 2) % 4]

    drums = StemMidi("ElecDrums", 9, 24, pan=64, volume=118)
    bass = StemMidi("SynthBass1", 0, 38, pan=64, volume=118)
    harp = StemMidi("OrchHarp", 1, 46, pan=48, volume=102)
    glock = StemMidi("Glockenspiel", 2, 9, pan=82, volume=88)
    vibe = StemMidi("Vibraphone", 3, 11, pan=56, volume=92)
    strings = StemMidi("EpicStrings", 4, 48, pan=64, volume=112)
    choir = StemMidi("ChoirAahs", 5, 52, pan=64, volume=98)
    kicks: list[float] = []

    for bar in range(bars):
        b0 = bar * 4.0
        fill = bar in (7, 15, 23, 31)
        if bar in (0, 8, 16, 24):
            drums.note(49, 108, b0, 1.8)
        for beat in range(4):
            if not (fill and beat == 3):
                drums.note(36, 118, b0 + beat, 0.22)
                kicks.append(b0 + beat)
            if beat in (1, 3) and not (fill and beat == 3):
                drums.note(38, 102, b0 + beat, 0.20)
                drums.note(39, 86, b0 + beat, 0.18)
            drums.note(46, 88 if bar >= 4 else 68, b0 + beat + 0.5, 0.22)
        for s in range(16):
            drums.note(42, 74 if s % 4 == 2 else 52, b0 + s * 0.25, 0.10)
        if fill:
            for j in range(4):
                drums.note(38, 86 + j * 10, b0 + 3.0 + j * 0.25, 0.16)

        root, chord = prog(bar)
        b_root = root - 12 if root > 45 else root
        # Rolling energetic trance-orchestra 16th bass pulse!
        for s in range(16):
            if s % 4 == 0:
                continue  # crisp pocket for kick
            nt = b_root + (12 if s in (6, 14) and bar >= 8 else 0)
            bass.note(nt, 108 if s % 2 == 0 else 86, b0 + s * 0.25, 0.22)

        # Sparkling icy arpeggios: Harp + Glockenspiel + Vibraphone
        pat = [0, 1, 2, 3, 4, 3, 2, 4]
        for s in range(8):
            nt = chord[pat[(s + bar) % len(pat)] % len(chord)]
            harp.note(nt + 12, 86, b0 + s * 0.5, 0.60)
            vibe.note(nt + 12, 72, b0 + s * 0.5 + 0.25, 0.45)
            if bar >= 8:
                glock.note(nt + 24, 72 if s % 2 == 0 else 58, b0 + s * 0.5, 0.40)

        # Wide Nordic Choir pad every 2 bars
        if bar % 2 == 0:
            for nt in chord[:4]:
                choir.note(nt, 84 if bar < 8 else (98 if bar < 16 else 110), b0, 7.8)

    # Epic soaring Orchestral Strings winter anthem melody!
    str_a = [(78, 0.0, 1.5), (76, 1.5, 0.5), (74, 2.0, 2.0),
             (71, 4.0, 1.5), (74, 5.5, 0.5), (76, 6.0, 2.0),
             (78, 8.0, 1.5), (81, 9.5, 0.5), (79, 10.0, 2.0),
             (78, 12.0, 1.5), (76, 13.5, 0.5), (73, 14.0, 2.0)]
    str_b = [(81, 0.0, 1.5), (79, 1.5, 0.5), (78, 2.0, 2.0),
             (74, 4.0, 1.5), (78, 5.5, 0.5), (76, 6.0, 2.0),
             (79, 8.0, 1.5), (78, 9.5, 0.5), (74, 10.0, 2.0),
             (76, 12.0, 1.0), (78, 13.0, 1.0), (81, 14.0, 2.0)]
    for b0 in range(0, bars, 4):
        phrase = str_a if (b0 % 16) < 8 else str_b
        for nt, off, dur in phrase:
            vel = 104 if b0 >= 8 else 86
            strings.note(nt, vel, b0 * 4.0 + off, dur)
            strings.note(nt - 12, vel - 12, b0 * 4.0 + off, dur)

    return TrackPlan(
        biome="winter", slug="winter", title="Drive Winter Nordic Trance",
        genre="Nordic Trance-Orchestra / Snowstorm Express", key_label="B minor",
        bpm=bpm, bars=bars,
        drum_stems=[drums], bass_stems=[bass], harmony_stems=[harp, vibe, glock],
        lead_stems=[strings], accent_stems=[choir],
        kick_beats=kicks, sc_depth=0.42, bass_lp=540.0,
        lead_delay_beats=0.75, lead_delay_mix=0.22, harm_rev=0.28, lead_rev=0.30, accent_rev=0.38,
        w_drums=0.19, w_bass=0.16, w_harm=0.11, w_lead=0.13, w_accent=0.09,
    )


# ==============================================================================
# 4. NEON RAIN — Tokyo Midnight Acid-Jazz / Future Bass-House (124 BPM, 32 bars, Fm)
# ==============================================================================

def plan_night() -> TrackPlan:
    bpm, bars = 124.0, 32
    # Fm9 -> Dbmaj7 -> Bbm9 -> C7#9 | Dbmaj7 -> Eb6 -> Cm7 -> Fm9
    sec_a = [
        (41, [56, 60, 63, 67]),  # Fm9
        (37, [53, 56, 60, 65]),  # Dbmaj7
        (46, [53, 56, 60, 65]),  # Bbm9
        (48, [52, 58, 63, 67]),  # C7#9
    ]
    sec_b = [
        (37, [53, 56, 60, 65]),  # Dbmaj7
        (39, [55, 58, 60, 63]),  # Eb6
        (48, [55, 58, 63, 67]),  # Cm7
        (41, [56, 60, 63, 67]),  # Fm9
    ]

    def prog(b: int):
        cyc = b % 16
        return sec_a[(b // 2) % 4] if cyc < 8 else sec_b[((b - 8) // 2) % 4]

    drums = StemMidi("NightElecKit", 9, 24, pan=64, volume=118)
    bass = StemMidi("SynthBass2", 0, 39, pan=64, volume=118)
    ep2 = StemMidi("ElectricPiano2", 1, 5, pan=52, volume=102)
    trumpet = StemMidi("MutedTrumpet", 2, 59, pan=72, volume=108)
    tenor = StemMidi("TenorSax", 3, 66, pan=56, volume=106)
    pad = StemMidi("CrystalPad", 4, 98, pan=64, volume=92)
    kicks: list[float] = []

    for bar in range(bars):
        b0 = bar * 4.0
        fill = bar in (7, 15, 23, 31)
        if bar in (0, 8, 16, 24):
            drums.note(49, 100, b0, 1.5)
        for beat in range(4):
            if not (fill and beat == 3):
                drums.note(36, 118, b0 + beat, 0.24)
                kicks.append(b0 + beat)
            if beat in (1, 3):
                drums.note(38, 104, b0 + beat, 0.20)
                drums.note(39, 78, b0 + beat, 0.16)
            drums.note(46, 84 if bar >= 4 else 62, b0 + beat + 0.5, 0.20)
        for s in range(16):
            drums.note(42, 78 if s % 4 == 2 else (56 if s % 2 == 0 else 44), b0 + s * 0.25, 0.10)
        if fill:
            for j, off in enumerate((3.0, 3.25, 3.5, 3.75)):
                drums.note(37 if j < 2 else 38, 90 + j * 8, b0 + off, 0.16)

        root, chord = prog(bar)
        b_root = root - 12 if root > 45 else root
        # Elastic Future Bass-House syncopated groove!
        bpat = [(0.5, 0.28, 0, 112), (0.75, 0.22, 12, 92), (1.25, 0.28, 0, 100), (1.5, 0.28, 7, 94),
                (2.5, 0.28, 0, 110), (2.75, 0.22, 12, 94), (3.25, 0.22, 10, 96), (3.5, 0.32, 0, 106)]
        for off, dur, semi, vel in bpat:
            bass.note(b_root + semi, vel, b0 + off, dur)

        # Silky Electric Piano 2 midnight jazz-9th comping
        for off, dur in [(0.0, 0.9), (1.5, 0.65), (2.5, 0.75), (3.5, 0.45)]:
            for nt in chord:
                ep2.note(nt, 82 if off in (0.0, 2.5) else 68, b0 + off, dur)

        if bar % 2 == 0:
            for nt in chord:
                pad.note(nt + 12, 76 if bar < 8 else 90, b0, 7.8)

    # Smoky Muted Trumpet & Tenor Sax trading Tokyo noir phrases!
    hook_a = [(72, 0.0, 0.75), (75, 0.75, 0.5), (77, 1.25, 0.75), (75, 2.0, 1.25), (72, 3.25, 0.5),
              (70, 4.0, 0.75), (72, 4.75, 0.5), (75, 5.25, 0.75), (77, 6.0, 1.75),
              (79, 8.0, 0.75), (77, 8.75, 0.5), (75, 9.25, 0.75), (72, 10.0, 1.25), (70, 11.25, 0.5),
              (68, 12.0, 0.75), (70, 12.75, 0.5), (72, 13.25, 0.75), (75, 14.0, 1.75)]
    hook_b = [(77, 0.0, 0.75), (80, 0.75, 0.5), (79, 1.25, 0.75), (75, 2.0, 1.0), (72, 3.0, 0.75),
              (75, 4.0, 1.0), (77, 5.0, 0.5), (79, 5.5, 0.5), (82, 6.0, 1.5),
              (80, 8.0, 0.75), (77, 8.75, 0.5), (75, 9.25, 0.75), (77, 10.0, 1.0), (79, 11.0, 0.75),
              (76, 12.0, 1.0), (79, 13.0, 0.75), (77, 14.0, 1.75)]
    for b0 in range(0, bars, 4):
        phrase = hook_a if (b0 % 16) < 8 else hook_b
        lead = tenor if (b0 % 8) == 4 else trumpet
        for nt, off, dur in phrase:
            lead.note(nt, 102 if b0 >= 8 else 90, b0 * 4.0 + off, dur)
            if b0 >= 24:
                (trumpet if lead is tenor else tenor).note(nt - 12 if lead is trumpet else nt, 72, b0 * 4.0 + off, dur)

    return TrackPlan(
        biome="neon_rain", slug="night", title="Drive Night Tokyo Acid-Jazz",
        genre="Tokyo Midnight Acid-Jazz / Future Bass-House", key_label="F minor",
        bpm=bpm, bars=bars,
        drum_stems=[drums], bass_stems=[bass], harmony_stems=[ep2],
        lead_stems=[trumpet, tenor], accent_stems=[pad],
        kick_beats=kicks, sc_depth=0.40, bass_lp=600.0,
        lead_delay_beats=0.75, lead_delay_mix=0.28, harm_rev=0.24, lead_rev=0.28, accent_rev=0.38,
        w_drums=0.19, w_bass=0.16, w_harm=0.11, w_lead=0.13, w_accent=0.08,
    )


# ==============================================================================
# 5. VICE CITY — Miami Turbo Eurobeat / Electro-Funk Overdrive (148 BPM, 32 bars, C#m)
# ==============================================================================

def plan_vice() -> TrackPlan:
    bpm, bars = 148.0, 32
    # C#m -> A -> B -> G#m | F#m -> C#m -> A -> B
    sec_a = [
        (37, [49, 52, 56, 61]),  # C#m
        (33, [49, 52, 57, 61]),  # A
        (35, [51, 54, 59, 63]),  # B
        (44, [51, 56, 59, 63]),  # G#m
    ]
    sec_b = [
        (42, [49, 54, 57, 61]),  # F#m
        (37, [49, 52, 56, 61]),  # C#m
        (33, [49, 52, 57, 61]),  # A
        (35, [51, 54, 59, 63]),  # B
    ]

    def prog(b: int):
        cyc = b % 16
        return sec_a[(b // 2) % 4] if cyc < 8 else sec_b[((b - 8) // 2) % 4]

    drums = StemMidi("EuroPowerDrums", 9, 16, pan=64, volume=120)
    bass1 = StemMidi("SlapBass2", 0, 37, pan=64, volume=114)
    bass2 = StemMidi("SynthBass1", 1, 38, pan=64, volume=110)
    gtr = StemMidi("OverdriveGtr", 2, 29, pan=42, volume=98)
    sbrass1 = StemMidi("SynthBrass1", 3, 62, pan=74, volume=106)
    sbrass2 = StemMidi("SynthBrass2", 4, 63, pan=50, volume=98)
    lead = StemMidi("SawLead", 5, 81, pan=64, volume=112)
    kicks: list[float] = []

    for bar in range(bars):
        b0 = bar * 4.0
        fill = bar in (7, 15, 23, 31)
        if bar in (0, 8, 16, 24):
            drums.note(49, 114, b0, 1.5)
            drums.note(57, 98, b0, 1.5)
        for beat in range(4):
            if not (fill and beat == 3):
                drums.note(36, 122, b0 + beat, 0.22)
                kicks.append(b0 + beat)
            if beat in (1, 3) and not (fill and beat == 3):
                drums.note(38, 116, b0 + beat, 0.20)
                drums.note(39, 92, b0 + beat, 0.16)
            drums.note(46, 94, b0 + beat + 0.5, 0.18)
        for s in range(16):
            drums.note(42, 78 if s % 4 == 2 else 54, b0 + s * 0.25, 0.09)
        if fill:
            for j, (pt, off) in enumerate([(48, 3.0), (48, 3.25), (47, 3.5), (45, 3.75)]):
                drums.note(pt, 108 + j * 4, b0 + off, 0.18)

        root, chord = prog(bar)
        b_root = root - 12 if root > 43 else root
        # Relentless high-speed Eurobeat octave bass!
        for s in range(16):
            nt = b_root + (12 if s % 2 == 1 else 0)
            vel = 114 if s % 4 == 0 else (102 if s % 2 == 0 else 92)
            bass1.note(nt, vel, b0 + s * 0.25, 0.20)
            bass2.note(nt, vel - 8, b0 + s * 0.25, 0.20)

        # Fiery Overdriven Guitar chugs & power-chord accents
        for s in range(8):
            dur = 0.36 if s in (0, 4) else 0.22
            vel = 96 if s in (0, 4) else 76
            gtr.note(root + 12 if root < 36 else root, vel, b0 + s * 0.5, dur)
            gtr.note((root + 12 if root < 36 else root) + 7, vel - 6, b0 + s * 0.5, dur)

        # Iconic Eurobeat Synth Brass anthem stabs (NO grating cowbells!)
        for off, dur in [(0.0, 0.36), (0.75, 0.30), (1.5, 0.36), (2.5, 0.30), (3.25, 0.30)]:
            for nt in chord:
                sbrass1.note(nt + 12, 92 if bar >= 8 else 78, b0 + off, dur)
                if bar >= 16:
                    sbrass2.note(nt + 12, 82, b0 + off, dur)

    # Heroic Miami Turbo Eurobeat Saw Lead melody!
    eu_a = [(73, 0.0, 0.5), (76, 0.5, 0.5), (80, 1.0, 0.75), (78, 1.75, 0.25), (76, 2.0, 0.75), (73, 2.75, 0.75), (71, 3.5, 0.5),
            (69, 4.0, 0.75), (73, 4.75, 0.5), (76, 5.25, 0.75), (75, 6.0, 1.75),
            (75, 8.0, 0.5), (78, 8.5, 0.5), (80, 9.0, 0.75), (83, 9.75, 0.25), (80, 10.0, 0.75), (78, 10.75, 0.75), (76, 11.5, 0.5),
            (75, 12.0, 1.0), (76, 13.0, 0.5), (78, 13.5, 0.5), (80, 14.0, 1.75)]
    eu_b = [(81, 0.0, 0.5), (80, 0.5, 0.5), (78, 1.0, 0.75), (76, 1.75, 0.25), (73, 2.0, 1.0), (76, 3.0, 0.75),
            (80, 4.0, 0.75), (78, 4.75, 0.5), (76, 5.25, 0.75), (73, 6.0, 1.75),
            (73, 8.0, 0.5), (76, 8.5, 0.5), (81, 9.0, 0.75), (80, 9.75, 0.25), (78, 10.0, 0.75), (76, 10.75, 0.75), (75, 11.5, 0.5),
            (78, 12.0, 1.0), (80, 13.0, 0.5), (81, 13.5, 0.5), (83, 14.0, 1.75)]
    for b0 in range(0, bars, 4):
        phrase = eu_a if (b0 % 16) < 8 else eu_b
        for nt, off, dur in phrase:
            lead.note(nt, 112 if b0 >= 16 else 98, b0 * 4.0 + off, dur)
            if b0 >= 16:
                lead.note(nt - 12, 86, b0 * 4.0 + off, dur)

    return TrackPlan(
        biome="vice_city", slug="vice", title="Drive Vice City Eurobeat Turbo",
        genre="Miami Turbo Eurobeat / Electro-Funk Overdrive", key_label="C# minor",
        bpm=bpm, bars=bars,
        drum_stems=[drums], bass_stems=[bass1, bass2], harmony_stems=[gtr],
        lead_stems=[lead], accent_stems=[sbrass1, sbrass2],
        kick_beats=kicks, sc_depth=0.38, bass_lp=780.0,
        lead_delay_beats=0.5, lead_delay_mix=0.22, harm_rev=0.16, lead_rev=0.22, accent_rev=0.24,
        w_drums=0.20, w_bass=0.16, w_harm=0.09, w_lead=0.13, w_accent=0.10,
    )


PLANS = [plan_summer, plan_autumn, plan_winter, plan_night, plan_vice]


def write_wav_stereo(path: Path, data: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = (np.clip(data, -0.999, 0.999) * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def master_via_ardour_2x(rendered: list[tuple[str, np.ndarray]]) -> dict[str, np.ndarray]:
    """Gentle breathable studio bus mastering in Ardour 9 (ACE EQ + mild glue comp)."""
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

-- Gentle breathable EQ polish
ARDOUR.LuaAPI.set_processor_param(p_eq, 0, 80.0)
ARDOUR.LuaAPI.set_processor_param(p_eq, 1, 1.0)
ARDOUR.LuaAPI.set_processor_param(p_eq, 8, 3200.0)
ARDOUR.LuaAPI.set_processor_param(p_eq, 9, -2.0)
ARDOUR.LuaAPI.set_processor_param(p_eq, 10, 1.3)
ARDOUR.LuaAPI.set_processor_param(p_eq, 14, 11000.0)
ARDOUR.LuaAPI.set_processor_param(p_eq, 15, 0.8)

-- Gentle glue ONLY (preserves live drum punch & instrument dynamics!)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 0, 22.0)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 1, 95.0)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 2, 4.0)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 3, 1.8)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 4, -14.0)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 5, 1.5)

local tl = Session:new_audio_track(2, 2, ARDOUR.RouteGroup(), 1, "DriveBGM", ARDOUR.PresentationInfo.max_order, ARDOUR.TrackMode.Normal, true)
assert(not tl:empty(), "Track creation failed")
Session:save_state("")
close_session()
"""
    lua_path = ARDOUR_ROOT / "_build_bgm_master.lua"
    lua_path.write_text(lua_script, encoding="utf-8")
    print("\n[Ardour 9] Creating breathable DriveBGM_Master session (ACE EQ + gentle glue Comp)...")
    subprocess.run(["ardour9-lua", str(lua_path)], check=True, capture_output=True, text=True)
    lua_path.unlink(missing_ok=True)

    audio_dir = stage_sess / "interchange" / MASTER_SESSION_NAME / "audiofiles"
    audio_dir.mkdir(parents=True, exist_ok=True)

    slots: list[tuple[str, str, int, int, int]] = []
    cursor = 0
    for slug, mix in rendered:
        pk = float(np.max(np.abs(mix)))
        pre = mix * ((0.72 / pk) if pk > 1e-6 else 1.0)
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
    print(f"[Ardour 9] Exporting {cursor / SR:.1f}s via ardour9-export...")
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

    out_map: dict[str, np.ndarray] = {}
    for slug, _wav_name, sn, _dn, start_sample in slots:
        seg = raw[start_sample + sn:start_sample + 2 * sn].copy()
        if seg.shape[0] < sn:
            raise RuntimeError(f"Truncated export for {slug}: {seg.shape[0]} < {sn}")
        out_map[slug] = seg
    return out_map


def main() -> None:
    if not SF_PATH.is_file() or SF_PATH.stat().st_size < 30_000_000:
        raise RuntimeError(f"Missing MuseScore_General.sf3 at {SF_PATH}")

    plans = [fn() for fn in PLANS]
    rendered_for_ardour: list[tuple[str, np.ndarray]] = []
    saved_meta: list[tuple[TrackPlan, dict[str, np.ndarray]]] = []

    with tempfile.TemporaryDirectory(prefix="drive_fs_") as td:
        tmp_dir = Path(td)
        for p in plans:
            beat_s = 60.0 / p.bpm
            loop_s = beat_s * 4.0 * p.bars
            single_n = int(round(loop_s * SR))
            print(f"\n[{p.biome}] Rendering '{p.slug}' — {p.genre} ({p.bpm:.0f} BPM, {p.bars} bars, {p.key_label})...")

            d = render_stem_2x(p.drum_stems, f"{p.slug}_drums", p.bpm, p.bars, single_n, tmp_dir, 0.90)
            b = render_stem_2x(p.bass_stems, f"{p.slug}_bass", p.bpm, p.bars, single_n, tmp_dir, 0.90)
            h = render_stem_2x(p.harmony_stems, f"{p.slug}_harm", p.bpm, p.bars, single_n, tmp_dir, 0.85)
            l = render_stem_2x(p.lead_stems, f"{p.slug}_lead", p.bpm, p.bars, single_n, tmp_dir, 0.85)
            a = render_stem_2x(p.accent_stems, f"{p.slug}_accent", p.bpm, p.bars, single_n, tmp_dir, 0.85)

            for sname, sarr in (("drums", d), ("bass", b), ("harmony", h), ("lead", l), ("accent", a)):
                pk = float(np.max(np.abs(sarr)))
                if pk < 0.015:
                    raise RuntimeError(f"[{p.slug}] stem '{sname}' rendered nearly silent (peak={pk:.5f})!")

            # Clean studio stem EQ carving & balance (zero squashing!)
            sc = make_light_sidechain(single_n, p.kick_beats, beat_s, p.sc_depth)
            d = fft_bell(d, 300.0, -2.0, 0.7)
            d = rms_norm(d, p.w_drums)
            b = fft_lp(b, p.bass_lp, 3) * sc[:, None]
            b = rms_norm(b, p.w_bass)
            h = studio_reverb(fft_hp(h, 170.0, 4), p.harm_rev)
            h = rms_norm(h, p.w_harm) * (0.72 + 0.28 * sc)[:, None]
            l = studio_reverb(ping_pong_delay(fft_hp(l, 220.0, 4), beat_s * p.lead_delay_beats, 0.36, p.lead_delay_mix), p.lead_rev)
            l = rms_norm(l, p.w_lead)
            a = studio_reverb(fft_hp(a, 200.0, 4), p.accent_rev, 1.15)
            a = rms_norm(a, p.w_accent) * (0.68 + 0.32 * sc)[:, None]

            mix = d + b + h + l + a
            rendered_for_ardour.append((p.slug, mix))
            saved_meta.append((p, {"01_drums.wav": d, "02_bass.wav": b, "03_harmony.wav": h, "04_lead.wav": l, "05_accent.wav": a}))
            print(f"  All 5 FluidSynth stems verified & mixed cleanly.")

    mastered_map = master_via_ardour_2x(rendered_for_ardour)

    # Breathable dynamic master normalization (NO brickwall tanh squashing!)
    print("\nFinalizing breathable dynamic masters & encoding OGG (< 3 MB):")
    target_rms = 10.0 ** (-12.0 / 20.0)
    peak_ceil = 10.0 ** (-1.0 / 20.0)
    for p, stem_dict in saved_meta:
        seg = mastered_map[p.slug]
        cur_rms = float(np.sqrt(np.mean(seg ** 2))) + 1e-9
        gain = target_rms / cur_rms
        out = seg * gain
        # Transparent soft-knee peak limiter above 0.72 only on rare drum transients
        mag = np.maximum(np.abs(out[:, 0]), np.abs(out[:, 1]))
        over = mag > 0.72
        if np.any(over):
            excess = mag[over] - 0.72
            comp_mag = 0.72 + (peak_ceil - 0.72) * np.tanh(excess / (peak_ceil - 0.72))
            ratio = comp_mag / mag[over]
            out[over, 0] *= ratio
            out[over, 1] *= ratio

        # Gentle 4 ms circular micro-crossfade across sample boundary -> zero click
        xfade = 176
        ramp = 0.5 * (1.0 - np.cos(np.linspace(0.0, math.pi, xfade)))
        avg = (out[0] + out[-1]) * 0.5
        out[:xfade] = out[:xfade] * ramp[:, None] + avg * (1.0 - ramp[:, None])
        out[-xfade:] = out[-xfade:] * ramp[::-1, None] + avg * (1.0 - ramp[::-1, None])

        sl = abs(float(out[0, 0] - out[-1, 0]))
        sr_d = abs(float(out[0, 1] - out[-1, 1]))
        rms_db = 20.0 * math.log10(float(np.sqrt(np.mean(out ** 2))) + 1e-9)
        pk_db = 20.0 * math.log10(float(np.max(np.abs(out))) + 1e-9)
        crest_db = pk_db - rms_db
        if sl >= 0.002 or sr_d >= 0.002:
            raise RuntimeError(f"{p.slug} seam delta too high: {sl:.5f}/{sr_d:.5f}")
        if crest_db < 8.0:
            raise RuntimeError(f"{p.slug} crest factor too squashed: {crest_db:.2f} dB")

        ardour_dir = ARDOUR_ROOT / p.slug
        ardour_dir.mkdir(parents=True, exist_ok=True)
        master_wav = ardour_dir / f"drive_bgm_{p.slug}_master.wav"
        write_wav_stereo(master_wav, out)
        for sname, sarr in stem_dict.items():
            write_wav_stereo(ardour_dir / sname, np.clip(sarr * gain, -0.99, 0.99))
        all_mid = p.drum_stems + p.bass_stems + p.harmony_stems + p.lead_stems + p.accent_stems
        write_midi(ardour_dir / f"drive_bgm_{p.slug}.mid", p.title, p.bpm, p.bars, all_mid, repeat=1)
        (ardour_dir / "README_ARDOUR.txt").write_text(
            f"Drive BGM (FluidSynth MuseScore General + Ardour 9) — {p.biome} ({p.slug})\n"
            f"{'=' * 68}\n"
            f"Genre: {p.genre}\n"
            f"Tempo: {p.bpm:.0f} BPM | 4/4 | {p.bars} bars | Key: {p.key_label}\n"
            f"Loudness: {rms_db:.2f} dBFS RMS | {pk_db:.2f} dBFS Peak | Crest: {crest_db:.2f} dB\n",
            encoding="utf-8",
        )

        out_ogg = SFX_DIR / f"drive_bgm_{p.slug}.ogg"
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(master_wav), "-c:a", "libvorbis", "-q:a", "4", str(out_ogg)], check=True)
        sz = out_ogg.stat().st_size
        print(f"  {p.slug:7s} | {p.bpm:3.0f} BPM | RMS={rms_db:6.2f} dB | Peak={pk_db:5.2f} dB | Crest={crest_db:4.1f} dB | Seam={sl:.5f}/{sr_d:.5f} | OGG={sz/1048576:.2f} MB")
        if sz >= MAX_OGG_BYTES:
            raise RuntimeError(f"{out_ogg.name} exceeded 3 MB: {sz/1048576:.2f} MB")

    print("\nAll 5 brand-new FluidSynth + Ardour 9 BGM tracks generated successfully!")


if __name__ == "__main__":
    main()
