#!/usr/bin/env python3
"""Generate 5 distinct, seamlessly looping 125 BPM arcade BGM tracks for Drive.

All tracks share the exact same tempo & loop grid so A/B dual-deck crossfading
in Godot stays beat-locked across every biome transition:
  - Tempo: 125 BPM, 4/4
  - Length: exactly 32 bars = 61.4400 s = 2,709,504 samples @ 44.1 kHz stereo
  - Seamless loop: circular wrap-around delay/reverb/FFT filters + 4 ms seam crossfade
  - Tracks:
      * summer    -> drive_bgm_summer.ogg  (A minor  — sunny electro-house cruise)
      * autumn    -> drive_bgm_autumn.ogg  (D minor  — warm golden nu-disco / funk-drive)
      * winter    -> drive_bgm_winter.ogg  (F# minor — crisp arctic melodic electro)
      * neon_rain -> drive_bgm_night.ogg   (C minor  — deep night synth-house)
      * vice_city -> drive_bgm_vice.ogg    (D minor  — blazing 80s Miami Outrun / Retrowave)
  - Outputs:
      * game_godot/drive_sfx/drive_bgm_<slug>.ogg (Vorbis -q:a 4, strictly < 3 MB each)
      * output/drive_bgm_ardour/<slug>/ (git-ignored master WAV + 5 stems for Ardour)
"""
from __future__ import annotations

import math
import subprocess
import wave
from dataclasses import dataclass
from pathlib import Path

import numpy as np

SR = 44100
BPM = 125.0
BEATS_PER_BAR = 4
BARS = 32
BEAT_S = 60.0 / BPM                      # 0.48 s exactly
BAR_S = BEAT_S * BEATS_PER_BAR           # 1.92 s exactly
LOOP_S = BAR_S * BARS                    # 61.44 s exactly
N = int(round(LOOP_S * SR))              # 2,709,504 samples exactly
STEP_S = BEAT_S / 4.0                    # 16th note = 0.12 s

ROOT = Path(__file__).resolve().parents[2]
SFX_DIR = ROOT / "game_godot" / "drive_sfx"
ARDOUR_ROOT = ROOT / "output" / "drive_bgm_ardour"
MAX_OGG_BYTES = 3 * 1024 * 1024


@dataclass(frozen=True)
class TrackSpec:
    biome: str
    slug: str
    key_label: str
    style_label: str
    seed: int
    sec_a: list[tuple[int, list[int]]]
    sec_b: list[tuple[int, list[int]]]


TRACKS: list[TrackSpec] = [
    TrackSpec(
        biome="summer",
        slug="summer",
        key_label="A minor",
        style_label="Sunny electro-house / street cruise",
        seed=20261223,
        sec_a=[
            (45, [57, 60, 64, 67, 71]),  # Am9
            (41, [53, 57, 60, 64, 69]),  # Fmaj7
            (48, [55, 60, 64, 67, 71]),  # Cmaj7
            (43, [55, 59, 62, 67, 69]),  # G6
        ],
        sec_b=[
            (50, [57, 62, 65, 69, 72]),  # Dm9
            (45, [57, 60, 64, 67, 72]),  # Am7
            (41, [53, 57, 60, 64, 69]),  # Fmaj7
            (40, [52, 57, 59, 62, 69]),  # E7sus4
        ],
    ),
    TrackSpec(
        biome="autumn",
        slug="autumn",
        key_label="D minor",
        style_label="Warm golden nu-disco / funk-drive",
        seed=20261224,
        sec_a=[
            (38, [53, 57, 60, 64, 67]),  # Dm9
            (46, [53, 58, 62, 65, 69]),  # Bbmaj7
            (43, [53, 55, 58, 62, 69]),  # Gm9
            (45, [55, 57, 62, 64, 69]),  # A7sus4
        ],
        sec_b=[
            (46, [53, 58, 62, 65, 69]),  # Bbmaj7
            (45, [55, 57, 60, 64, 67]),  # Am7
            (43, [53, 55, 58, 62, 69]),  # Gm9
            (48, [55, 58, 62, 64, 67]),  # C9
        ],
    ),
    TrackSpec(
        biome="winter",
        slug="winter",
        key_label="F# minor",
        style_label="Crisp arctic melodic electro",
        seed=20261225,
        sec_a=[
            (42, [57, 61, 64, 66, 68]),  # F#m9
            (38, [54, 57, 61, 62, 66]),  # Dmaj7
            (45, [57, 59, 61, 64, 69]),  # Aadd9
            (40, [56, 59, 61, 64, 68]),  # E6
        ],
        sec_b=[
            (47, [57, 59, 62, 66, 69]),  # Bm9
            (42, [54, 57, 61, 64, 69]),  # F#m7
            (38, [54, 57, 61, 62, 66]),  # Dmaj7
            (49, [56, 59, 61, 66, 68]),  # C#7sus4
        ],
    ),
    TrackSpec(
        biome="neon_rain",
        slug="night",
        key_label="C minor",
        style_label="Deep night synth-house / urban cyberpunk cruise",
        seed=20261226,
        sec_a=[
            (36, [51, 55, 58, 62, 67]),  # Cm9
            (44, [51, 56, 60, 63, 67]),  # Abmaj7
            (41, [51, 53, 56, 60, 67]),  # Fm9
            (43, [53, 55, 59, 63, 67]),  # G7#5
        ],
        sec_b=[
            (39, [51, 55, 58, 62, 67]),  # Ebmaj7
            (46, [53, 58, 62, 65, 69]),  # Bb
            (36, [51, 55, 58, 62, 67]),  # Cm9
            (43, [53, 55, 60, 62, 67]),  # G7sus4
        ],
    ),
    TrackSpec(
        biome="vice_city",
        slug="vice",
        key_label="D minor",
        style_label="80s Miami Outrun / Retrowave bonus theme",
        seed=20261227,
        sec_a=[
            (38, [50, 57, 62, 65, 69]),  # Dm
            (46, [53, 58, 62, 65, 70]),  # Bb
            (41, [53, 57, 60, 65, 69]),  # F
            (48, [55, 60, 64, 67, 72]),  # C
        ],
        sec_b=[
            (43, [55, 58, 62, 67, 70]),  # Gm
            (38, [50, 57, 62, 65, 69]),  # Dm
            (46, [53, 58, 62, 65, 70]),  # Bb
            (45, [52, 57, 61, 64, 69]),  # A
        ],
    ),
]


def midi_hz(note: float) -> float:
    return 440.0 * (2.0 ** ((note - 69.0) / 12.0))


def get_prog(spec: TrackSpec, bar: int) -> tuple[int, list[int]]:
    cycle = bar % 16
    if cycle < 8:
        return spec.sec_a[(bar // 2) % 4]
    return spec.sec_b[((bar - 8) // 2) % 4]


# --- Circular FFT / wrap-around DSP primitives (guaranteed zero loop seam) ---

def one_pole_lp_stereo(x: np.ndarray, cutoff_hz: float) -> np.ndarray:
    cutoff_hz = max(40.0, min(cutoff_hz, SR * 0.46))
    freqs = np.fft.rfftfreq(x.shape[0], d=1.0 / SR)
    h = 1.0 / (1.0 + (freqs / cutoff_hz) ** 2)
    out = np.empty_like(x)
    for ch in range(2):
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch]) * h, n=x.shape[0])
    return out


def bp_filter_stereo(x: np.ndarray, lo_hz: float, hi_hz: float) -> np.ndarray:
    freqs = np.fft.rfftfreq(x.shape[0], d=1.0 / SR)
    h_lp = 1.0 / (1.0 + (freqs / max(60.0, hi_hz)) ** 4)
    h_hp = 1.0 - 1.0 / (1.0 + (freqs / max(25.0, lo_hz)) ** 4)
    h = h_lp * h_hp
    out = np.empty_like(x)
    for ch in range(2):
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch]) * h, n=x.shape[0])
    return out


