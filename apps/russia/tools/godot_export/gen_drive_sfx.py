#!/usr/bin/env python3
"""Rebuild the legacy Drive SFX demo in Ardour 9. Game recordings are in drive_sfx/SOURCES.md.

Workflow:
  1. Synthesize 29 warm, tactile, non-fatiguing 44.1 kHz stereo raw SFX WAVs
     (notably: cozy wooden kalimba/marimba pluck for `star.wav` coin pickup,
     zero harsh high-frequency sine beeps across the whole pack!).
  2. Build a real Ardour 9 session (`output/drive_sfx_ardour/DriveSFX/DriveSFX.ardour`)
     using `ardour9-lua` with built-in LV2 Master Chain:
       - ACE EQ (urn:ardour:a-eq): +1 dB warmth @ 120 Hz, -4.5 dB cut @ 3.2 kHz, -2.5 dB shelf @ 9.5 kHz
       - ACE Compressor (stereo) (urn:ardour:a-comp#stereo): gentle glue (2.5:1, -12 dB thr)
       - ACE Reverb (urn:ardour:a-reverb): subtle natural room (blend 0.14, roomsz 0.28)
  3. Populate `<Sources>`, `<Regions>`, `<Playlist>`, and `<Locations>` (`IsSessionRange`
     + per-SFX markers) with Ardour 9 superclock ticks (`a<samples * 6400>`).
  4. Render the entire timeline through Ardour 9's real engine via `ardour9-export`.
  5. Verify every slot has real rendered audio, slice cleanly with smooth fades,
     normalize to calm headroom, downsample to 22050 Hz 16-bit mono WAV, and save
     to `output/drive_sfx_ardour/legacy/<name>.wav`.

Existing app-shared files (`streak.wav`, `swipe.wav`, `message.wav`) are NOT touched.
"""
from __future__ import annotations

import math
import re
import shutil
import subprocess
import uuid
import wave
from pathlib import Path

import numpy as np

SR_RAW = 44100
SR_OUT = 22050
SUPERCLOCK_PER_SAMPLE = 282_240_000 // SR_RAW  # exactly 6400 ticks/sample @ 44.1 kHz
SLOT_S = 1.60
SLOT_SAMPLES = int(round(SLOT_S * SR_RAW))
TAIL_S = 0.18
TAU = math.tau

ROOT = Path(__file__).resolve().parents[2]
ARDOUR_ROOT = ROOT / "output" / "drive_sfx_ardour"
OUT_DIR = ARDOUR_ROOT / "legacy"
SESSION_NAME = "DriveSFX"
SESSION_DIR = ARDOUR_ROOT / SESSION_NAME
AUDIOFILES_DIR = SESSION_DIR / "interchange" / SESSION_NAME / "audiofiles"


# --- DSP helpers (44.1 kHz stereo numpy) ---

def lp_fft(x: np.ndarray, cutoff_hz: float, order: int = 2) -> np.ndarray:
    cutoff_hz = max(40.0, min(cutoff_hz, SR_RAW * 0.46))
    freqs = np.fft.rfftfreq(x.shape[0], d=1.0 / SR_RAW)
    h = 1.0 / (1.0 + (freqs / cutoff_hz) ** order)
    out = np.empty_like(x)
    for ch in range(2):
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch]) * h, n=x.shape[0])
    return out


def bp_fft(x: np.ndarray, lo_hz: float, hi_hz: float) -> np.ndarray:
    freqs = np.fft.rfftfreq(x.shape[0], d=1.0 / SR_RAW)
    h_lp = 1.0 / (1.0 + (freqs / max(60.0, hi_hz)) ** 4)
    h_hp = 1.0 - 1.0 / (1.0 + (freqs / max(25.0, lo_hz)) ** 4)
    h = h_lp * h_hp
    out = np.empty_like(x)
    for ch in range(2):
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch]) * h, n=x.shape[0])
    return out


def mono_to_stereo(m: np.ndarray, pan: float = 0.5) -> np.ndarray:
    g_l = math.cos(pan * math.pi * 0.5) * math.sqrt(2.0)
    g_r = math.sin(pan * math.pi * 0.5) * math.sqrt(2.0)
    return np.column_stack([m * g_l, m * g_r])


def smooth_ar(t: np.ndarray, dur: float, attack: float, release: float) -> np.ndarray:
    return np.clip(t / max(1e-4, attack), 0.0, 1.0) * np.clip((dur - t) / max(1e-4, release), 0.0, 1.0)


def wood_pluck(t: np.ndarray, start: float, dur: float, freq: float, decay: float = 28.0, warmth: float = 0.14) -> np.ndarray:
    """Cozy wooden kalimba/marimba pluck — warm fundamental, damped mallet transient, zero shrillness."""
    age = t - start
    mask = (age >= 0.0) & (age <= dur)
    a = np.maximum(0.0, age)
    env = np.minimum(1.0, a / 0.004) * np.exp(-a * decay) * np.clip((dur - a) / 0.014, 0.0, 1.0)
    body = np.sin(TAU * freq * a) * 0.90 + np.sin(TAU * freq * 2.0 * a) * warmth * np.exp(-a * (decay * 1.9))
    # Subtle woody 4th-mode tap decays within ~12ms
    mallet = np.sin(TAU * min(1950.0, freq * 3.98) * a) * 0.06 * np.exp(-a * 140.0)
    return np.where(mask, (body + mallet) * env, 0.0)


