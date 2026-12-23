#!/usr/bin/env python3
"""Generate clean, warm, mobile-friendly WAV sound effects for Drive (game_godot/drive_sfx/).

Uses only Python stdlib (math, wave, struct, random) so SFX are reproducible.
Outputs 22050 Hz 16-bit mono WAV files normalized to -1.5 dBFS headroom.
Existing app-shared files (streak.wav, swipe.wav, message.wav) are NOT overwritten.
"""
from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

SR = 22050
TAU = math.tau
OUT_DIR = Path(__file__).resolve().parents[2] / "game_godot" / "drive_sfx"


class Biquad:
    def __init__(self, kind: str, freq: float, q: float = 0.707) -> None:
        self.b0 = self.b1 = self.b2 = self.a1 = self.a2 = 0.0
        self.x1 = self.x2 = self.y1 = self.y2 = 0.0
        self.configure(kind, freq, q)

    def configure(self, kind: str, freq: float, q: float = 0.707) -> None:
        freq = max(30.0, min(freq, SR * 0.45))
        w0 = TAU * freq / SR
        cw = math.cos(w0)
        sw = math.sin(w0)
        alpha = sw / (2.0 * max(0.15, q))
        if kind == "lp":
            b0 = (1.0 - cw) * 0.5
            b1 = 1.0 - cw
            b2 = (1.0 - cw) * 0.5
            a0 = 1.0 + alpha
            a1 = -2.0 * cw
            a2 = 1.0 - alpha
        elif kind == "hp":
            b0 = (1.0 + cw) * 0.5
            b1 = -(1.0 + cw)
            b2 = (1.0 + cw) * 0.5
            a0 = 1.0 + alpha
            a1 = -2.0 * cw
            a2 = 1.0 - alpha
        else:  # bp
            b0 = alpha
            b1 = 0.0
            b2 = -alpha
            a0 = 1.0 + alpha
            a1 = -2.0 * cw
            a2 = 1.0 - alpha
        inv = 1.0 / a0
        self.b0, self.b1, self.b2 = b0 * inv, b1 * inv, b2 * inv
        self.a1, self.a2 = a1 * inv, a2 * inv

    def step(self, x: float) -> float:
        y = self.b0 * x + self.b1 * self.x1 + self.b2 * self.x2 - self.a1 * self.y1 - self.a2 * self.y2
        self.x2, self.x1 = self.x1, x
        self.y2, self.y1 = self.y1, y
        return y


def _smooth_env(t: float, dur: float, attack: float, release: float) -> float:
    if t < 0.0 or t > dur:
        return 0.0
    a = min(1.0, t / max(1e-4, attack))
    r = min(1.0, (dur - t) / max(1e-4, release))
    return a * r


def _note_tone(t: float, start: float, dur: float, freq: float, harmonic: float = 0.25, decay: float = 6.0) -> float:
    age = t - start
    if age < 0.0 or age > dur:
        return 0.0
    env = min(1.0, age / 0.008) * math.exp(-decay * age / max(0.05, dur))
    fade = min(1.0, (dur - age) / 0.015)
    return (math.sin(TAU * freq * age) + harmonic * math.sin(TAU * freq * 2.0 * age) + harmonic * 0.3 * math.sin(TAU * freq * 3.0 * age)) * env * fade


def _write_wav(name: str, samples: list[float], peak: float = 0.84) -> None:
    max_abs = max((abs(s) for s in samples), default=1.0)
    scale = (peak / max_abs) if max_abs > 1e-6 else 0.0
    path = OUT_DIR / name
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        buf = bytearray(len(samples) * 2)
        for i, s in enumerate(samples):
            v = max(-32767, min(32767, int(round(s * scale * 32767.0))))
            struct.pack_into("<h", buf, i * 2, v)
        wf.writeframes(buf)


def _gen(dur: float, fn) -> list[float]:
    n = int(round(dur * SR))
    return [fn(i / SR, i / max(1, n - 1)) for i in range(n)]


