#!/usr/bin/env python3
"""Generate a driving, seamlessly looping arcade background beat for Drive.

Specs:
  - Tempo: 125 BPM, 4/4
  - Length: exactly 32 bars = 61.4400 s = 2,709,504 samples @ 44.1 kHz stereo
  - Style: energetic melodic electro-house / synthwave cruise in A minor
  - Seamless loop: circular 2-pass delay/reverb/filter wrap-around (zero click)
  - Outputs:
      * game_godot/drive_sfx/drive_bgm.ogg (Vorbis, strictly < 3 MB)
      * output/drive_bgm_ardour/ (git-ignored master WAV + 5 stems for Ardour)
"""
from __future__ import annotations

import math
import subprocess
import wave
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
TOTAL_STEPS = BARS * 16                  # 512 16th steps

ROOT = Path(__file__).resolve().parents[2]
OUT_OGG = ROOT / "game_godot" / "drive_sfx" / "drive_bgm.ogg"
ARDOUR_DIR = ROOT / "output" / "drive_bgm_ardour"


def midi_hz(note: float) -> float:
    return 440.0 * (2.0 ** ((note - 69.0) / 12.0))


def one_pole_lp_stereo(x: np.ndarray, cutoff_hz: float) -> np.ndarray:
    """Fast vectorized 1-pole LP using FFT for exact circular phase-clean smoothing."""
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


def circular_ping_pong_delay(x: np.ndarray, delay_s: float, feedback: float, mix: float) -> np.ndarray:
    """Exact circular ping-pong delay so tail wraps from bar 32 straight into bar 1."""
    d = int(round(delay_s * SR))
    wet = np.zeros_like(x)
    in_l = x[:, 0]
    in_r = x[:, 1]
    # 6 taps decaying geometrically covers >99.5% of energy with perfect wrap-around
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
    wet = bp_filter_stereo(wet, 320.0, 4800.0)
    return x + wet * mix


def circular_room_reverb(x: np.ndarray, mix: float = 0.22) -> np.ndarray:
    """Lightweight circular multi-tap diffuse stereo reverb (zero loop seam)."""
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
    wet = bp_filter_stereo(wet, 240.0, 5600.0)
    return x + wet * mix


def add_stereo_wrapped(buf: np.ndarray, start_idx: int, clip: np.ndarray) -> None:
    """Add stereo clip into circular loop buffer with wrap-around."""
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
    """Warm alias-free additive sawtooth wave."""
    out = np.zeros_like(phase)
    for k in range(1, harmonics + 1):
        out += np.sin(2.0 * math.pi * k * phase) * (1.0 / k)
    return out * (2.0 / math.pi)