def felt_note(t: np.ndarray, start: float, dur: float, freq: float, decay: float = 6.2, h2: float = 0.18) -> np.ndarray:
    """Warm felt-piano / mellow Rhodes note — zero biting upper partials."""
    age = t - start
    mask = (age >= 0.0) & (age <= dur)
    a = np.maximum(0.0, age)
    env = np.minimum(1.0, a / 0.008) * np.exp(-a * decay) * np.clip((dur - a) / 0.025, 0.0, 1.0)
    mod = np.sin(TAU * freq * 2.0 * a) * np.exp(-a * 28.0) * 0.16
    sig = np.sin(TAU * freq * a + mod) * 0.86 + np.sin(TAU * freq * 2.0 * a) * h2 * np.exp(-a * 11.0)
    return np.where(mask, sig * env, 0.0)


def make_swept_noise(rng: np.random.Generator, t: np.ndarray, f_start: float, f_end: float, bw: float, env: np.ndarray, stereo_pan_sweep: bool = False) -> np.ndarray:
    """Smooth time-varying filtered noise using overlapping STFT-style bands."""
    n = t.shape[0]
    u = t / max(1e-6, t[-1])
    out = np.zeros((n, 2), dtype=np.float64)
    # 3 overlapping frequency-morph bands keep sound velvety & phase-clean
    raw = rng.normal(0.0, 0.5, (n, 2))
    f_mid = math.sqrt(max(40.0, f_start * f_end))
    b1 = bp_fft(raw, max(40.0, f_start / bw), min(SR_RAW * 0.44, f_start * bw))
    b2 = bp_fft(raw, max(40.0, f_mid / bw), min(SR_RAW * 0.44, f_mid * bw))
    b3 = bp_fft(raw, max(40.0, f_end / bw), min(SR_RAW * 0.44, f_end * bw))
    w1 = np.clip(1.0 - 2.0 * u, 0.0, 1.0)
    w2 = 1.0 - np.abs(2.0 * u - 1.0)
    w3 = np.clip(2.0 * u - 1.0, 0.0, 1.0)
    sig = b1 * w1[:, None] + b2 * w2[:, None] + b3 * w3[:, None]
    if stereo_pan_sweep:
        pan = 0.20 + 0.60 * u
        out[:, 0] = sig[:, 0] * (1.0 - pan) * env * 1.4
        out[:, 1] = sig[:, 1] * pan * env * 1.4
    else:
        out = sig * env[:, None]
    return out


# --- All 29 warm redesigned SFX definitions ---
# Returns list of (filename, dur_s, target_peak, stereo_44k_array)