def build_all() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    rng = random.Random(202612)

    # 1. Soft crisp whoosh for lane change (custom, complements swipe.wav)
    bp = Biquad("bp", 700.0, 1.3)
    def f_swipe(t, u):
        bp.configure("bp", 500.0 + 1150.0 * math.sin(u * math.pi), 1.4)
        n = rng.uniform(-1.0, 1.0)
        e = math.sin(u * math.pi) ** 1.2
        return bp.step(n) * 0.9 * e + math.sin(TAU * (240.0 + 220.0 * u) * t) * 0.14 * (1.0 - u)
    _write_wav("drive_swipe.wav", _gen(0.14, f_swipe), 0.58)

    # 2. Bright crystalline star pickup (two soft bell partials)
    def f_star(t, u):
        a = _note_tone(t, 0.0, 0.16, 1046.5, 0.22, 4.8)
        b = _note_tone(t, 0.045, 0.22, 1567.98, 0.18, 4.2)
        return a * 0.72 + b * 0.85
    _write_wav("star.wav", _gen(0.28, f_star), 0.62)

    # 3. Doppler near-miss air whoosh
    bp_nm = Biquad("bp", 900.0, 1.8)
    def f_near_miss(t, u):
        bp_nm.configure("bp", 1700.0 * math.exp(-2.1 * u) + 260.0, 1.8)
        e = math.sin(u * math.pi) ** 0.85
        return bp_nm.step(rng.uniform(-1.0, 1.0)) * e * 1.15
    _write_wav("near_miss.wav", _gen(0.28, f_near_miss), 0.68)

    # 4. Turbo ignition whoosh + rising turbine sweep
    lp_tb = Biquad("lp", 1800.0, 1.1)
    ph = [0.0]
    def f_turbo(t, u):
        freq = 110.0 + 360.0 * (u ** 0.75)
        ph[0] = (ph[0] + freq / SR) % 1.0
        lp_tb.configure("lp", 650.0 + 3400.0 * (u ** 0.65), 1.3)
        sub = math.sin(TAU * (58.0 + 60.0 * u) * t) * (1.0 - u * 0.5)
        jet = lp_tb.step(rng.uniform(-1.0, 1.0) * 0.8 + (2.0 * ph[0] - 1.0) * 0.35)
        e = min(1.0, t / 0.025) * (1.0 - u ** 1.8)
        return (jet * 0.85 + sub * 0.45) * e
    _write_wav("turbo.wav", _gen(0.58, f_turbo), 0.80)

    # 5. Turbo ready chime (clean uplifting triad)
    def f_turbo_ready(t, u):
        return (
            _note_tone(t, 0.0, 0.22, 659.25, 0.15, 3.6) * 0.75
            + _note_tone(t, 0.07, 0.28, 987.77, 0.20, 3.2) * 0.85
            + _note_tone(t, 0.14, 0.35, 1318.51, 0.12, 3.5) * 0.7
        )
    _write_wav("turbo_ready.wav", _gen(0.50, f_turbo_ready), 0.65)

    # 6. Brake soft tire/ABS hush
    bp_br = Biquad("bp", 1300.0, 2.2)
    def f_brake(t, u):
        bp_br.configure("bp", 1400.0 - 520.0 * u, 2.1)
        e = min(1.0, t / 0.018) * ((1.0 - u) ** 1.3)
        return bp_br.step(rng.uniform(-1.0, 1.0)) * e + math.sin(TAU * (180.0 - 70.0 * u) * t) * 0.10 * e
    _write_wav("brake.wav", _gen(0.24, f_brake), 0.52)

    # 7. Jump springy launch
    ph_j = [0.0]
    def f_jump(t, u):
        f = 180.0 + 460.0 * (u ** 0.7)
        ph_j[0] = (ph_j[0] + f / SR) % 1.0
        e = min(1.0, t / 0.012) * math.exp(-3.4 * u)
        return (math.sin(TAU * ph_j[0]) + 0.25 * math.sin(TAU * 2.0 * ph_j[0])) * e
    _write_wav("jump.wav", _gen(0.32, f_jump), 0.68)

    # 8. Stunt flare chord sweep
    def f_stunt(t, u):
        return (
            _note_tone(t, 0.0, 0.30, 523.25, 0.25, 3.0) * 0.7
            + _note_tone(t, 0.06, 0.34, 783.99, 0.22, 2.8) * 0.8
            + _note_tone(t, 0.12, 0.42, 1046.5, 0.25, 2.6) * 0.9
        )
    _write_wav("stunt.wav", _gen(0.55, f_stunt), 0.72)

    # 9. Stunt landing suspension thud + reward shimmer
    lp_sl = Biquad("lp", 340.0, 1.0)
    def f_stunt_land(t, u):
        thud = math.sin(TAU * (115.0 * math.exp(-4.0 * u) + 38.0) * t) * math.exp(-6.0 * u)
        dirt = lp_sl.step(rng.uniform(-1.0, 1.0)) * math.exp(-9.0 * u) * 0.55
        chime = _note_tone(t, 0.03, 0.36, 783.99, 0.16, 4.0) * 0.45
        return thud + dirt + chime
    _write_wav("stunt_land.wav", _gen(0.42, f_stunt_land), 0.82)

    # 10. Crash: punchy low thump + filtered crunch (no harsh white noise)
    lp_cr = Biquad("lp", 1500.0, 0.9)
    def f_crash(t, u):
        lp_cr.configure("lp", 1900.0 * math.exp(-2.8 * u) + 220.0, 0.9)
        sub = math.sin(TAU * (135.0 * math.exp(-5.0 * u) + 34.0) * t) * math.exp(-5.8 * u)
        crunch = lp_cr.step(rng.uniform(-1.0, 1.0)) * math.exp(-4.8 * u) * 1.15
        return (sub * 0.95 + crunch) * min(1.0, t / 0.005)
    _write_wav("crash.wav", _gen(0.46, f_crash), 0.86)

    # 11. Smash (ramming vehicle during nitro/turbo)
    lp_sm = Biquad("lp", 1100.0, 1.2)
    def f_smash(t, u):
        lp_sm.configure("lp", 2200.0 * math.exp(-3.2 * u) + 300.0, 1.1)
        punch = math.sin(TAU * (160.0 * math.exp(-4.5 * u) + 46.0) * t) * math.exp(-5.2 * u)
        debris = lp_sm.step(rng.uniform(-1.0, 1.0)) * math.exp(-5.5 * u) * 0.95
        return punch * 0.9 + debris
    _write_wav("smash.wav", _gen(0.38, f_smash), 0.84)

    # 12. Roadblock bump (heavier dull metallic knock)
    bp_rb = Biquad("bp", 420.0, 2.0)
    def f_rb(t, u):
        knock = math.sin(TAU * (120.0 * math.exp(-5.5 * u) + 42.0) * t) * math.exp(-6.5 * u)
        metal = bp_rb.step(rng.uniform(-1.0, 1.0)) * math.exp(-7.5 * u) * 1.2
        return knock + metal
    _write_wav("roadblock_bump.wav", _gen(0.34, f_rb), 0.82)

    # 13. Shield on (warm shimmering harmonic bloom)
    def f_shield_on(t, u):
        return (
            _note_tone(t, 0.0, 0.34, 392.0, 0.14, 2.8) * 0.65
            + _note_tone(t, 0.05, 0.38, 587.33, 0.18, 2.8) * 0.72
            + _note_tone(t, 0.10, 0.42, 783.99, 0.10, 3.0) * 0.60
        )
    _write_wav("shield_on.wav", _gen(0.52, f_shield_on), 0.64)

    # 14. Shield break (glassy descending shatter)
    hp_sb = Biquad("hp", 1600.0, 1.1)
    def f_shield_break(t, u):
        sweep = math.sin(TAU * (980.0 * math.exp(-3.4 * u) + 180.0) * t) * math.exp(-4.2 * u) * 0.55
        shard = hp_sb.step(rng.uniform(-1.0, 1.0)) * math.exp(-5.5 * u) * 0.75
        bell = _note_tone(t, 0.0, 0.25, 1975.5, 0.3, 6.0) * 0.35
        return sweep + shard + bell
    _write_wav("shield_break.wav", _gen(0.38, f_shield_break), 0.76)

    # 15. Tire blowout (punchy pop + filtered air hiss)
    bp_bo = Biquad("bp", 1700.0, 1.0)
    def f_blowout(t, u):
        pop = math.sin(TAU * (165.0 * math.exp(-7.0 * u) + 32.0) * t) * math.exp(-10.0 * u) * 1.15
        hiss = bp_bo.step(rng.uniform(-1.0, 1.0)) * math.exp(-3.6 * u) * 0.90
        return pop + hiss
    _write_wav("blowout.wav", _gen(0.52, f_blowout), 0.84)

    # 16. Glitch invert (clean digital stutter, not grating)
    def f_glitch(t, u):
        step = int(u * 6.0)
        freqs = [520.0, 310.0, 680.0, 260.0, 440.0, 220.0]
        f = freqs[step % len(freqs)]
        e = min(1.0, (u * 6.0 % 1.0) / 0.12) * (1.0 - u * 0.72)
        return (math.sin(TAU * f * t) * 0.7 + math.sin(TAU * f * 1.5 * t) * 0.3) * e
    _write_wav("glitch.wav", _gen(0.38, f_glitch), 0.58)

    # 17. Thunder rumble (deep rolling low-pass noise)
    lp_th = Biquad("lp", 220.0, 0.8)
    def f_thunder(t, u):
        swell = math.sin(min(1.0, t / 0.16) * math.pi * 0.5) * math.exp(-1.9 * u)
        crack = math.exp(-18.0 * u) * 0.8
        mod = 0.75 + 0.25 * math.sin(t * 11.0 + math.sin(t * 3.7))
        lp_th.configure("lp", 110.0 + 380.0 * math.exp(-3.5 * u), 0.75)
        n = lp_th.step(rng.uniform(-1.0, 1.0)) * (swell * mod + crack * 0.4)
        sub = math.sin(TAU * (52.0 - 20.0 * u) * t) * swell * 0.35
        return n * 1.6 + sub
    _write_wav("thunder.wav", _gen(1.20, f_thunder), 0.82)

    # 18. Police siren chirp (short crisp dual-tone)
    ph_sr = [0.0]
    def f_siren(t, u):
        f = 720.0 + 340.0 * (0.5 + 0.5 * math.sin(TAU * 2.2 * t - math.pi * 0.5))
        ph_sr[0] = (ph_sr[0] + f / SR) % 1.0
        e = _smooth_env(t, 0.58, 0.03, 0.12)
        return (math.sin(TAU * ph_sr[0]) * 0.78 + math.sin(TAU * 2.0 * ph_sr[0]) * 0.18) * e
    _write_wav("siren_chirp.wav", _gen(0.58, f_siren), 0.54)

    # 19. Speed camera shutter flash
    hp_cf = Biquad("hp", 2200.0, 1.0)
    def f_cam_flash(t, u):
        click1 = math.exp(-35.0 * t) * hp_cf.step(rng.uniform(-1.0, 1.0))
        click2 = math.exp(-35.0 * max(0.0, t - 0.055)) * (1.0 if t >= 0.055 else 0.0) * math.sin(TAU * 1650.0 * t) * 0.5
        return click1 * 0.9 + click2
    _write_wav("camera_flash.wav", _gen(0.18, f_cam_flash), 0.65)

    # 20. Speed camera passed OK
    def f_cam_ok(t, u):
        return _note_tone(t, 0.0, 0.18, 783.99, 0.14, 4.5) * 0.72 + _note_tone(t, 0.06, 0.24, 1046.5, 0.14, 3.8) * 0.85
    _write_wav("camera_ok.wav", _gen(0.32, f_cam_ok), 0.58)

    # 21. Correct answer (warm major triad arpeggio)
    def f_correct(t, u):
        return (
            _note_tone(t, 0.0, 0.22, 523.25, 0.16, 4.0) * 0.72
            + _note_tone(t, 0.075, 0.24, 659.25, 0.16, 3.8) * 0.78
            + _note_tone(t, 0.15, 0.34, 783.99, 0.14, 3.2) * 0.90
        )
    _write_wav("correct.wav", _gen(0.50, f_correct), 0.66)

    # 22. Wrong answer (gentle muted low-mid interval, not harsh buzzer)
    def f_wrong(t, u):
        return (
            _note_tone(t, 0.0, 0.22, 246.94, 0.28, 4.2) * 0.75
            + _note_tone(t, 0.13, 0.30, 196.0, 0.24, 3.8) * 0.85
        )
    _write_wav("wrong.wav", _gen(0.44, f_wrong), 0.62)

    # 23. Evolve / drive level up
    def f_evolve(t, u):
        return (
            _note_tone(t, 0.0, 0.22, 523.25, 0.18, 3.6) * 0.65
            + _note_tone(t, 0.07, 0.24, 659.25, 0.18, 3.4) * 0.70
            + _note_tone(t, 0.14, 0.28, 783.99, 0.20, 3.2) * 0.78
            + _note_tone(t, 0.21, 0.42, 1046.5, 0.22, 2.8) * 0.95
        )
    _write_wav("evolve.wav", _gen(0.65, f_evolve), 0.72)

    # 24. Portal (dreamy retro synthwave chord swell for Vice City)
    def f_portal(t, u):
        e = _smooth_env(t, 0.82, 0.08, 0.38)
        notes = [293.66, 369.99, 440.0, 587.33]
        s = sum(math.sin(TAU * f * t) + 0.18 * math.sin(TAU * f * 2.0 * t) for f in notes) / len(notes)
        return s * e
    _write_wav("portal.wav", _gen(0.82, f_portal), 0.68)

    # 25. Water / puddle splash
    bp_sp = Biquad("bp", 1500.0, 0.8)
    def f_splash(t, u):
        bp_sp.configure("bp", 1100.0 + 1400.0 * math.exp(-3.0 * u), 0.9)
        e = min(1.0, t / 0.015) * math.exp(-3.8 * u)
        return bp_sp.step(rng.uniform(-1.0, 1.0)) * e * 1.15
    _write_wav("splash.wav", _gen(0.32, f_splash), 0.62)

    # 26. Heart collected / healed
    def f_heart(t, u):
        return _note_tone(t, 0.0, 0.20, 698.46, 0.12, 4.2) * 0.70 + _note_tone(t, 0.08, 0.28, 1046.5, 0.14, 3.6) * 0.85
    _write_wav("heart.wav", _gen(0.36, f_heart), 0.58)

    # 27. Soft wooden countdown tick
    def f_tick(t, u):
        return math.sin(TAU * 980.0 * t) * math.exp(-26.0 * t) * min(1.0, t / 0.002)
    _write_wav("tick.wav", _gen(0.08, f_tick), 0.48)

    # 28. Mission completed chime
    def f_mission(t, u):
        return (
            _note_tone(t, 0.0, 0.24, 587.33, 0.16, 3.6) * 0.7
            + _note_tone(t, 0.08, 0.28, 739.99, 0.16, 3.2) * 0.78
            + _note_tone(t, 0.16, 0.40, 880.0, 0.18, 2.8) * 0.90
        )
    _write_wav("mission_done.wav", _gen(0.58, f_mission), 0.68)

    # 29. Rank up fanfare
    def f_rank(t, u):
        return (
            _note_tone(t, 0.0, 0.28, 523.25, 0.20, 3.0) * 0.68
            + _note_tone(t, 0.09, 0.30, 659.25, 0.20, 2.8) * 0.72
            + _note_tone(t, 0.18, 0.34, 783.99, 0.22, 2.6) * 0.80
            + _note_tone(t, 0.27, 0.55, 1046.5, 0.24, 2.4) * 0.96
            + _note_tone(t, 0.27, 0.55, 1318.51, 0.14, 2.8) * 0.55
        )
    _write_wav("rank_up.wav", _gen(0.84, f_rank), 0.74)

    total = sum(p.stat().st_size for p in OUT_DIR.glob("*.wav"))
    print(f"Generated Drive SFX in {OUT_DIR} ({total / 1024:.1f} KB total including shared WAVs)")


if __name__ == "__main__":
    build_all()