def circular_ping_pong_delay(
    x: np.ndarray,
    delay_s: float,
    feedback: float,
    mix: float,
    lo_hz: float = 320.0,
    hi_hz: float = 4800.0,
) -> np.ndarray:
    d = int(round(delay_s * SR))
    wet = np.zeros_like(x)
    in_l = x[:, 0]
    in_r = x[:, 1]
    gain = 1.0
    for tap in range(1, 7):
        shift = (d * tap) % N
        gain *= feedback
        if tap % 2 == 1:
            wet[:, 0] += np.roll(in_r, shift) * gain
            wet[:, 1] += np.roll(in_l, shift) * gain
        else:
            wet[:, 0] += np.roll(in_l, shift) * gain
            wet[:, 1] += np.roll(in_r, shift) * gain
    wet = bp_filter_stereo(wet, lo_hz, hi_hz)
    return x + wet * mix


def circular_room_reverb(
    x: np.ndarray,
    mix: float = 0.22,
    lo_hz: float = 240.0,
    hi_hz: float = 5600.0,
) -> np.ndarray:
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
        s = int(round(dt * SR))
        wet[:, 0] += np.roll(x[:, 0], s) * gl + np.roll(x[:, 1], (s + 41) % N) * (gr * 0.5)
        wet[:, 1] += np.roll(x[:, 1], s) * gr + np.roll(x[:, 0], (s + 59) % N) * (gl * 0.5)
    wet = bp_filter_stereo(wet, lo_hz, hi_hz)
    return x + wet * mix


def add_stereo_wrapped(buf: np.ndarray, start_idx: int, clip: np.ndarray) -> None:
    length = clip.shape[0]
    start = start_idx % N
    end = start + length
    if end <= N:
        buf[start:end] += clip
    else:
        first = N - start
        buf[start:N] += clip[:first]
        buf[0:length - first] += clip[first:]


def band_limited_saw(phase: np.ndarray, harmonics: int = 12) -> np.ndarray:
    out = np.zeros_like(phase)
    for k in range(1, harmonics + 1):
        out += np.sin(2.0 * math.pi * k * phase) * (1.0 / k)
    return out * (2.0 / math.pi)


def band_limited_square(phase: np.ndarray, harmonics: int = 9) -> np.ndarray:
    out = np.zeros_like(phase)
    for k in range(1, harmonics + 1, 2):
        out += np.sin(2.0 * math.pi * k * phase) * (1.0 / k)
    return out * (4.0 / math.pi)


# --- Drum & percussion voice generators ---