def synthesize_all_sfx() -> list[tuple[str, float, float, np.ndarray]]:
    rng = np.random.default_rng(20261228)
    specs: list[tuple[str, float, float, np.ndarray]] = []

    def add(name: str, dur: float, peak: float, fn) -> None:
        n = int(round(dur * SR_RAW))
        t = np.arange(n, dtype=np.float64) / SR_RAW
        u = t / max(1e-6, dur)
        arr = fn(t, u, dur)
        if arr.ndim == 1:
            arr = mono_to_stereo(arr)
        # Pre-normalize raw source gently to -4 dBFS so Ardour compressor sees consistent level
        mx = float(np.max(np.abs(arr)))
        if mx > 1e-6:
            arr = arr * (0.63 / mx)
        specs.append((name, dur, peak, arr))

    # 1. star.wav (COIN PICKUP) — Cozy short wooden kalimba/marimba pluck! Zero shrillness!
    def s_star(t, u, d):
        m = wood_pluck(t, 0.0, d, 523.25, decay=34.0, warmth=0.11)  # C5 warm wood
        soft_fifth = wood_pluck(t, 0.012, d - 0.012, 783.99, decay=42.0, warmth=0.06) * 0.24
        return m + soft_fifth
    add("star.wav", 0.13, 0.48, s_star)

    # 2. drive_swipe.wav — Soft silky cloth/air brush
    def s_swipe(t, u, d):
        e = np.sin(u * math.pi) ** 1.25
        air = make_swept_noise(rng, t, 320.0, 780.0, 1.55, e)
        hum = np.sin(TAU * np.cumsum(160.0 + 130.0 * u) / SR_RAW) * e * 0.12
        return air + mono_to_stereo(hum)
    add("drive_swipe.wav", 0.14, 0.50, s_swipe)

    # 3. near_miss.wav — Warm stereo Doppler air swoosh
    def s_near(t, u, d):
        e = np.sin(u * math.pi) ** 0.9
        return make_swept_noise(rng, t, 980.0, 220.0, 1.5, e, stereo_pan_sweep=True)
    add("near_miss.wav", 0.28, 0.60, s_near)

    # 4. turbo.wav — Deep warm jet/intake whoosh + sub rise
    def s_turbo(t, u, d):
        e = np.clip(t / 0.03, 0.0, 1.0) * (1.0 - u ** 1.7)
        air = make_swept_noise(rng, t, 380.0, 2100.0, 1.65, e)
        sub = np.sin(TAU * np.cumsum(62.0 + 75.0 * (u ** 0.8)) / SR_RAW) * e * 0.42
        return air + mono_to_stereo(sub)
    add("turbo.wav", 0.56, 0.72, s_turbo)

    # 5. turbo_ready.wav — Warm Rhodes 3-note uplift (E4-B4-E5)
    def s_tready(t, u, d):
        return (
            felt_note(t, 0.0, 0.26, 329.63, 6.2) * 0.72
            + felt_note(t, 0.07, 0.30, 493.88, 5.8) * 0.78
            + felt_note(t, 0.14, 0.36, 659.25, 5.5) * 0.86
        )
    add("turbo_ready.wav", 0.48, 0.60, s_tready)

    # 6. brake.wav — Soft damped tire hush
    def s_brake(t, u, d):
        e = np.clip(t / 0.02, 0.0, 1.0) * ((1.0 - u) ** 1.4)
        air = make_swept_noise(rng, t, 900.0, 420.0, 1.45, e)
        low = np.sin(TAU * np.cumsum(140.0 - 55.0 * u) / SR_RAW) * e * 0.12
        return air + mono_to_stereo(low)
    add("brake.wav", 0.22, 0.48, s_brake)

    # 7. jump.wav — Soft springy suspension launch
    def s_jump(t, u, d):
        ph = np.cumsum(135.0 + 230.0 * (u ** 0.75)) / SR_RAW
        e = np.clip(t / 0.012, 0.0, 1.0) * np.exp(-3.6 * u)
        return (np.sin(TAU * ph) * 0.85 + np.sin(TAU * ph * 2.0) * 0.18) * e
    add("jump.wav", 0.28, 0.60, s_jump)

    # 8. stunt.wav — Warm Rhodes chord shimmer (C4-G4-D5)
    def s_stunt(t, u, d):
        return (
            felt_note(t, 0.0, 0.36, 261.63, 4.8) * 0.70
            + felt_note(t, 0.06, 0.38, 392.00, 4.6) * 0.78
            + felt_note(t, 0.12, 0.42, 587.33, 4.4) * 0.84
        )
    add("stunt.wav", 0.50, 0.64, s_stunt)

    # 9. stunt_land.wav — Deep soft suspension thud + subtle marimba accent
    def s_land(t, u, d):
        thud = np.sin(TAU * np.cumsum(115.0 * np.exp(-4.5 * u) + 38.0) / SR_RAW) * np.exp(-6.5 * u)
        dirt = lp_fft(rng.normal(0.0, 0.5, (t.shape[0], 2)), 360.0) * np.exp(-10.0 * u)[:, None] * 0.55
        acc = wood_pluck(t, 0.025, 0.24, 523.25, decay=18.0, warmth=0.10) * 0.36
        return mono_to_stereo(thud + acc) + dirt
    add("stunt_land.wav", 0.38, 0.74, s_land)

    # 10. crash.wav — Deep punchy low-end thump + warm low-passed crunch
    def s_crash(t, u, d):
        e = np.clip(t / 0.005, 0.0, 1.0)
        sub = np.sin(TAU * np.cumsum(135.0 * np.exp(-5.2 * u) + 32.0) / SR_RAW) * np.exp(-6.0 * u)
        crunch = lp_fft(rng.normal(0.0, 0.7, (t.shape[0], 2)), 1100.0) * np.exp(-5.5 * u)[:, None]
        return (mono_to_stereo(sub * 0.95) + crunch * 0.85) * e[:, None]
    add("crash.wav", 0.44, 0.78, s_crash)

    # 11. smash.wav — Tight punchy ram impact + warm crunch
    def s_smash(t, u, d):
        e = np.clip(t / 0.004, 0.0, 1.0)
        sub = np.sin(TAU * np.cumsum(155.0 * np.exp(-5.0 * u) + 42.0) / SR_RAW) * np.exp(-5.6 * u)
        debris = bp_fft(rng.normal(0.0, 0.65, (t.shape[0], 2)), 140.0, 1450.0) * np.exp(-6.2 * u)[:, None]
        return (mono_to_stereo(sub * 0.9) + debris * 0.82) * e[:, None]
    add("smash.wav", 0.36, 0.76, s_smash)

    # 12. roadblock_bump.wav — Dull solid wooden/metal knock
    def s_rb(t, u, d):
        knock = np.sin(TAU * np.cumsum(115.0 * np.exp(-5.8 * u) + 42.0) / SR_RAW) * np.exp(-7.2 * u)
        body = bp_fft(rng.normal(0.0, 0.6, (t.shape[0], 2)), 180.0, 720.0) * np.exp(-8.5 * u)[:, None]
        return mono_to_stereo(knock * 0.95) + body * 0.75
    add("roadblock_bump.wav", 0.30, 0.74, s_rb)

    # 13. shield_on.wav — Warm mellow harmonic bloom (G3-D4-G4)
    def s_shon(t, u, d):
        return (
            felt_note(t, 0.0, 0.38, 196.00, 4.6) * 0.68
            + felt_note(t, 0.05, 0.40, 293.66, 4.4) * 0.76
            + felt_note(t, 0.10, 0.42, 392.00, 4.2) * 0.68
        )
    add("shield_on.wav", 0.48, 0.58, s_shon)

    # 14. shield_break.wav — Soft muted descending chime + damped glass
    def s_shbr(t, u, d):
        sw = np.sin(TAU * np.cumsum(680.0 * np.exp(-3.4 * u) + 160.0) / SR_RAW) * np.exp(-4.6 * u) * 0.48
        shard = bp_fft(rng.normal(0.0, 0.5, (t.shape[0], 2)), 1100.0, 4200.0) * np.exp(-6.5 * u)[:, None] * 0.62
        ch = wood_pluck(t, 0.0, 0.24, 987.77, decay=18.0, warmth=0.08) * 0.36
        return mono_to_stereo(sw + ch) + shard
    add("shield_break.wav", 0.34, 0.66, s_shbr)

    # 15. blowout.wav — Deep tire pop + damped air hiss
    def s_bo(t, u, d):
        pop = np.sin(TAU * np.cumsum(155.0 * np.exp(-7.5 * u) + 32.0) / SR_RAW) * np.exp(-10.5 * u) * 1.05
        hiss = bp_fft(rng.normal(0.0, 0.5, (t.shape[0], 2)), 650.0, 3200.0) * np.exp(-4.2 * u)[:, None] * 0.70
        return mono_to_stereo(pop) + hiss
    add("blowout.wav", 0.46, 0.76, s_bo)

    # 16. glitch.wav — Soft low-mid warm tape stutter (< 800 Hz)
    def s_glitch(t, u, d):
        freqs = [392.0, 261.6, 440.0, 220.0, 329.6, 196.0]
        idx = np.clip((u * len(freqs)).astype(int), 0, len(freqs) - 1)
        f = np.array([freqs[i] for i in idx])
        ph = np.cumsum(f) / SR_RAW
        e = np.clip(((u * len(freqs)) % 1.0) / 0.16, 0.0, 1.0) * (1.0 - 0.65 * u)
        return lp_fft(mono_to_stereo((np.sin(TAU * ph) * 0.78 + np.sin(TAU * ph * 1.5) * 0.22) * e), 900.0)
    add("glitch.wav", 0.32, 0.54, s_glitch)

    # 17. thunder.wav — Deep rolling cinema sub-rumble (LP < 260 Hz)
    def s_thunder(t, u, d):
        swell = np.sin(np.clip(t / 0.16, 0.0, 1.0) * math.pi * 0.5) * np.exp(-1.9 * u)
        mod = 0.72 + 0.28 * np.sin(t * 9.5 + np.sin(t * 3.1))
        noise = lp_fft(rng.normal(0.0, 0.9, (t.shape[0], 2)), 250.0, order=4) * (swell * mod)[:, None]
        sub = np.sin(TAU * np.cumsum(50.0 - 18.0 * u) / SR_RAW) * swell * 0.38
        return noise * 1.45 + mono_to_stereo(sub)
    add("thunder.wav", 1.15, 0.74, s_thunder)

    # 18. siren_chirp.wav — Muffled distant soft dual-tone chirp
    def s_siren(t, u, d):
        f = 540.0 + 180.0 * (0.5 + 0.5 * np.sin(TAU * 2.1 * t - math.pi * 0.5))
        ph = np.cumsum(f) / SR_RAW
        e = smooth_ar(t, d, 0.04, 0.14)
        return lp_fft(mono_to_stereo(np.sin(TAU * ph) * e), 1150.0)
    add("siren_chirp.wav", 0.48, 0.48, s_siren)

    # 19. camera_flash.wav — Crisp realistic mechanical shutter double-click
    def s_cam_flash(t, u, d):
        c1 = bp_fft(rng.normal(0.0, 0.7, (t.shape[0], 2)), 650.0, 3800.0) * np.exp(-48.0 * t)[:, None]
        a2 = np.maximum(0.0, t - 0.055)
        c2 = np.where(t >= 0.055, np.exp(-52.0 * a2), 0.0)[:, None] * bp_fft(rng.normal(0.0, 0.6, (t.shape[0], 2)), 520.0, 3000.0)
        return c1 * 0.95 + c2 * 0.85
    add("camera_flash.wav", 0.16, 0.58, s_cam_flash)

    # 20. camera_ok.wav — Warm 2-note marimba confirmation (G4 -> C5)
    def s_cam_ok(t, u, d):
        return wood_pluck(t, 0.0, 0.16, 392.00, 18.0, 0.14) * 0.80 + wood_pluck(t, 0.06, 0.22, 523.25, 16.0, 0.12) * 0.90
    add("camera_ok.wav", 0.26, 0.54, s_cam_ok)

    # 21. correct.wav — Warm felt-piano major triad (C4-E4-G4)
    def s_correct(t, u, d):
        return (
            felt_note(t, 0.0, 0.28, 261.63, 5.8) * 0.74
            + felt_note(t, 0.065, 0.32, 329.63, 5.5) * 0.80
            + felt_note(t, 0.13, 0.36, 392.00, 5.0) * 0.88
        )
    add("correct.wav", 0.44, 0.60, s_correct)

    # 22. wrong.wav — Soft muted low wooden double-knock (B2 -> G2)
    def s_wrong(t, u, d):
        return wood_pluck(t, 0.0, 0.18, 123.47, 14.0, 0.22) * 0.88 + wood_pluck(t, 0.12, 0.22, 98.00, 12.0, 0.20) * 0.96
    add("wrong.wav", 0.34, 0.58, s_wrong)

    # 23. evolve.wav — Warm mellow harp/Rhodes 4-note ascend
    def s_evolve(t, u, d):
        return (
            felt_note(t, 0.0, 0.28, 261.63, 5.2) * 0.68
            + felt_note(t, 0.065, 0.32, 329.63, 5.0) * 0.74
            + felt_note(t, 0.13, 0.36, 392.00, 4.6) * 0.82
            + felt_note(t, 0.195, 0.42, 523.25, 4.2) * 0.92
        )
    add("evolve.wav", 0.58, 0.64, s_evolve)

    # 24. portal.wav — Lush neon synthwave swell + sub-drop for Vice City!
    def s_portal(t, u, d):
        e = smooth_ar(t, d, 0.09, 0.36)
        notes = [146.83, 220.00, 261.63, 349.23]  # Dm7 lush sunset chord
        chord = np.zeros_like(t)
        for f in notes:
            chord += (np.sin(TAU * f * t) + 0.18 * np.sin(TAU * f * 2.0 * t)) / len(notes)
        sub_drop = np.sin(TAU * np.cumsum(92.0 * np.exp(-3.2 * u) + 34.0) / SR_RAW) * np.exp(-2.8 * u) * 0.52
        return mono_to_stereo(chord * e * 0.85 + sub_drop)
    add("portal.wav", 0.78, 0.68, s_portal)

    # 25. splash.wav — Warm realistic low-mid water splash
    def s_splash(t, u, d):
        e = np.clip(t / 0.015, 0.0, 1.0) * np.exp(-4.0 * u)
        return make_swept_noise(rng, t, 1450.0, 520.0, 1.65, e)
    add("splash.wav", 0.30, 0.56, s_splash)

    # 26. heart.wav — Warm soft harp/marimba interval (F4 -> C5)
    def s_heart(t, u, d):
        return wood_pluck(t, 0.0, 0.20, 349.23, 12.0, 0.12) * 0.78 + wood_pluck(t, 0.075, 0.26, 523.25, 10.0, 0.10) * 0.88
    add("heart.wav", 0.32, 0.54, s_heart)

    # 27. tick.wav — Crisp soft wooden clock/woodblock tap
    def s_tick(t, u, d):
        return wood_pluck(t, 0.0, d, 620.0, decay=48.0, warmth=0.08)
    add("tick.wav", 0.068, 0.44, s_tick)

    # 28. mission_done.wav — Warm Rhodes 3-note chime (D4-F#4-A4)
    def s_mission(t, u, d):
        return (
            felt_note(t, 0.0, 0.30, 293.66, 5.2) * 0.74
            + felt_note(t, 0.075, 0.34, 369.99, 4.8) * 0.80
            + felt_note(t, 0.15, 0.40, 440.00, 4.4) * 0.88
        )
    add("mission_done.wav", 0.50, 0.62, s_mission)

    # 29. rank_up.wav — Rich warm felt-piano + gentle pad fanfare
    def s_rank(t, u, d):
        return (
            felt_note(t, 0.0, 0.42, 261.63, 4.0) * 0.68
            + felt_note(t, 0.08, 0.44, 329.63, 3.8) * 0.72
            + felt_note(t, 0.16, 0.48, 392.00, 3.6) * 0.80
            + felt_note(t, 0.24, 0.60, 523.25, 3.2) * 0.94
        )
    add("rank_up.wav", 0.82, 0.68, s_rank)

    return specs