def make_kick() -> np.ndarray:
    length = int(0.34 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    # Punchy electro-house pitch sweep: 165 -> 49 Hz
    f_inst = 49.0 + 116.0 * np.exp(-t * 30.0) + 60.0 * np.exp(-t * 140.0)
    ph = np.cumsum(f_inst) / SR
    body = np.sin(2.0 * math.pi * ph) * np.exp(-t * 8.2)
    click = np.sin(2.0 * math.pi * 2400.0 * t) * np.exp(-t * 180.0) * 0.22
    env = np.minimum(1.0, t / 0.0025)
    mono = np.tanh((body * 1.15 + click) * env * 1.25) * 0.88
    return np.column_stack([mono, mono])


def make_clap(rng: np.random.Generator) -> np.ndarray:
    length = int(0.24 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    out = np.zeros((length, 2), dtype=np.float64)
    # Multi-burst hand clap transient + crisp tail
    burst_times = [0.0, 0.011, 0.023, 0.036]
    for ch in range(2):
        noise = rng.uniform(-1.0, 1.0, length)
        env = np.zeros(length)
        for bt in burst_times:
            dt = np.maximum(0.0, t - bt)
            mask = t >= bt
            env += np.where(mask, np.exp(-dt * 115.0) * 0.65, 0.0)
        tail_dt = np.maximum(0.0, t - 0.028)
        env += np.where(t >= 0.028, np.exp(-tail_dt * 18.0) * 0.82, 0.0)
        tone = np.sin(2.0 * math.pi * 195.0 * t) * np.exp(-t * 36.0) * 0.25
        out[:, ch] = noise * env + tone
    out = bp_filter_stereo(out, 650.0, 7200.0)
    return out * 0.48


def make_hat(rng: np.random.Generator, dur: float, decay: float, bright: float = 1.0) -> np.ndarray:
    length = int(dur * SR)
    t = np.arange(length, dtype=np.float64) / SR
    env = np.minimum(1.0, t / 0.0018) * np.exp(-t * decay)
    out = np.zeros((length, 2), dtype=np.float64)
    for ch in range(2):
        n = rng.uniform(-1.0, 1.0, length)
        # Subtle metallic shimmer ratios
        metal = (
            np.sin(2.0 * math.pi * 3420.0 * t)
            + np.sin(2.0 * math.pi * 5180.0 * t)
            + np.sin(2.0 * math.pi * 7620.0 * t)
        ) * 0.08 * bright
        out[:, ch] = (n * 0.92 + metal) * env
    return bp_filter_stereo(out, 4200.0, 14500.0)


def make_shaker(rng: np.random.Generator) -> np.ndarray:
    length = int(0.075 * SR)
    t = np.arange(length, dtype=np.float64) / SR
    env = np.sin(np.pi * t / (length / SR)) ** 1.6
    out = np.column_stack([
        rng.uniform(-1.0, 1.0, length) * env,
        rng.uniform(-1.0, 1.0, length) * env,
    ])
    return bp_filter_stereo(out, 5200.0, 12500.0) * 0.16


def build_drums_and_sidechain(rng: np.random.Generator) -> tuple[np.ndarray, np.ndarray]:
    drums = np.zeros((N, 2), dtype=np.float64)
    sidechain = np.ones(N, dtype=np.float64)
    kick = make_kick()
    clap = make_clap(rng)
    ch = make_hat(rng, 0.065, 62.0, 0.8)
    oh = make_hat(rng, 0.22, 16.0, 1.2)
    shaker = make_shaker(rng)

    # Precompute 1-beat sidechain ducking curve (smooth, punchy pumping!)
    beat_len = int(round(BEAT_S * SR))
    bt = np.arange(beat_len, dtype=np.float64) / SR
    sc_curve = 1.0 - 0.62 * np.exp(-bt * 9.8)
    sc_curve[:int(0.004 * SR)] = np.linspace(1.0, sc_curve[int(0.004 * SR)], int(0.004 * SR))

    for bar in range(BARS):
        is_fill = bar in (7, 15, 23, 31)
        has_clap = bar >= 4
        has_open_hat = bar >= 8
        for beat in range(4):
            pos = int(round((bar * 4 + beat) * BEAT_S * SR))
            # Kick: 4-on-the-floor (slight syncopation break on last beat of fill bars)
            if not (is_fill and beat == 3):
                add_stereo_wrapped(drums, pos, kick * 0.92)
                end = pos + beat_len
                if end <= N:
                    sidechain[pos:end] = np.minimum(sidechain[pos:end], sc_curve)
            elif bar == 31:
                # Double pickup kick into bar 1
                add_stereo_wrapped(drums, pos, kick * 0.72)
                add_stereo_wrapped(drums, pos + int(0.5 * BEAT_S * SR), kick * 0.84)

            if has_clap and beat in (1, 3):
                add_stereo_wrapped(drums, pos, clap * (0.95 if bar < 16 else 1.08))

            # Crisp offbeat open hat
            if has_open_hat:
                off = pos + int(round(0.5 * BEAT_S * SR))
                add_stereo_wrapped(drums, off, oh * 0.24)

        # 16th-note groove: closed hats & subtle swing shaker
        for s in range(16):
            swing_s = 0.012 * STEP_S if (s % 2 == 1) else 0.0
            pos = int(round((bar * 16 + s) * STEP_S * SR + swing_s * SR))
            if bar >= 2:
                accent = 0.16 if s % 4 == 2 else (0.10 if s % 2 == 0 else 0.12)
                add_stereo_wrapped(drums, pos, ch * accent)
            if bar >= 16 and s % 2 == 1:
                add_stereo_wrapped(drums, pos, shaker * (0.85 if s % 4 == 1 else 1.15))

        # Snare/clap pickup roll on turnaround bars
        if is_fill:
            for k in range(4):
                pos = int(round((bar * 16 + 12 + k) * STEP_S * SR))
                add_stereo_wrapped(drums, pos, clap * (0.45 + 0.16 * k))

    return drums, sidechain


def get_progression(bar: int) -> tuple[int, list[int]]:
    """Returns (bass_root_midi, chord_midi_notes) for each bar (32-bar A minor journey)."""
    sec_a = [
        (45, [57, 60, 64, 67, 71]),  # Am9
        (41, [53, 57, 60, 64, 69]),  # Fmaj7
        (48, [55, 60, 64, 67, 71]),  # Cmaj7
        (43, [55, 59, 62, 67, 69]),  # G6
    ]
    sec_b = [
        (50, [57, 62, 65, 69, 72]),  # Dm9
        (45, [57, 60, 64, 67, 72]),  # Am7
        (41, [53, 57, 60, 64, 69]),  # Fmaj7
        (40, [52, 57, 59, 62, 69]),  # E7sus4
    ]
    cycle = bar % 16
    if cycle < 8:
        return sec_a[(bar // 2) % 4]
    return sec_b[((bar - 8) // 2) % 4]


def build_bass(sidechain: np.ndarray) -> np.ndarray:
    bass = np.zeros((N, 2), dtype=np.float64)
    # Syncopated driving 16th-note groove pattern (velocity 0..1)
    pat = [0.9, 0.0, 0.72, 0.65, 0.0, 0.78, 0.92, 0.0, 0.85, 0.0, 0.72, 0.65, 0.0, 0.82, 0.70, 0.55]
    note_len = int(round(STEP_S * 1.18 * SR))
    t = np.arange(note_len, dtype=np.float64) / SR
    for bar in range(BARS):
        root, _ = get_progression(bar)
        energy = 0.72 if bar < 4 else (0.95 if bar < 16 else 1.05)
        for s in range(16):
            vel = pat[s]
            if vel <= 0.0:
                continue
            # Occasional octave pop for bounce
            note = root + (12 if s in (6, 13) and bar >= 4 else 0)
            hz = midi_hz(note)
            # Clean mono sub + wide warm detuned saw upper bass
            sub = np.sin(2.0 * math.pi * hz * t) * 0.78
            ph_l = np.cumsum(np.full(note_len, hz * 1.004)) / SR
            ph_r = np.cumsum(np.full(note_len, hz * 0.996)) / SR
            saw_l = band_limited_saw(ph_l, 8)
            saw_r = band_limited_saw(ph_r, 8)
            env = np.minimum(1.0, t / 0.006) * np.exp(-t * 10.5)
            # Pluck warmth via quick upper decay
            bright_env = np.exp(-t * 19.0)
            sig_l = (sub + saw_l * (0.28 + 0.34 * bright_env)) * env * vel * energy
            sig_r = (sub + saw_r * (0.28 + 0.34 * bright_env)) * env * vel * energy
            pos = int(round((bar * 16 + s) * STEP_S * SR))
            add_stereo_wrapped(bass, pos, np.column_stack([sig_l, sig_r]))

    bass = one_pole_lp_stereo(bass, 680.0)
    bass *= sidechain[:, None]
    return bass * 0.42


def build_chords(sidechain: np.ndarray) -> np.ndarray:
    chords = np.zeros((N, 2), dtype=np.float64)
    block_bars = 2
    block_len = int(round(block_bars * BAR_S * SR))
    t = np.arange(block_len, dtype=np.float64) / SR
    fade_env = np.minimum(1.0, t / 0.14) * np.minimum(1.0, (block_bars * BAR_S - t) / 0.18)

    for b0 in range(0, BARS, block_bars):
        _, notes = get_progression(b0)
        pad_l = np.zeros(block_len, dtype=np.float64)
        pad_r = np.zeros(block_len, dtype=np.float64)
        for idx, n in enumerate(notes):
            hz = midi_hz(n)
            detune = 0.0035 + 0.001 * (idx % 3)
            ph1 = (hz * (1.0 - detune)) * t
            ph2 = (hz * (1.0 + detune)) * t
            s1 = band_limited_saw(ph1, 6)
            s2 = band_limited_saw(ph2, 6)
            pan = 0.32 + 0.36 * (idx / max(1, len(notes) - 1))
            pad_l += (s1 * (1.0 - pan) + s2 * pan * 0.6) * 0.18
            pad_r += (s2 * pan + s1 * (1.0 - pan) * 0.6) * 0.18
        swell = 0.72 if b0 < 8 else (0.95 if b0 < 16 else 1.08)
        # Subtle breathing shimmer
        trem = 0.90 + 0.10 * np.sin(2.0 * math.pi * (t / BAR_S))
        clip = np.column_stack([pad_l, pad_r]) * (fade_env * trem * swell)[:, None]
        pos = int(round(b0 * BAR_S * SR))
        add_stereo_wrapped(chords, pos, clip)

    chords = bp_filter_stereo(chords, 180.0, 2200.0)
    chords = circular_room_reverb(chords, 0.28)
    # Soft sidechain pulse gives classic electro-house breath
    sc_pad = 0.45 + 0.55 * sidechain
    chords *= sc_pad[:, None]
    return chords * 0.34


def build_arp_lead(sidechain: np.ndarray) -> np.ndarray:
    arp = np.zeros((N, 2), dtype=np.float64)
    note_len = int(round(STEP_S * 1.45 * SR))
    t = np.arange(note_len, dtype=np.float64) / SR
    env_base = np.minimum(1.0, t / 0.005) * np.exp(-t * 11.5)

    # Arpeggio index pattern across chord tones (memorable catchy motif!)
    motif_a = [0, 2, 3, 4, 3, 2, 1, 3, 0, 2, 4, 3, 2, 4, 3, 1]
    motif_b = [4, 3, 2, 4, 3, 1, 2, 0, 3, 4, 2, 3, 4, 2, 1, 2]

    for bar in range(BARS):
        if bar < 8:
            # Gentle sparse teaser on bars 4..7
            if bar < 4:
                continue
            step_mask = [0, 6, 10, 14]
            level = 0.45
        elif bar < 16:
            step_mask = [0, 2, 3, 6, 8, 10, 11, 14]
            level = 0.80
        else:
            # Full energetic drive on bars 16..31
            step_mask = [0, 2, 3, 4, 6, 8, 10, 11, 12, 14, 15]
            level = 0.96

        _, chord = get_progression(bar)
        motif = motif_a if (bar % 16) < 8 else motif_b
        for s in step_mask:
            tone = chord[motif[s] % len(chord)] + (12 if bar >= 16 and s in (4, 11, 15) else 0)
            hz = midi_hz(tone)
            # Silky FM-flavored pluck lead
            mod = np.sin(2.0 * math.pi * hz * 2.0 * t) * np.exp(-t * 22.0) * 0.45
            tone_sig = np.sin(2.0 * math.pi * hz * t + mod) + 0.25 * np.sin(2.0 * math.pi * hz * 2.0 * t)
            vel = 1.0 if s % 4 == 0 else (0.85 if s % 2 == 0 else 0.72)
            sig = tone_sig * env_base * vel * level
            pan = 0.35 + 0.30 * math.sin(s * 0.8)
            pos = int(round((bar * 16 + s) * STEP_S * SR))
            add_stereo_wrapped(arp, pos, np.column_stack([sig * (1.0 - pan), sig * pan]))

    arp = bp_filter_stereo(arp, 420.0, 6400.0)
    arp = circular_ping_pong_delay(arp, BEAT_S * 0.75, 0.42, 0.42)
    arp = circular_room_reverb(arp, 0.22)
    arp *= (0.68 + 0.32 * sidechain)[:, None]
    return arp * 0.36


def build_fx_risers(rng: np.random.Generator) -> np.ndarray:
    fx = np.zeros((N, 2), dtype=np.float64)

    # Smooth airy crash / downlifter on bar 1 and bar 17
    down_len = int(round(2.4 * SR))
    td = np.arange(down_len, dtype=np.float64) / SR
    for bar in (0, 16):
        n = np.column_stack([rng.uniform(-1.0, 1.0, down_len), rng.uniform(-1.0, 1.0, down_len)])
        env = np.minimum(1.0, td / 0.03) * np.exp(-td * 1.65)
        clip = bp_filter_stereo(n * env[:, None], 900.0, 9500.0) * 0.22
        add_stereo_wrapped(fx, int(round(bar * BAR_S * SR)), clip)

    # Subtle filtered noise riser leading into bars 9, 17, and 1 (bar 32 -> 1 loop!)
    rise_len = int(round(2.0 * BAR_S * SR))
    tr = np.arange(rise_len, dtype=np.float64) / (rise_len - 1)
    for target_bar in (8, 16, 32):
        n = np.column_stack([rng.uniform(-1.0, 1.0, rise_len), rng.uniform(-1.0, 1.0, rise_len)])
        # Progressive energy swell + soft pitch-rising shimmer tone
        env = (tr ** 2.4) * np.minimum(1.0, (1.0 - tr) / 0.025)
        f_sweep = 260.0 + 1800.0 * (tr ** 2.0)
        ph = np.cumsum(f_sweep) / SR
        shimmer = np.sin(2.0 * math.pi * ph) * 0.14
        clip = bp_filter_stereo(n * env[:, None], 600.0, 8200.0) * 0.18 + np.column_stack([shimmer * env, shimmer * env])
        start = int(round(target_bar * BAR_S * SR)) - rise_len
        add_stereo_wrapped(fx, start, clip)

    return circular_room_reverb(fx, 0.26)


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
    rng = np.random.default_rng(20261223)
    print(f"Synthesizing {BARS}-bar loop @ {BPM:.0f} BPM ({LOOP_S:.4f}s, {N} samples)...")

    drums, sidechain = build_drums_and_sidechain(rng)
    bass = build_bass(sidechain)
    chords = build_chords(sidechain)
    arp = build_arp_lead(sidechain)
    fx = build_fx_risers(rng)

    raw_mix = drums + bass + chords + arp + fx

    # Master glue: gentle soft saturation + true peak normalization to -1.0 dBFS
    sat = np.tanh(raw_mix * 1.12) / np.tanh(1.12)
    peak = float(np.max(np.abs(sat)))
    scale = (0.89 / peak) if peak > 1e-6 else 1.0
    master = sat * scale

    # Gentle 4 ms circular micro-crossfade across sample boundary guarantees zero click on both channels
    xfade = 176
    ramp = 0.5 * (1.0 - np.cos(np.linspace(0.0, math.pi, xfade)))
    seam_avg = (master[0] + master[-1]) * 0.5
    master[:xfade] = master[:xfade] * ramp[:, None] + seam_avg * (1.0 - ramp[:, None])
    master[-xfade:] = master[-xfade:] * ramp[::-1, None] + seam_avg * (1.0 - ramp[::-1, None])

    seam_l = abs(float(master[0, 0] - master[-1, 0]))
    seam_r = abs(float(master[0, 1] - master[-1, 1]))
    rms_db = 20.0 * math.log10(float(np.sqrt(np.mean(master ** 2))) + 1e-9)
    print(f"Master RMS: {rms_db:.2f} dBFS | Seam delta L/R: {seam_l:.5f} / {seam_r:.5f}")

    # Save master WAV + 5 stems for Ardour editing (in git-ignored output/)
    ARDOUR_DIR.mkdir(parents=True, exist_ok=True)
    master_wav = ARDOUR_DIR / "drive_bgm_125bpm_32bars.wav"
    write_wav_stereo(master_wav, master)
    write_wav_stereo(ARDOUR_DIR / "01_drums.wav", drums * scale)
    write_wav_stereo(ARDOUR_DIR / "02_bass.wav", bass * scale)
    write_wav_stereo(ARDOUR_DIR / "03_chords.wav", chords * scale)
    write_wav_stereo(ARDOUR_DIR / "04_arp_lead.wav", arp * scale)
    write_wav_stereo(ARDOUR_DIR / "05_fx_risers.wav", fx * scale)
    (ARDOUR_DIR / "README_ARDOUR.txt").write_text(
        "Drive BGM Stems for Ardour\n"
        "==========================\n"
        f"Tempo: {BPM:.0f} BPM | Time signature: 4/4 | Length: {BARS} bars ({LOOP_S:.4f} s)\n"
        "Key: A minor\n"
        "Format: 44.1 kHz, 16-bit PCM stereo WAV (seamless circular loop)\n\n"
        "Import into Ardour:\n"
        "1. Create a session at 44.1 kHz and set Tempo to 125 BPM (4/4).\n"
        "2. Drag 01_drums.wav .. 05_fx_risers.wav onto separate stereo tracks at 01|01|0000.\n"
        "3. Set Loop Range from 01|01|0000 to 33|01|0000 for seamless playback.\n"
        "4. Export final loop as OGG Vorbis (keep < 3 MB) to:\n"
        "   apps/russia/game_godot/drive_sfx/drive_bgm.ogg\n",
        encoding="utf-8",
    )

    # Encode lean, high-quality OGG Vorbis loop strictly < 3 MB
    OUT_OGG.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        [
            "ffmpeg", "-y", "-v", "error",
            "-i", str(master_wav),
            "-c:a", "libvorbis", "-q:a", "5",
            str(OUT_OGG),
        ],
        check=True,
    )
    size_bytes = OUT_OGG.stat().st_size
    size_mb = size_bytes / (1024.0 * 1024.0)
    print(f"Encoded {OUT_OGG} -> {size_bytes:,} bytes ({size_mb:.2f} MB)")
    if size_bytes >= 3 * 1024 * 1024:
        raise RuntimeError(f"drive_bgm.ogg exceeded 3 MB limit: {size_mb:.2f} MB")


if __name__ == "__main__":
    main()