def make_kick(f_end: float = 49.0, f_sweep: float = 116.0, decay: float = 8.2, click_gain: float = 0.22, drive: float = 1.25) -> np.ndarray:
    length = int(0.38 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    f_inst = f_end + f_sweep * np.exp(-t * 30.0) + 60.0 * np.exp(-t * 140.0)
    ph = np.cumsum(f_inst) / SR
    body = np.sin(2.0 * math.pi * ph) * np.exp(-t * decay)
    click = np.sin(2.0 * math.pi * 2400.0 * t) * np.exp(-t * 180.0) * click_gain
    env = np.minimum(1.0, t / 0.0025)
    mono = np.tanh((body * 1.15 + click) * env * drive) * 0.88
    return np.column_stack([mono, mono])


def make_clap(rng: np.random.Generator, lo_hz: float = 650.0, hi_hz: float = 7200.0, body_hz: float = 195.0, tail_decay: float = 18.0) -> np.ndarray:
    length = int(0.24 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    out = np.zeros((length, 2), dtype=np.float64)
    burst_times = [0.0, 0.011, 0.023, 0.036]
    for ch in range(2):
        noise = rng.uniform(-1.0, 1.0, length)
        env = np.zeros(length)
        for bt in burst_times:
            dt = np.maximum(0.0, t - bt)
            env += np.where(t >= bt, np.exp(-dt * 115.0) * 0.65, 0.0)
        tail_dt = np.maximum(0.0, t - 0.028)
        env += np.where(t >= 0.028, np.exp(-tail_dt * tail_decay) * 0.82, 0.0)
        tone = np.sin(2.0 * math.pi * body_hz * t) * np.exp(-t * 36.0) * 0.25
        out[:, ch] = noise * env + tone
    return bp_filter_stereo(out, lo_hz, hi_hz) * 0.48


def make_rimshot() -> np.ndarray:
    length = int(0.08 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    body = np.sin(2.0 * math.pi * 430.0 * t) * np.exp(-t * 82.0) * 0.65
    wood = np.sin(2.0 * math.pi * 1680.0 * t) * np.exp(-t * 145.0) * 0.45
    mono = np.tanh((body + wood) * 1.4) * 0.34
    return np.column_stack([mono, mono])


def make_gated_snare(rng: np.random.Generator) -> np.ndarray:
    """Iconic 80s Vice City gated-reverb snare."""
    length = int(0.28 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    f_body = 195.0 + 130.0 * np.exp(-t * 48.0)
    ph = np.cumsum(f_body) / SR
    body = np.sin(2.0 * math.pi * ph) * np.exp(-t * 18.0) * 0.72
    gate = np.where(t < 0.175, 1.0, np.exp(-(t - 0.175) * 85.0))
    n_env = np.minimum(1.0, t / 0.002) * (0.55 + 0.45 * np.exp(-t * 6.5)) * gate
    out = np.zeros((length, 2), dtype=np.float64)
    for ch in range(2):
        out[:, ch] = body + rng.uniform(-1.0, 1.0, length) * n_env * 0.62
    out = bp_filter_stereo(out, 210.0, 9200.0)
    return np.tanh(out * 1.35) * 0.54


def make_tom(f_start: float, f_end: float) -> np.ndarray:
    length = int(0.26 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    f = f_end + (f_start - f_end) * np.exp(-t * 22.0)
    ph = np.cumsum(f) / SR
    sig = np.sin(2.0 * math.pi * ph) * np.exp(-t * 10.5) * np.minimum(1.0, t / 0.002)
    mono = np.tanh(sig * 1.3) * 0.55
    return np.column_stack([mono, mono])


def make_hat(rng: np.random.Generator, dur: float, decay: float, bright: float = 1.0, lo_hz: float = 4200.0, hi_hz: float = 14500.0) -> np.ndarray:
    length = int(dur * SR)
    t = np.arange(length, dtype=np.float64) / SR
    env = np.minimum(1.0, t / 0.0018) * np.exp(-t * decay)
    out = np.zeros((length, 2), dtype=np.float64)
    for ch in range(2):
        n = rng.uniform(-1.0, 1.0, length)
        metal = (
            np.sin(2.0 * math.pi * 3420.0 * t)
            + np.sin(2.0 * math.pi * 5180.0 * t)
            + np.sin(2.0 * math.pi * 7620.0 * t)
        ) * 0.08 * bright
        out[:, ch] = (n * 0.92 + metal) * env
    return bp_filter_stereo(out, lo_hz, hi_hz)


def make_shaker(rng: np.random.Generator, lo_hz: float = 5200.0, hi_hz: float = 12500.0, gain: float = 0.16) -> np.ndarray:
    length = int(0.075 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    env = np.sin(np.pi * t / (length / SR)) ** 1.6
    out = np.column_stack([
        rng.uniform(-1.0, 1.0, length) * env,
        rng.uniform(-1.0, 1.0, length) * env,
    ])
    return bp_filter_stereo(out, lo_hz, hi_hz) * gain


def make_sc_curve(depth: float = 0.62, rate: float = 9.8) -> np.ndarray:
    beat_len = int(round(BEAT_S * SR))
    bt = np.arange(beat_len, dtype=np.float64) / SR
    sc = 1.0 - depth * np.exp(-bt * rate)
    head = int(0.004 * SR)
    sc[:head] = np.linspace(1.0, sc[head], head)
    return sc


def make_fx_risers(rng: np.random.Generator, shimmer_base: float = 260.0, shimmer_top: float = 2060.0, rev_mix: float = 0.26) -> np.ndarray:
    fx = np.zeros((N, 2), dtype=np.float64)
    down_len = int(round(2.4 * SR))
    td = np.arange(down_len, dtype=np.float64) / SR
    for bar in (0, 16):
        n = np.column_stack([rng.uniform(-1.0, 1.0, down_len), rng.uniform(-1.0, 1.0, down_len)])
        env = np.minimum(1.0, td / 0.03) * np.exp(-td * 1.65)
        clip = bp_filter_stereo(n * env[:, None], 900.0, 9500.0) * 0.22
        add_stereo_wrapped(fx, int(round(bar * BAR_S * SR)), clip)

    rise_len = int(round(2.0 * BAR_S * SR))
    tr = np.arange(rise_len, dtype=np.float64) / (rise_len - 1)
    for target_bar in (8, 16, 32):
        n = np.column_stack([rng.uniform(-1.0, 1.0, rise_len), rng.uniform(-1.0, 1.0, rise_len)])
        env = (tr ** 2.4) * np.minimum(1.0, (1.0 - tr) / 0.025)
        f_sweep = shimmer_base + (shimmer_top - shimmer_base) * (tr ** 2.0)
        ph = np.cumsum(f_sweep) / SR
        shimmer = np.sin(2.0 * math.pi * ph) * 0.14
        clip = bp_filter_stereo(n * env[:, None], 600.0, 8200.0) * 0.18 + np.column_stack([shimmer * env, shimmer * env])
        start = int(round(target_bar * BAR_S * SR)) - rise_len
        add_stereo_wrapped(fx, start, clip)
    return circular_room_reverb(fx, rev_mix)


# --- Individual track synthesizers ---

def synth_summer(spec: TrackSpec, rng: np.random.Generator) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    """Approved sunny electro-house / street cruise (A minor)."""
    drums = np.zeros((N, 2), dtype=np.float64)
    sidechain = np.ones(N, dtype=np.float64)
    kick = make_kick(49.0, 116.0, 8.2, 0.22, 1.25)
    clap = make_clap(rng)
    ch = make_hat(rng, 0.065, 62.0, 0.8)
    oh = make_hat(rng, 0.22, 16.0, 1.2)
    shaker = make_shaker(rng)
    sc_curve = make_sc_curve(0.62, 9.8)
    beat_len = sc_curve.shape[0]

    for bar in range(BARS):
        is_fill = bar in (7, 15, 23, 31)
        for beat in range(4):
            pos = int(round((bar * 4 + beat) * BEAT_S * SR))
            if not (is_fill and beat == 3):
                add_stereo_wrapped(drums, pos, kick * 0.92)
                if pos + beat_len <= N:
                    sidechain[pos:pos + beat_len] = np.minimum(sidechain[pos:pos + beat_len], sc_curve)
            elif bar == 31:
                add_stereo_wrapped(drums, pos, kick * 0.72)
                add_stereo_wrapped(drums, pos + int(0.5 * BEAT_S * SR), kick * 0.84)
            if bar >= 4 and beat in (1, 3):
                add_stereo_wrapped(drums, pos, clap * (0.95 if bar < 16 else 1.08))
            if bar >= 8:
                add_stereo_wrapped(drums, pos + int(round(0.5 * BEAT_S * SR)), oh * 0.24)
        for s in range(16):
            swing_s = 0.012 * STEP_S if (s % 2 == 1) else 0.0
            pos = int(round((bar * 16 + s) * STEP_S * SR + swing_s * SR))
            if bar >= 2:
                accent = 0.16 if s % 4 == 2 else (0.10 if s % 2 == 0 else 0.12)
                add_stereo_wrapped(drums, pos, ch * accent)
            if bar >= 16 and s % 2 == 1:
                add_stereo_wrapped(drums, pos, shaker * (0.85 if s % 4 == 1 else 1.15))
        if is_fill:
            for k in range(4):
                add_stereo_wrapped(drums, int(round((bar * 16 + 12 + k) * STEP_S * SR)), clap * (0.45 + 0.16 * k))

    # Bass
    bass = np.zeros((N, 2), dtype=np.float64)
    pat = [0.9, 0.0, 0.72, 0.65, 0.0, 0.78, 0.92, 0.0, 0.85, 0.0, 0.72, 0.65, 0.0, 0.82, 0.70, 0.55]
    note_len = int(round(STEP_S * 1.18 * SR))
    t = np.arange(note_len, dtype=np.float64) / SR
    for bar in range(BARS):
        root, _ = get_prog(spec, bar)
        energy = 0.72 if bar < 4 else (0.95 if bar < 16 else 1.05)
        for s in range(16):
            vel = pat[s]
            if vel <= 0.0:
                continue
            hz = midi_hz(root + (12 if s in (6, 13) and bar >= 4 else 0))
            sub = np.sin(2.0 * math.pi * hz * t) * 0.78
            saw_l = band_limited_saw(np.cumsum(np.full(note_len, hz * 1.004)) / SR, 8)
            saw_r = band_limited_saw(np.cumsum(np.full(note_len, hz * 0.996)) / SR, 8)
            env = np.minimum(1.0, t / 0.006) * np.exp(-t * 10.5)
            bright = 0.28 + 0.34 * np.exp(-t * 19.0)
            pos = int(round((bar * 16 + s) * STEP_S * SR))
            add_stereo_wrapped(bass, pos, np.column_stack([(sub + saw_l * bright) * env * vel * energy, (sub + saw_r * bright) * env * vel * energy]))
    bass = one_pole_lp_stereo(bass, 680.0) * sidechain[:, None] * 0.42

    # Chords pad
    chords = np.zeros((N, 2), dtype=np.float64)
    block_len = int(round(2 * BAR_S * SR))
    tc = np.arange(block_len, dtype=np.float64) / SR
    fade = np.minimum(1.0, tc / 0.14) * np.minimum(1.0, (2 * BAR_S - tc) / 0.18)
    for b0 in range(0, BARS, 2):
        _, notes = get_prog(spec, b0)
        pl = np.zeros(block_len, dtype=np.float64)
        pr = np.zeros(block_len, dtype=np.float64)
        for idx, n in enumerate(notes):
            hz = midi_hz(n)
            det = 0.0035 + 0.001 * (idx % 3)
            s1 = band_limited_saw(hz * (1.0 - det) * tc, 6)
            s2 = band_limited_saw(hz * (1.0 + det) * tc, 6)
            pan = 0.32 + 0.36 * (idx / max(1, len(notes) - 1))
            pl += (s1 * (1.0 - pan) + s2 * pan * 0.6) * 0.18
            pr += (s2 * pan + s1 * (1.0 - pan) * 0.6) * 0.18
        swell = 0.72 if b0 < 8 else (0.95 if b0 < 16 else 1.08)
        trem = 0.90 + 0.10 * np.sin(2.0 * math.pi * (tc / BAR_S))
        add_stereo_wrapped(chords, int(round(b0 * BAR_S * SR)), np.column_stack([pl, pr]) * (fade * trem * swell)[:, None])
    chords = circular_room_reverb(bp_filter_stereo(chords, 180.0, 2200.0), 0.28) * (0.45 + 0.55 * sidechain)[:, None] * 0.34

    # Arp lead
    arp = np.zeros((N, 2), dtype=np.float64)
    alen = int(round(STEP_S * 1.45 * SR))
    ta = np.arange(alen, dtype=np.float64) / SR
    aenv = np.minimum(1.0, ta / 0.005) * np.exp(-ta * 11.5)
    motif_a = [0, 2, 3, 4, 3, 2, 1, 3, 0, 2, 4, 3, 2, 4, 3, 1]
    motif_b = [4, 3, 2, 4, 3, 1, 2, 0, 3, 4, 2, 3, 4, 2, 1, 2]
    for bar in range(BARS):
        if bar < 4:
            continue
        if bar < 8:
            mask, level = [0, 6, 10, 14], 0.45
        elif bar < 16:
            mask, level = [0, 2, 3, 6, 8, 10, 11, 14], 0.80
        else:
            mask, level = [0, 2, 3, 4, 6, 8, 10, 11, 12, 14, 15], 0.96
        _, chord = get_prog(spec, bar)
        motif = motif_a if (bar % 16) < 8 else motif_b
        for s in mask:
            tone = chord[motif[s] % len(chord)] + (12 if bar >= 16 and s in (4, 11, 15) else 0)
            hz = midi_hz(tone)
            mod = np.sin(2.0 * math.pi * hz * 2.0 * ta) * np.exp(-ta * 22.0) * 0.45
            sig = (np.sin(2.0 * math.pi * hz * ta + mod) + 0.25 * np.sin(2.0 * math.pi * hz * 2.0 * ta)) * aenv
            vel = 1.0 if s % 4 == 0 else (0.85 if s % 2 == 0 else 0.72)
            pan = 0.35 + 0.30 * math.sin(s * 0.8)
            add_stereo_wrapped(arp, int(round((bar * 16 + s) * STEP_S * SR)), np.column_stack([sig * (1.0 - pan), sig * pan]) * (vel * level))
    arp = circular_room_reverb(circular_ping_pong_delay(bp_filter_stereo(arp, 420.0, 6400.0), BEAT_S * 0.75, 0.42, 0.42), 0.22)
    arp *= (0.68 + 0.32 * sidechain)[:, None] * 0.36

    fx = make_fx_risers(rng, 260.0, 2060.0, 0.26)
    return drums, bass, chords, arp, fx


def synth_autumn(spec: TrackSpec, rng: np.random.Generator) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    """Warm golden nu-disco / funk-drive (D minor) with Rhodes stabs & bouncy octave bass."""
    drums = np.zeros((N, 2), dtype=np.float64)
    sidechain = np.ones(N, dtype=np.float64)
    kick = make_kick(52.0, 93.0, 9.5, 0.12, 1.18)  # Warmer woody kick
    clap = make_clap(rng, 520.0, 6200.0, 210.0, 20.0)
    rim = make_rimshot()
    ch = make_hat(rng, 0.055, 68.0, 0.45, 3600.0, 11800.0)
    oh = make_hat(rng, 0.19, 17.5, 0.65, 3800.0, 12200.0)
    shaker = make_shaker(rng, 4400.0, 10800.0, 0.22)
    sc_curve = make_sc_curve(0.55, 10.5)
    beat_len = sc_curve.shape[0]

    for bar in range(BARS):
        is_fill = bar in (7, 15, 23, 31)
        for beat in range(4):
            pos = int(round((bar * 4 + beat) * BEAT_S * SR))
            if not (is_fill and beat == 3):
                add_stereo_wrapped(drums, pos, kick * 0.90)
                if pos + beat_len <= N:
                    sidechain[pos:pos + beat_len] = np.minimum(sidechain[pos:pos + beat_len], sc_curve)
            if beat in (1, 3):
                add_stereo_wrapped(drums, pos, rim * (0.90 if bar < 4 else 1.05))
                if bar >= 4:
                    add_stereo_wrapped(drums, pos, clap * (0.78 if bar < 16 else 0.94))
            if bar >= 4:
                add_stereo_wrapped(drums, pos + int(round(0.5 * BEAT_S * SR)), oh * 0.22)
        for s in range(16):
            # Subtle nu-disco shuffle swing on 16ths
            swing_s = 0.028 * STEP_S if (s % 2 == 1) else 0.0
            pos = int(round((bar * 16 + s) * STEP_S * SR + swing_s * SR))
            if bar >= 2:
                accent = 0.15 if s % 4 == 2 else (0.09 if s % 2 == 0 else 0.13)
                add_stereo_wrapped(drums, pos, ch * accent)
            add_stereo_wrapped(drums, pos, shaker * (0.55 if s % 2 == 0 else 1.05))
        if is_fill:
            for k, step in enumerate([10, 12, 14, 15]):
                add_stereo_wrapped(drums, int(round((bar * 16 + step) * STEP_S * SR)), rim * (0.72 + 0.12 * k))

    # Bouncy nu-disco octave bass
    bass = np.zeros((N, 2), dtype=np.float64)
    # Classic funk-disco bounce: (vel, octave_up)
    bpat = [
        (0.95, 0), (0.0, 0), (0.82, 12), (0.60, 0),
        (0.0, 0), (0.78, 0), (0.90, 12), (0.0, 0),
        (0.88, 0), (0.0, 0), (0.78, 12), (0.65, 7),
        (0.0, 0), (0.85, 0), (0.76, 12), (0.55, 10),
    ]
    blen = int(round(STEP_S * 1.28 * SR))
    tb = np.arange(blen, dtype=np.float64) / SR
    for bar in range(BARS):
        root, _ = get_prog(spec, bar)
        energy = 0.78 if bar < 4 else (0.96 if bar < 16 else 1.06)
        for s, (vel, offs) in enumerate(bpat):
            if vel <= 0.0:
                continue
            hz = midi_hz(root + (offs if bar >= 4 or offs == 0 else 0))
            sub = np.sin(2.0 * math.pi * hz * tb) * 0.80
            # Warm plucked electric-bass harmonic bite
            mid = np.sin(2.0 * math.pi * hz * 2.0 * tb) * np.exp(-tb * 15.0) * 0.36
            slap = band_limited_saw(hz * tb, 6) * np.exp(-tb * 24.0) * 0.28
            env = np.minimum(1.0, tb / 0.005) * np.exp(-tb * 9.5)
            mono = (sub + mid + slap) * env * vel * energy
            swing_s = 0.022 * STEP_S if (s % 2 == 1) else 0.0
            pos = int(round((bar * 16 + s) * STEP_S * SR + swing_s * SR))
            add_stereo_wrapped(bass, pos, np.column_stack([mono, mono]))
    bass = one_pole_lp_stereo(bass, 760.0) * sidechain[:, None] * 0.44

    # Warm FM Rhodes electric piano stabs + soft golden sustain pad
    chords = np.zeros((N, 2), dtype=np.float64)
    stab_len = int(round(0.46 * SR))
    ts = np.arange(stab_len, dtype=np.float64) / SR
    s_env = np.minimum(1.0, ts / 0.006) * np.exp(-ts * 5.2)
    stab_steps = [0, 3, 6, 10, 12, 14]
    for bar in range(BARS):
        _, notes = get_prog(spec, bar)
        lvl = 0.58 if bar < 4 else (0.85 if bar < 16 else 0.96)
        for s in stab_steps:
            if bar < 4 and s not in (0, 6, 12):
                continue
            cl = np.zeros(stab_len, dtype=np.float64)
            cr = np.zeros(stab_len, dtype=np.float64)
            for idx, n in enumerate(notes):
                hz = midi_hz(n + (12 if idx == 0 and bar >= 16 else 0))
                mod = np.sin(2.0 * math.pi * hz * 14.0 * ts) * np.exp(-ts * 38.0) * 0.22
                tone = np.sin(2.0 * math.pi * hz * ts + mod) * 0.85 + np.sin(2.0 * math.pi * hz * 2.0 * ts) * 0.18 * np.exp(-ts * 12.0)
                pan = 0.30 + 0.40 * (idx / max(1, len(notes) - 1))
                cl += tone * (1.0 - pan) * 0.24
                cr += tone * pan * 0.24
            swing_s = 0.024 * STEP_S if (s % 2 == 1) else 0.0
            pos = int(round((bar * 16 + s) * STEP_S * SR + swing_s * SR))
            add_stereo_wrapped(chords, pos, np.column_stack([cl, cr]) * s_env[:, None] * lvl)
    chords = circular_room_reverb(bp_filter_stereo(chords, 210.0, 3100.0), 0.30) * (0.55 + 0.45 * sidechain)[:, None] * 0.44

    # Warm muted clav / guitar-like golden lead motif
    arp = np.zeros((N, 2), dtype=np.float64)
    alen = int(round(STEP_S * 1.15 * SR))
    ta = np.arange(alen, dtype=np.float64) / SR
    aenv = np.minimum(1.0, ta / 0.004) * np.exp(-ta * 15.5)
    motif = [2, 4, 3, 1, 2, 4, 3, 2]
    for bar in range(BARS):
        if bar < 6:
            continue
        steps = [2, 5, 7, 10, 14] if bar < 16 else [1, 2, 5, 6, 9, 10, 13, 14, 15]
        _, chord = get_prog(spec, bar)
        lvl = 0.65 if bar < 16 else 0.88
        for idx, s in enumerate(steps):
            tone = chord[motif[(idx + bar) % len(motif)] % len(chord)] + 12
            hz = midi_hz(tone)
            sq = band_limited_square(hz * ta, 5)
            sig = (sq * 0.45 + np.sin(2.0 * math.pi * hz * ta) * 0.55) * aenv * lvl
            pan = 0.36 + 0.28 * math.sin((s + bar) * 0.9)
            swing_s = 0.024 * STEP_S if (s % 2 == 1) else 0.0
            pos = int(round((bar * 16 + s) * STEP_S * SR + swing_s * SR))
            add_stereo_wrapped(arp, pos, np.column_stack([sig * (1.0 - pan), sig * pan]))
    arp = circular_room_reverb(circular_ping_pong_delay(bp_filter_stereo(arp, 480.0, 4400.0), BEAT_S * 0.5, 0.36, 0.36, 400.0, 4200.0), 0.24)
    arp *= (0.72 + 0.28 * sidechain)[:, None] * 0.36

    fx = make_fx_risers(rng, 220.0, 1480.0, 0.28)
    return drums, bass, chords, arp, fx


def synth_winter(spec: TrackSpec, rng: np.random.Generator) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    """Crisp arctic melodic electro (F# minor) with celesta bell arps & frosty wide reverb."""
    drums = np.zeros((N, 2), dtype=np.float64)
    sidechain = np.ones(N, dtype=np.float64)
    kick = make_kick(50.0, 130.0, 9.8, 0.30, 1.28)  # Tight crisp arctic kick
    clap = make_clap(rng, 900.0, 9200.0, 230.0, 22.0)
    ch = make_hat(rng, 0.06, 70.0, 1.5, 5200.0, 16000.0)
    oh = make_hat(rng, 0.24, 15.0, 1.7, 5000.0, 16200.0)
    shaker = make_shaker(rng, 6800.0, 15500.0, 0.14)
    sc_curve = make_sc_curve(0.60, 10.2)
    beat_len = sc_curve.shape[0]

    for bar in range(BARS):
        is_fill = bar in (7, 15, 23, 31)
        for beat in range(4):
            pos = int(round((bar * 4 + beat) * BEAT_S * SR))
            if not (is_fill and beat == 3):
                add_stereo_wrapped(drums, pos, kick * 0.90)
                if pos + beat_len <= N:
                    sidechain[pos:pos + beat_len] = np.minimum(sidechain[pos:pos + beat_len], sc_curve)
            elif bar == 31:
                add_stereo_wrapped(drums, pos, kick * 0.72)
                add_stereo_wrapped(drums, pos + int(0.5 * BEAT_S * SR), kick * 0.85)
            if bar >= 4 and beat in (1, 3):
                add_stereo_wrapped(drums, pos, clap * (0.90 if bar < 16 else 1.02))
            if bar >= 8:
                add_stereo_wrapped(drums, pos + int(round(0.5 * BEAT_S * SR)), oh * 0.22)
        for s in range(16):
            pos = int(round((bar * 16 + s) * STEP_S * SR))
            if bar >= 2:
                accent = 0.15 if s % 4 == 2 else (0.08 if s % 2 == 0 else 0.11)
                add_stereo_wrapped(drums, pos, ch * accent)
            if bar >= 16 and s % 2 == 1:
                add_stereo_wrapped(drums, pos, shaker * 0.95)
        if is_fill:
            for k in range(4):
                add_stereo_wrapped(drums, int(round((bar * 16 + 12 + k) * STEP_S * SR)), clap * (0.42 + 0.16 * k))

    # Clean frosty sub + tight FM pluck bass
    bass = np.zeros((N, 2), dtype=np.float64)
    pat = [0.92, 0.0, 0.0, 0.72, 0.0, 0.0, 0.86, 0.0, 0.88, 0.0, 0.70, 0.0, 0.0, 0.78, 0.65, 0.0]
    blen = int(round(STEP_S * 1.45 * SR))
    tb = np.arange(blen, dtype=np.float64) / SR
    for bar in range(BARS):
        root, _ = get_prog(spec, bar)
        energy = 0.78 if bar < 4 else (0.96 if bar < 16 else 1.05)
        for s in range(16):
            vel = pat[s]
            if vel <= 0.0:
                continue
            hz = midi_hz(root + (12 if s == 13 and bar >= 8 else 0))
            mod = np.sin(2.0 * math.pi * hz * 2.0 * tb) * np.exp(-tb * 22.0) * 0.85
            sub = np.sin(2.0 * math.pi * hz * tb + mod * 0.25) * 0.88
            env = np.minimum(1.0, tb / 0.004) * np.exp(-tb * 8.4)
            mono = sub * env * vel * energy
            add_stereo_wrapped(bass, int(round((bar * 16 + s) * STEP_S * SR)), np.column_stack([mono, mono]))
    bass = one_pole_lp_stereo(bass, 580.0) * sidechain[:, None] * 0.44

    # Airy crystalline high-register pad
    chords = np.zeros((N, 2), dtype=np.float64)
    block_len = int(round(2 * BAR_S * SR))
    tc = np.arange(block_len, dtype=np.float64) / SR
    fade = np.minimum(1.0, tc / 0.22) * np.minimum(1.0, (2 * BAR_S - tc) / 0.26)
    for b0 in range(0, BARS, 2):
        _, notes = get_prog(spec, b0)
        pl = np.zeros(block_len, dtype=np.float64)
        pr = np.zeros(block_len, dtype=np.float64)
        for idx, n in enumerate(notes):
            hz = midi_hz(n + 12 if idx >= 2 else n)
            det = 0.004 + 0.0012 * (idx % 3)
            s1 = np.sin(2.0 * math.pi * hz * (1.0 - det) * tc) + 0.22 * band_limited_saw(hz * (1.0 - det) * tc, 4)
            s2 = np.sin(2.0 * math.pi * hz * (1.0 + det) * tc) + 0.22 * band_limited_saw(hz * (1.0 + det) * tc, 4)
            pan = 0.25 + 0.50 * (idx / max(1, len(notes) - 1))
            pl += (s1 * (1.0 - pan) + s2 * pan * 0.5) * 0.19
            pr += (s2 * pan + s1 * (1.0 - pan) * 0.5) * 0.19
        swell = 0.72 if b0 < 8 else (0.94 if b0 < 16 else 1.06)
        trem = 0.88 + 0.12 * np.sin(2.0 * math.pi * (tc / (BAR_S * 2.0)))
        add_stereo_wrapped(chords, int(round(b0 * BAR_S * SR)), np.column_stack([pl, pr]) * (fade * trem * swell)[:, None])
    chords = circular_room_reverb(bp_filter_stereo(chords, 340.0, 4800.0), 0.36, 350.0, 7200.0) * (0.48 + 0.52 * sidechain)[:, None] * 0.34

    # Shimmering glass / celesta bell arpeggios
    arp = np.zeros((N, 2), dtype=np.float64)
    alen = int(round(STEP_S * 2.2 * SR))
    ta = np.arange(alen, dtype=np.float64) / SR
    aenv = np.minimum(1.0, ta / 0.0025) * np.exp(-ta * 7.8)
    motif_a = [0, 2, 4, 3, 2, 4, 1, 3, 0, 3, 4, 2, 1, 4, 3, 2]
    motif_b = [4, 2, 3, 4, 1, 3, 2, 4, 3, 0, 2, 4, 3, 2, 4, 1]
    for bar in range(BARS):
        if bar < 4:
            mask, level = [0, 8], 0.42
        elif bar < 8:
            mask, level = [0, 4, 8, 12], 0.62
        elif bar < 16:
            mask, level = [0, 2, 4, 6, 8, 10, 12, 14], 0.82
        else:
            mask, level = [0, 2, 3, 6, 8, 10, 11, 14, 15], 0.94
        _, chord = get_prog(spec, bar)
        motif = motif_a if (bar % 16) < 8 else motif_b
        for s in mask:
            tone = chord[motif[s] % len(chord)] + 12 + (12 if bar >= 16 and s in (3, 11, 15) else 0)
            hz = midi_hz(tone)
            # Bell/celesta FM partial ratio 3.0 gives crisp crystalline frost sparkle
            mod = np.sin(2.0 * math.pi * hz * 3.0 * ta) * np.exp(-ta * 26.0) * 0.62
            sig = (np.sin(2.0 * math.pi * hz * ta + mod) + 0.18 * np.sin(2.0 * math.pi * hz * 4.0 * ta) * np.exp(-ta * 18.0)) * aenv
            vel = 1.0 if s % 4 == 0 else 0.78
            pan = 0.25 + 0.50 * (0.5 + 0.5 * math.sin(s * 0.95 + bar * 0.4))
            add_stereo_wrapped(arp, int(round((bar * 16 + s) * STEP_S * SR)), np.column_stack([sig * (1.0 - pan), sig * pan]) * (vel * level))
    arp = circular_room_reverb(circular_ping_pong_delay(bp_filter_stereo(arp, 520.0, 9200.0), BEAT_S * 0.75, 0.48, 0.50, 480.0, 8600.0), 0.36, 400.0, 7800.0)
    arp *= (0.72 + 0.28 * sidechain)[:, None] * 0.34

    fx = make_fx_risers(rng, 520.0, 3200.0, 0.34)
    return drums, bass, chords, arp, fx


def synth_night(spec: TrackSpec, rng: np.random.Generator) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    """Deep night synth-house / urban cyberpunk cruise (C minor)."""
    drums = np.zeros((N, 2), dtype=np.float64)
    sidechain = np.ones(N, dtype=np.float64)
    kick = make_kick(44.0, 106.0, 6.8, 0.18, 1.32)  # Deep weightier sub-kick
    clap = make_clap(rng, 480.0, 5600.0, 172.0, 24.0)  # Tight room-gated snap
    ch = make_hat(rng, 0.055, 68.0, 0.55, 3200.0, 11500.0)
    oh = make_hat(rng, 0.18, 18.0, 0.85, 3600.0, 12000.0)
    sc_curve = make_sc_curve(0.68, 8.6)
    beat_len = sc_curve.shape[0]

    for bar in range(BARS):
        is_fill = bar in (7, 15, 23, 31)
        for beat in range(4):
            pos = int(round((bar * 4 + beat) * BEAT_S * SR))
            if not (is_fill and beat == 3):
                add_stereo_wrapped(drums, pos, kick * 0.94)
                if pos + beat_len <= N:
                    sidechain[pos:pos + beat_len] = np.minimum(sidechain[pos:pos + beat_len], sc_curve)
            elif bar == 31:
                add_stereo_wrapped(drums, pos, kick * 0.78)
                add_stereo_wrapped(drums, pos + int(0.5 * BEAT_S * SR), kick * 0.88)
            if bar >= 4 and beat in (1, 3):
                add_stereo_wrapped(drums, pos, clap * (0.94 if bar < 16 else 1.06))
            if bar >= 8:
                add_stereo_wrapped(drums, pos + int(round(0.5 * BEAT_S * SR)), oh * 0.21)
        for s in range(16):
            pos = int(round((bar * 16 + s) * STEP_S * SR))
            if bar >= 2:
                accent = 0.17 if s % 4 == 2 else (0.10 if s % 2 == 0 else 0.12)
                add_stereo_wrapped(drums, pos, ch * accent)
        if is_fill:
            for k in range(3):
                add_stereo_wrapped(drums, int(round((bar * 16 + 13 + k) * STEP_S * SR)), clap * (0.50 + 0.16 * k))

    # Darker rolling filtered Reese / analog 16th bass
    bass = np.zeros((N, 2), dtype=np.float64)
    blen = int(round(STEP_S * 1.12 * SR))
    tb = np.arange(blen, dtype=np.float64) / SR
    for bar in range(BARS):
        root, _ = get_prog(spec, bar)
        energy = 0.76 if bar < 4 else (0.96 if bar < 16 else 1.08)
        for s in range(16):
            # Rolling 16th pulse with subtle breath on downbeat
            vel = 0.58 if s % 4 == 0 else (0.88 if s % 4 == 2 else 0.72)
            hz = midi_hz(root + (12 if s in (7, 14) and bar >= 16 else 0))
            sub = np.sin(2.0 * math.pi * hz * tb) * 0.76
            s1 = band_limited_saw(np.cumsum(np.full(blen, hz * 1.007)) / SR, 8)
            s2 = band_limited_saw(np.cumsum(np.full(blen, hz * 0.993)) / SR, 8)
            env = np.minimum(1.0, tb / 0.005) * np.exp(-tb * 10.0)
            pos = int(round((bar * 16 + s) * STEP_S * SR))
            add_stereo_wrapped(bass, pos, np.column_stack([(sub + s1 * 0.34) * env * vel * energy, (sub + s2 * 0.34) * env * vel * energy]))
    bass = one_pole_lp_stereo(bass, 480.0) * sidechain[:, None] * 0.48

    # Moody lush minor-9th darkwave pad
    chords = np.zeros((N, 2), dtype=np.float64)
    block_len = int(round(2 * BAR_S * SR))
    tc = np.arange(block_len, dtype=np.float64) / SR
    fade = np.minimum(1.0, tc / 0.20) * np.minimum(1.0, (2 * BAR_S - tc) / 0.24)
    for b0 in range(0, BARS, 2):
        _, notes = get_prog(spec, b0)
        pl = np.zeros(block_len, dtype=np.float64)
        pr = np.zeros(block_len, dtype=np.float64)
        for idx, n in enumerate(notes):
            hz = midi_hz(n)
            det = 0.006 + 0.0014 * (idx % 3)
            s1 = band_limited_saw(hz * (1.0 - det) * tc, 6)
            s2 = band_limited_saw(hz * (1.0 + det) * tc, 6)
            pan = 0.28 + 0.44 * (idx / max(1, len(notes) - 1))
            pl += (s1 * (1.0 - pan) + s2 * pan * 0.6) * 0.19
            pr += (s2 * pan + s1 * (1.0 - pan) * 0.6) * 0.19
        swell = 0.72 if b0 < 8 else (0.94 if b0 < 16 else 1.08)
        trem = 0.86 + 0.14 * np.sin(2.0 * math.pi * (tc / BAR_S))
        add_stereo_wrapped(chords, int(round(b0 * BAR_S * SR)), np.column_stack([pl, pr]) * (fade * trem * swell)[:, None])
    chords = circular_room_reverb(bp_filter_stereo(chords, 160.0, 1750.0), 0.34, 180.0, 4200.0) * (0.40 + 0.60 * sidechain)[:, None] * 0.38

    # Hypnotic pulsing neon synth sequence
    arp = np.zeros((N, 2), dtype=np.float64)
    alen = int(round(STEP_S * 1.65 * SR))
    ta = np.arange(alen, dtype=np.float64) / SR
    aenv = np.minimum(1.0, ta / 0.004) * np.exp(-ta * 10.5)
    motif_a = [0, 3, 2, 4, 0, 2, 3, 1]
    motif_b = [4, 2, 3, 0, 4, 3, 1, 2]
    for bar in range(BARS):
        if bar < 4:
            continue
        mask = [0, 3, 6, 9, 12, 14] if bar < 16 else [0, 2, 3, 6, 8, 9, 12, 14, 15]
        lvl = 0.72 if bar < 16 else 0.92
        _, chord = get_prog(spec, bar)
        motif = motif_a if (bar % 16) < 8 else motif_b
        for idx, s in enumerate(mask):
            tone = chord[motif[idx % len(motif)] % len(chord)] + (12 if bar >= 16 and s in (6, 14) else 0)
            hz = midi_hz(tone)
            s1 = band_limited_saw(hz * 1.005 * ta, 6)
            s2 = band_limited_square(hz * 0.995 * ta, 5)
            sig = (s1 * 0.56 + s2 * 0.36) * aenv * lvl
            pan = 0.30 + 0.40 * (0.5 + 0.5 * math.sin(s * 0.75))
            add_stereo_wrapped(arp, int(round((bar * 16 + s) * STEP_S * SR)), np.column_stack([sig * (1.0 - pan), sig * pan]))
    arp = circular_room_reverb(circular_ping_pong_delay(bp_filter_stereo(arp, 360.0, 4800.0), BEAT_S * 0.75, 0.46, 0.46, 300.0, 4400.0), 0.28, 260.0, 5200.0)
    arp *= (0.64 + 0.36 * sidechain)[:, None] * 0.38

    fx = make_fx_risers(rng, 190.0, 1400.0, 0.30)
    return drums, bass, chords, arp, fx


def synth_vice(spec: TrackSpec, rng: np.random.Generator) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    """Blazing 80s Miami Outrun / Retrowave bonus theme (D minor)."""
    drums = np.zeros((N, 2), dtype=np.float64)
    sidechain = np.ones(N, dtype=np.float64)
    kick = make_kick(48.0, 128.0, 8.0, 0.26, 1.38)
    snare = make_gated_snare(rng)
    ch = make_hat(rng, 0.06, 62.0, 1.25, 4200.0, 15000.0)
    oh = make_hat(rng, 0.22, 16.0, 1.4, 4000.0, 15000.0)
    tom_hi = make_tom(240.0, 142.0)
    tom_mid = make_tom(185.0, 108.0)
    tom_lo = make_tom(140.0, 78.0)
    sc_curve = make_sc_curve(0.56, 10.0)
    beat_len = sc_curve.shape[0]

    for bar in range(BARS):
        is_fill = bar in (7, 15, 23, 31)
        for beat in range(4):
            pos = int(round((bar * 4 + beat) * BEAT_S * SR))
            if not (is_fill and beat == 3):
                add_stereo_wrapped(drums, pos, kick * 0.96)
                if pos + beat_len <= N:
                    sidechain[pos:pos + beat_len] = np.minimum(sidechain[pos:pos + beat_len], sc_curve)
            if beat in (1, 3) and not (is_fill and beat == 3):
                add_stereo_wrapped(drums, pos, snare * 0.94)
            if bar >= 4:
                add_stereo_wrapped(drums, pos + int(round(0.5 * BEAT_S * SR)), oh * 0.24)
        for s in range(16):
            pos = int(round((bar * 16 + s) * STEP_S * SR))
            accent = 0.16 if s % 4 == 2 else (0.10 if s % 2 == 0 else 0.12)
            add_stereo_wrapped(drums, pos, ch * accent)
        # Iconic 80s electronic tom turnaround fills
        if is_fill:
            fill_seq = [(10, tom_hi, 0.30), (11, tom_hi, 0.70), (12, tom_mid, 0.35), (13, tom_mid, 0.65), (14, tom_lo, 0.45), (15, tom_lo, 0.55)]
            for step, tom_clip, pan in fill_seq:
                pos = int(round((bar * 16 + step) * STEP_S * SR))
                mono = tom_clip[:, 0]
                add_stereo_wrapped(drums, pos, np.column_stack([mono * (1.0 - pan), mono * pan]) * 1.1)

    # Relentless rolling 16th-note Juno-106 octave saw bass
    bass = np.zeros((N, 2), dtype=np.float64)
    blen = int(round(STEP_S * 1.08 * SR))
    tb = np.arange(blen, dtype=np.float64) / SR
    for bar in range(BARS):
        root, _ = get_prog(spec, bar)
        energy = 0.90 if bar < 8 else 1.06
        for s in range(16):
            offs = 12 if (s % 2 == 1) else 0
            vel = 0.92 if s % 4 == 0 else (0.82 if s % 2 == 0 else 0.76)
            hz = midi_hz(root + offs)
            sub = np.sin(2.0 * math.pi * hz * tb) * 0.58
            s1 = band_limited_saw(np.cumsum(np.full(blen, hz * 1.005)) / SR, 10)
            s2 = band_limited_saw(np.cumsum(np.full(blen, hz * 0.995)) / SR, 10)
            env = np.minimum(1.0, tb / 0.003) * np.exp(-tb * 12.5)
            pos = int(round((bar * 16 + s) * STEP_S * SR))
            add_stereo_wrapped(bass, pos, np.column_stack([(sub + s1 * 0.48) * env * vel * energy, (sub + s2 * 0.48) * env * vel * energy]))
    bass = one_pole_lp_stereo(bass, 920.0) * sidechain[:, None] * 0.42

    # Bold detuned 80s poly-brass stabs + warm sunset pad
    chords = np.zeros((N, 2), dtype=np.float64)
    block_len = int(round(2 * BAR_S * SR))
    tc = np.arange(block_len, dtype=np.float64) / SR
    fade = np.minimum(1.0, tc / 0.08) * np.minimum(1.0, (2 * BAR_S - tc) / 0.14)
    for b0 in range(0, BARS, 2):
        _, notes = get_prog(spec, b0)
        pl = np.zeros(block_len, dtype=np.float64)
        pr = np.zeros(block_len, dtype=np.float64)
        for idx, n in enumerate(notes):
            hz = midi_hz(n)
            det = 0.0065 + 0.0012 * (idx % 3)
            s1 = band_limited_saw(hz * (1.0 - det) * tc, 8)
            s2 = band_limited_saw(hz * (1.0 + det) * tc, 8)
            pan = 0.25 + 0.50 * (idx / max(1, len(notes) - 1))
            pl += (s1 * (1.0 - pan) + s2 * pan * 0.6) * 0.17
            pr += (s2 * pan + s1 * (1.0 - pan) * 0.6) * 0.17
        swell = 0.85 if b0 < 8 else 1.05
        add_stereo_wrapped(chords, int(round(b0 * BAR_S * SR)), np.column_stack([pl, pr]) * (fade * swell)[:, None])
    # Punchy brass stab hits on bar downbeats & bar+1 offbeat
    stab_len = int(round(0.42 * SR))
    ts = np.arange(stab_len, dtype=np.float64) / SR
    st_env = np.minimum(1.0, ts / 0.012) * np.exp(-ts * 5.8)
    for bar in range(BARS):
        _, notes = get_prog(spec, bar)
        for s in ([0, 6] if bar % 2 == 0 else [0, 10]):
            sl = np.zeros(stab_len, dtype=np.float64)
            sr = np.zeros(stab_len, dtype=np.float64)
            for idx, n in enumerate(notes):
                hz = midi_hz(n + 12)
                sl += band_limited_saw(hz * 1.005 * ts, 7) * 0.12
                sr += band_limited_saw(hz * 0.995 * ts, 7) * 0.12
            add_stereo_wrapped(chords, int(round((bar * 16 + s) * STEP_S * SR)), np.column_stack([sl, sr]) * st_env[:, None] * 0.85)
    chords = circular_room_reverb(bp_filter_stereo(chords, 200.0, 3400.0), 0.28) * (0.50 + 0.50 * sidechain)[:, None] * 0.34

    # Soaring heroic 80s synthwave lead melody + bright twin-octave arp
    arp = np.zeros((N, 2), dtype=np.float64)
    # Catchy 4-bar heroic lead phrases (midi note, start_16th_offset, len_16ths)
    lead_a = [
        (74, 0, 3), (77, 3, 3), (81, 6, 2), (79, 8, 4), (77, 12, 4),
        (74, 16, 4), (70, 20, 4), (74, 24, 3), (76, 27, 5),
        (77, 32, 3), (81, 35, 3), (84, 38, 2), (81, 40, 4), (79, 44, 4),
        (76, 48, 6), (79, 54, 2), (77, 56, 8),
    ]
    lead_b = [
        (79, 0, 3), (82, 3, 3), (81, 6, 2), (79, 8, 4), (77, 12, 4),
        (74, 16, 3), (77, 19, 3), (81, 22, 2), (81, 24, 8),
        (82, 32, 3), (81, 35, 3), (79, 38, 2), (77, 40, 4), (74, 44, 4),
        (73, 48, 4), (76, 52, 4), (81, 56, 8),
    ]
    for block in range(0, BARS, 4):
        phrase = lead_a if (block % 16) < 8 else lead_b
        lvl = 0.72 if block < 8 else 0.96
        for note, s_off, s_len in phrase:
            l_samples = int(round(s_len * STEP_S * SR * 0.96))
            tl = np.arange(l_samples, dtype=np.float64) / SR
            hz = midi_hz(note)
            vib = np.sin(2.0 * math.pi * 5.6 * tl) * 0.004 * np.minimum(1.0, tl / 0.15)
            ph1 = np.cumsum(hz * (1.0 + vib) * 1.005) / SR
            ph2 = np.cumsum(hz * (1.0 + vib) * 0.995) / SR
            sig = (band_limited_saw(ph1, 8) * 0.55 + band_limited_square(ph2, 6) * 0.35)
            env = np.minimum(1.0, tl / 0.012) * np.minimum(1.0, (l_samples / SR - tl) / 0.03)
            pos = int(round((block * 16 + s_off) * STEP_S * SR))
            add_stereo_wrapped(arp, pos, np.column_stack([sig * env * lvl, sig * env * lvl]) * 0.52)

    # Sparkly twin-octave background arp
    alen = int(round(STEP_S * 1.1 * SR))
    ta = np.arange(alen, dtype=np.float64) / SR
    aenv = np.minimum(1.0, ta / 0.003) * np.exp(-ta * 14.0)
    for bar in range(BARS):
        if bar < 8:
            continue
        _, chord = get_prog(spec, bar)
        for s in range(0, 16, 2):
            tone = chord[s % len(chord)] + (24 if (s // 2) % 2 == 1 else 12)
            hz = midi_hz(tone)
            sig = band_limited_saw(hz * ta, 6) * aenv * 0.24
            pan = 0.25 if (s // 2) % 2 == 0 else 0.75
            add_stereo_wrapped(arp, int(round((bar * 16 + s) * STEP_S * SR)), np.column_stack([sig * (1.0 - pan), sig * pan]))

    arp = circular_room_reverb(circular_ping_pong_delay(bp_filter_stereo(arp, 420.0, 7200.0), BEAT_S * 0.5, 0.38, 0.36, 380.0, 6600.0), 0.28)
    arp *= (0.76 + 0.24 * sidechain)[:, None] * 0.42

    fx = make_fx_risers(rng, 293.0, 2349.0, 0.28)
    return drums, bass, chords, arp, fx


SYNTH_MAP = {
    "summer": synth_summer,
    "autumn": synth_autumn,
    "winter": synth_winter,
    "neon_rain": synth_night,
    "vice_city": synth_vice,
}


def write_wav_stereo(path: Path, data: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(data, -0.999, 0.999)
    pcm_i16 = (pcm * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm_i16.tobytes())


def generate_track(spec: TrackSpec) -> None:
    rng = np.random.default_rng(spec.seed)
    print(f"\n[{spec.biome}] Synthesizing '{spec.slug}' ({spec.key_label} — {spec.style_label})...")
    drums, bass, chords, arp, fx = SYNTH_MAP[spec.biome](spec, rng)
    raw_mix = drums + bass + chords + arp + fx

    # Master glue: gentle soft saturation + loudness normalization (-1.0 dBFS peak)
    sat = np.tanh(raw_mix * 1.12) / np.tanh(1.12)
    peak = float(np.max(np.abs(sat)))
    scale = (0.89 / peak) if peak > 1e-6 else 1.0
    master = sat * scale

    # Gentle 4 ms circular micro-crossfade across loop boundary -> zero click on both channels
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
        raise RuntimeError(f"{spec.slug} loop seam delta too high: {seam_l:.5f} / {seam_r:.5f}")

    # Save master WAV + 5 stems for Ardour (in git-ignored output/)
    ardour_dir = ARDOUR_ROOT / spec.slug
    ardour_dir.mkdir(parents=True, exist_ok=True)
    master_wav = ardour_dir / f"drive_bgm_{spec.slug}_master.wav"
    write_wav_stereo(master_wav, master)
    write_wav_stereo(ardour_dir / "01_drums.wav", drums * scale)
    write_wav_stereo(ardour_dir / "02_bass.wav", bass * scale)
    write_wav_stereo(ardour_dir / "03_chords.wav", chords * scale)
    write_wav_stereo(ardour_dir / "04_arp_lead.wav", arp * scale)
    write_wav_stereo(ardour_dir / "05_fx_risers.wav", fx * scale)
    (ardour_dir / "README_ARDOUR.txt").write_text(
        f"Drive BGM Stems for Ardour — {spec.biome} ({spec.slug})\n"
        f"{'=' * 56}\n"
        f"Style: {spec.style_label}\n"
        f"Tempo: {BPM:.0f} BPM | Time signature: 4/4 | Length: {BARS} bars ({LOOP_S:.4f} s)\n"
        f"Key: {spec.key_label}\n"
        "Format: 44.1 kHz, 16-bit PCM stereo WAV (seamless circular loop)\n\n"
        "Import into Ardour:\n"
        "1. Create a session at 44.1 kHz and set Tempo to 125 BPM (4/4).\n"
        "2. Drag 01_drums.wav .. 05_fx_risers.wav onto separate stereo tracks at 01|01|0000.\n"
        "3. Set Loop Range from 01|01|0000 to 33|01|0000 for seamless playback.\n"
        f"4. Export final loop as OGG Vorbis (< 3 MB) to:\n"
        f"   apps/russia/game_godot/drive_sfx/drive_bgm_{spec.slug}.ogg\n",
        encoding="utf-8",
    )

    # Encode lean OGG Vorbis loop strictly < 3 MB
    out_ogg = SFX_DIR / f"drive_bgm_{spec.slug}.ogg"
    out_ogg.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        [
            "ffmpeg", "-y", "-v", "error",
            "-i", str(master_wav),
            "-c:a", "libvorbis", "-q:a", "4",
            str(out_ogg),
        ],
        check=True,
    )
    size_bytes = out_ogg.stat().st_size
    size_mb = size_bytes / (1024.0 * 1024.0)
    print(f"  Encoded {out_ogg.name} -> {size_bytes:,} bytes ({size_mb:.2f} MB)")
    if size_bytes >= MAX_OGG_BYTES:
        raise RuntimeError(f"{out_ogg.name} exceeded 3 MB limit: {size_mb:.2f} MB")


def main() -> None:
    print(f"Generating {len(TRACKS)} seamless {BARS}-bar loops @ {BPM:.0f} BPM ({LOOP_S:.4f}s, {N:,} samples)...")
    for spec in TRACKS:
        generate_track(spec)
    print("\nAll 5 biome BGM tracks generated successfully!")


if __name__ == "__main__":
    main()