def write_wav_stereo_44k(path: Path, data: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = (np.clip(data, -0.999, 0.999) * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR_RAW)
        wf.writeframes(pcm.tobytes())


def write_wav_mono_22k(path: Path, mono_44k: np.ndarray, peak: float) -> None:
    # Simple clean 2:1 anti-aliased decimation (box+lowpass via FFT)
    n = mono_44k.shape[0]
    freqs = np.fft.rfftfreq(n, d=1.0 / SR_RAW)
    h = 1.0 / (1.0 + (freqs / 9800.0) ** 4)
    filt = np.fft.irfft(np.fft.rfft(mono_44k) * h, n=n)
    m22 = filt[::2].copy()
    # Gentle 2 ms fade-in / 16 ms fade-out
    fi = min(m22.shape[0], int(0.002 * SR_OUT))
    fo = min(m22.shape[0], int(0.016 * SR_OUT))
    if fi > 1:
        m22[:fi] *= np.linspace(0.0, 1.0, fi)
    if fo > 1:
        m22[-fo:] *= np.linspace(1.0, 0.0, fo)
    mx = float(np.max(np.abs(m22)))
    if mx > 1e-6:
        m22 *= peak / mx
    pcm = (np.clip(m22, -0.999, 0.999) * 32767.0).astype("<i2")
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR_OUT)
        wf.writeframes(pcm.tobytes())


def build_and_export_via_ardour(specs: list[tuple[str, float, float, np.ndarray]]) -> Path:
    if SESSION_DIR.exists():
        shutil.rmtree(SESSION_DIR)
    AUDIOFILES_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Write raw 44.1 kHz stereo source files into the Ardour session audiofiles dir
    raw_info: list[tuple[str, str, int, int]] = []  # (name, wav_filename, length_samples, start_sample)
    for idx, (name, _dur, _peak, arr) in enumerate(specs):
        raw_name = f"raw_{idx:02d}_{name}"
        write_wav_stereo_44k(AUDIOFILES_DIR / raw_name, arr)
        raw_info.append((name, raw_name, arr.shape[0], idx * SLOT_SAMPLES))

    # 2. Use ardour9-lua to create the genuine Ardour 9 session + LV2 Master Bus chain
    lua_script = f"""
create_session("{SESSION_DIR.as_posix()}", "{SESSION_NAME}", {SR_RAW})
local master = Session:master_out()
local p_eq = ARDOUR.LuaAPI.new_plugin(Session, "urn:ardour:a-eq", ARDOUR.PluginType.LV2, "")
local p_cmp = ARDOUR.LuaAPI.new_plugin(Session, "urn:ardour:a-comp#stereo", ARDOUR.PluginType.LV2, "")
local p_rev = ARDOUR.LuaAPI.new_plugin(Session, "urn:ardour:a-reverb", ARDOUR.PluginType.LV2, "")
assert(not p_eq:isnil(), "ACE EQ missing")
assert(not p_cmp:isnil(), "ACE Comp missing")
assert(not p_rev:isnil(), "ACE Reverb missing")
master:add_processor_by_index(p_eq, 0, nil, true)
master:add_processor_by_index(p_cmp, 1, nil, true)
master:add_processor_by_index(p_rev, 2, nil, true)

-- ACE EQ (mobile-friendly anti-fatigue voicing):
-- 0=freql 1=gl | 8=freq3 9=g3 10=bw3 | 14=freqh 15=gh
ARDOUR.LuaAPI.set_processor_param(p_eq, 0, 120.0)
ARDOUR.LuaAPI.set_processor_param(p_eq, 1, 1.0)
ARDOUR.LuaAPI.set_processor_param(p_eq, 8, 3200.0)
ARDOUR.LuaAPI.set_processor_param(p_eq, 9, -4.5)
ARDOUR.LuaAPI.set_processor_param(p_eq, 10, 1.4)
ARDOUR.LuaAPI.set_processor_param(p_eq, 14, 9500.0)
ARDOUR.LuaAPI.set_processor_param(p_eq, 15, -2.5)

-- ACE Compressor (stereo): gentle studio glue (att=8ms, rel=95ms, knee=3dB, rat=2.5, thr=-12dB, mak=2.5dB)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 0, 8.0)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 1, 95.0)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 2, 3.0)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 3, 2.5)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 4, -12.0)
ARDOUR.LuaAPI.set_processor_param(p_cmp, 5, 2.5)

-- ACE Reverb: subtle natural room (blend=0.14, roomsz=0.28, enable=1)
ARDOUR.LuaAPI.set_processor_param(p_rev, 0, 0.14)
ARDOUR.LuaAPI.set_processor_param(p_rev, 1, 0.28)
ARDOUR.LuaAPI.set_processor_param(p_rev, 2, 1.0)

local tl = Session:new_audio_track(2, 2, ARDOUR.RouteGroup(), 1, "DriveSFX", ARDOUR.PresentationInfo.max_order, ARDOUR.TrackMode.Normal, true)
assert(not tl:empty(), "Track creation failed")
Session:save_state("")
close_session()
"""
    # Create session inside a staging parent so the session directory name is literally "DriveSFX"
    # (Ardour 9 names interchange/<dir_name>/audiofiles after the session directory!)
    stage_root = ARDOUR_ROOT / "_stage"
    if stage_root.exists():
        shutil.rmtree(stage_root)
    stage_sess = stage_root / SESSION_NAME
    stage_root.mkdir(parents=True, exist_ok=True)
    lua_script = lua_script.replace(SESSION_DIR.as_posix(), stage_sess.as_posix())
    lua_path = ARDOUR_ROOT / "_build_sfx_session.lua"
    lua_path.write_text(lua_script, encoding="utf-8")
    print("[Ardour 9] Creating session + ACE EQ / Compressor / Reverb master chain...")
    res = subprocess.run(["ardour9-lua", str(lua_path)], check=True, capture_output=True, text=True)
    if res.returncode != 0:
        raise RuntimeError(res.stderr)

    # Copy raw stereo WAVs into the created Ardour session's audiofiles folder
    sess_audio = stage_sess / "interchange" / SESSION_NAME / "audiofiles"
    sess_audio.mkdir(parents=True, exist_ok=True)
    for _name, raw_name, _len, _start in raw_info:
        shutil.copy2(AUDIOFILES_DIR / raw_name, sess_audio / raw_name)
    # Replace SESSION_DIR with stage_sess cleanly
    shutil.rmtree(SESSION_DIR)
    shutil.move(str(stage_sess), str(SESSION_DIR))
    shutil.rmtree(stage_root, ignore_errors=True)
    lua_path.unlink(missing_ok=True)

    # 3. Populate <Sources>, <Regions>, <Locations>, and DriveSFX <Playlist> with exact superclock ticks
    ardour_xml_path = SESSION_DIR / f"{SESSION_NAME}.ardour"
    xml_text = ardour_xml_path.read_text(encoding="utf-8")
    m_id = re.search(r'id-counter="(\d+)"', xml_text)
    if not m_id:
        raise RuntimeError("Could not find id-counter in Ardour session XML")
    next_id = int(m_id.group(1)) + 10

    def alloc_id() -> int:
        nonlocal next_id
        val = next_id
        next_id += 1
        return val

    src_lines: list[str] = ["  <Sources>"]
    reg_lines: list[str] = ["  <Regions>"]
    pl_regions: list[str] = []
    total_end_samples = len(raw_info) * SLOT_SAMPLES + int(0.5 * SR_RAW)
    loc_lines: list[str] = [
        "  <Locations>",
        f'    <Location id="{alloc_id()}" name="session" start="a0" end="a{total_end_samples * SUPERCLOCK_PER_SAMPLE}" flags="IsSessionRange" locked="0" timestamp="{1734940000}" cue="0"/>',
    ]

    for idx, (name, raw_name, length_samples, start_sample) in enumerate(raw_info):
        s0_id = alloc_id()
        s1_id = alloc_id()
        r_wf_id = alloc_id()
        r_pl_id = alloc_id()
        loc_id = alloc_id()
        stem = Path(raw_name).stem
        label = Path(name).stem
        len_ticks = length_samples * SUPERCLOCK_PER_SAMPLE
        pos_ticks = start_sample * SUPERCLOCK_PER_SAMPLE
        # Source entries (channel 0 & channel 1 of stereo WAV)
        for ch, sid in ((0, s0_id), (1, s1_id)):
            src_lines.append(
                f'    <Source name="{raw_name}" type="audio" flags="" id="{sid}" '
                f'natural-position="a0" channel="{ch}" origin="{raw_name}" gain="1"/>'
            )
        # Whole-file region (Ardour 9 timecnt format: length="a<len>@a0" ancestral-length="a0@a0" position="a0")
        reg_lines.append(
            f'    <Region name="{stem}" muted="0" opaque="1" locked="0" video-locked="0" '
            f'automatic="0" whole-file="1" import="0" external="0" sync-marked="0" left-of-split="0" '
            f'right-of-split="0" hidden="0" position-locked="0" valid-transients="0" start="a0" '
            f'length="a{len_ticks}@a0" sync-position="a0" ancestral-start="a0" ancestral-length="a0@a0" '
            f'stretch="1" shift="1" layering-index="0" tags="" contents="0" rgroup="0" '
            f'id="{r_wf_id}" type="audio" first-edit="nothing" source-0="{s0_id}" source-1="{s1_id}" '
            f'master-source-0="{s0_id}" master-source-1="{s1_id}" channels="2" position="a0"/>'
        )
        pl_regions.append(
            f'      <Region name="{label}" muted="0" opaque="1" locked="0" video-locked="0" '
            f'automatic="0" whole-file="0" import="0" external="0" sync-marked="0" left-of-split="0" '
            f'right-of-split="0" hidden="0" position-locked="0" valid-transients="0" start="a0" '
            f'length="a{len_ticks}@a{pos_ticks}" sync-position="a0" ancestral-start="a0" ancestral-length="a0@a0" '
            f'stretch="1" shift="1" layering-index="{idx}" tags="" contents="0" rgroup="0" '
            f'id="{r_pl_id}" type="audio" first-edit="nothing" source-0="{s0_id}" source-1="{s1_id}" '
            f'master-source-0="{s0_id}" master-source-1="{s1_id}" channels="2" position="a{pos_ticks}"/>'
        )
        loc_lines.append(
            f'    <Location id="{loc_id}" name="{label}" start="a{pos_ticks}" end="a{pos_ticks}" flags="IsMark" locked="0" timestamp="{1734940000 + idx}" cue="0"/>'
        )

    src_lines.append("  </Sources>")
    reg_lines.append("  </Regions>")
    loc_lines.append("  </Locations>")

    # Replace empty sections safely
    xml_text = xml_text.replace("  <Sources/>", "\n".join(src_lines), 1)
    xml_text = xml_text.replace("  <Regions/>", "\n".join(reg_lines), 1)
    xml_text = xml_text.replace("  <Locations/>", "\n".join(loc_lines), 1)
    xml_text = re.sub(
        r'(<Playlist id="\d+" name="DriveSFX\.1"[^>]*?)/>',
        lambda m: m.group(1) + ">\n" + "\n".join(pl_regions) + "\n    </Playlist>",
        xml_text,
        count=1,
    )
    xml_text = re.sub(r'id-counter="\d+"', f'id-counter="{next_id}"', xml_text, count=1)
    ardour_xml_path.write_text(xml_text, encoding="utf-8")

    # 4. Render the entire timeline through Ardour 9's real engine & LV2 Master Chain!
    master_out = ARDOUR_ROOT / "drive_sfx_ardour_master.wav"
    master_out.unlink(missing_ok=True)
    print(f"[Ardour 9] Exporting {len(raw_info)} SFX through ACE EQ + Comp + Reverb via ardour9-export...")
    exp = subprocess.run(
        ["ardour9-export", "-b", "16", "-s", str(SR_RAW), "-o", str(master_out), str(SESSION_DIR), SESSION_NAME],
        stdin=subprocess.DEVNULL,
        capture_output=True,
        text=True,
        timeout=60,
    )
    if exp.returncode != 0 or not master_out.exists():
        raise RuntimeError(f"ardour9-export failed (code {exp.returncode}):\n{exp.stdout}\n{exp.stderr}")
    return master_out


def main() -> None:
    print("Synthesizing 29 warm, non-fatiguing SFX sources...")
    specs = synthesize_all_sfx()
    master_wav = build_and_export_via_ardour(specs)

    with wave.open(str(master_wav), "rb") as wf:
        ch = wf.getnchannels()
        sr = wf.getframerate()
        nframes = wf.getnframes()
        raw = np.frombuffer(wf.readframes(nframes), dtype="<i2").reshape(-1, ch).astype(np.float64) / 32767.0
    print(f"[Ardour 9] Rendered master: {sr} Hz, {ch} ch, {nframes / sr:.2f} s")

    mono_master = raw.mean(axis=1) if ch >= 2 else raw[:, 0]
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    for idx, (name, dur, peak, _arr) in enumerate(specs):
        s0 = idx * SLOT_SAMPLES
        s1 = min(mono_master.shape[0], s0 + int(round((dur + TAIL_S) * SR_RAW)))
        seg = mono_master[s0:s1]
        seg_peak = float(np.max(np.abs(seg))) if seg.size > 0 else 0.0
        if seg_peak <= 0.02:
            raise RuntimeError(f"Ardour 9 rendered near-silent slot #{idx} ({name}): peak={seg_peak:.5f}")
        write_wav_mono_22k(OUT_DIR / name, seg, peak)
        print(f"  [{idx:02d}] {name:20s} | raw_ardour_peak={seg_peak:.3f} | target_peak={peak:.2f} | dur={dur + TAIL_S:.2f}s")

    (ARDOUR_ROOT / "README_ARDOUR.txt").write_text(
        "Drive SFX Session for Ardour 9\n"
        "==============================\n"
        f"Session: {SESSION_DIR / (SESSION_NAME + '.ardour')}\n"
        "Master Bus Chain (real Ardour 9 ACE LV2 plugins):\n"
        "  1. ACE EQ (urn:ardour:a-eq): +1 dB @ 120 Hz, -4.5 dB @ 3.2 kHz (anti-fatigue), -2.5 dB @ 9.5 kHz\n"
        "  2. ACE Compressor (stereo): 2.5:1, thr -12 dB, att 8 ms, rel 95 ms, makeup +2.5 dB\n"
        "  3. ACE Reverb: blend 0.14, roomsz 0.28\n\n"
        "Each SFX sits on a 1.60 s grid slot with its own named location marker.\n"
        "To tweak and re-export all 29 SFX:\n"
        "  1. Open DriveSFX/DriveSFX.ardour in Ardour 9, tweak EQ/Comp/Reverb or swap regions.\n"
        "  2. Or re-run: python3 apps/russia/tools/godot_export/gen_drive_sfx.py\n",
        encoding="utf-8",
    )
    print(f"\nDone! All 29 warm SFX exported via Ardour 9 to {OUT_DIR}")


if __name__ == "__main__":
    main()
