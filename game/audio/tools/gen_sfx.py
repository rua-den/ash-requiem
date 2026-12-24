"""Renders every sound effect to game/audio/sfx/*.wav (32 kHz mono 16-bit).

Layered synthesis: noise bursts + filtered transients + pitched/inharmonic partials + envelopes.
Run: python game/audio/tools/generate_audio.py
"""
import os
import numpy as np
import synth as S
from synth import SFX_SR as SR, tt, noise, bp, lp, hp, finish, reverb, moving_band, env_exp, env_bump


def swing(kind, v):
    dur = {"light": 0.22, "heavy": 0.42, "finish": 0.46}[kind]
    n = int(dur * SR)
    t = tt(n, SR)
    if kind == "light":
        peak = 0.11 + 0.01 * v
        air = moving_band(n, SR, 1400 + 200 * v, 4200, 1.3) * env_bump(n, SR, peak, 0.045)
        low = bp(noise(n), 300, 900, SR) * env_bump(n, SR, peak + 0.02, 0.05) * 0.5
        x = air + low + hp(noise(n), 6000, SR) * env_bump(n, SR, peak - 0.01, 0.02) * 0.25
    else:
        peak = 0.2 if kind == "heavy" else 0.21
        air = moving_band(n, SR, 500, 3000, 1.5) * env_bump(n, SR, peak, 0.075)
        low = bp(noise(n), 120, 600, SR) * env_bump(n, SR, peak + 0.03, 0.09) * 1.0
        edge = hp(noise(n), 5000, SR) * env_bump(n, SR, peak - 0.02, 0.025) * 0.35
        x = air + low + edge
        if kind == "finish":
            ring = np.zeros(n)
            for r, a, tau in [(1.0, 1.0, 0.18), (2.41, 0.4, 0.1)]:
                ring += a * np.sin(2 * np.pi * 1180 * r * t) * np.exp(-t / tau) * (t > peak - 0.02)
            x += ring * 0.18
    return finish(x, 0.62 if kind == "light" else 0.85)


def hit_flesh(heavy, v):
    n = int((0.34 if heavy else 0.2) * SR)
    t = tt(n, SR)
    f0 = (110 if heavy else 160) * (1 + 0.06 * v)
    thump = np.sin(S.phase_sweep(f0 * 1.8, f0 * 0.45, n, SR)) * np.exp(-t / (0.11 if heavy else 0.06))
    slap = bp(noise(n), 700, 4500, SR) * np.exp(-t / 0.018)
    crunch = bp(noise(n), 200, 1800, SR) * env_exp(n, SR, 0.07 if heavy else 0.04, 0.001) * (1.0 if heavy else 0.6)
    cut = hp(noise(n), 5000, SR) * np.exp(-t / 0.01) * 0.5  # blade edge
    x = thump * (1.4 if heavy else 0.9) + slap * 0.9 + crunch + cut
    if heavy:
        x = reverb(x, SR, 0.25, 0.12)
    return finish(np.tanh(x * 0.9), 0.9 if heavy else 0.72)


def clank(heavy, v, dull=False):
    dur = 0.55 if heavy else 0.4
    n = int(dur * SR)
    t = tt(n, SR)
    base = (520 if heavy else 760) * (1 + 0.05 * v)
    x = np.zeros(n)
    for r, a, tau in [(1.0, 1.0, 0.14), (1.47, 0.8, 0.10), (2.31, 0.7, 0.07), (3.17, 0.55, 0.05), (4.58, 0.4, 0.035), (6.1, 0.25, 0.02)]:
        x += a * np.sin(2 * np.pi * base * r * t + r) * np.exp(-t / (tau * (1.6 if heavy else 1.0)))
    x += hp(noise(n), 2500, SR) * np.exp(-t / 0.008) * 0.9
    x += np.sin(S.phase_sweep(200, 90, n, SR)) * np.exp(-t / 0.05) * (1.2 if dull else 0.5)
    if dull:
        x = lp(x, 3500, SR)
    return finish(np.tanh(x * 0.7), 0.85)


def perfect_guard():
    dur = 1.5
    n = int(dur * SR)
    t = tt(n, SR)
    x = np.zeros(n)
    f = 2093.0
    for r, a, tau in [(1.0, 1.0, 0.9), (1.5, 0.55, 0.7), (2.0023, 0.5, 0.55), (2.71, 0.4, 0.35), (4.07, 0.3, 0.22), (5.43, 0.18, 0.12)]:
        for d in (0.0, 2.3):
            x += a * 0.5 * np.sin(2 * np.pi * (f * r + d * r) * t) * np.exp(-t / tau)
    x += hp(noise(n), 3500, SR) * np.exp(-t / 0.006) * 1.2  # strike transient
    x += np.sin(2 * np.pi * 640 * t) * np.exp(-t / 0.04) * 0.5  # body of the blades meeting
    # slow-mo whoosh: low band sweeping down, swelling after the ting
    wh = moving_band(n, SR, 2600, 280, 1.8) * env_bump(n, SR, 0.38, 0.17)
    x = x * np.minimum(1, t / 0.001) + wh * 0.55
    x = reverb(x, SR, 0.7, 0.22, damp=6000)
    return finish(np.tanh(x * 0.6), 0.9)


def guard_block(v):
    n = int(0.26 * SR)
    t = tt(n, SR)
    thud = np.sin(S.phase_sweep(150, 62, n, SR)) * np.exp(-t / 0.07)
    body = bp(noise(n), 150, 1200, SR) * np.exp(-t / 0.035)
    scrape = bp(noise(n), 1800, 6500, SR) * env_bump(n, SR, 0.02, 0.012) * 0.7
    ring = np.zeros(n)
    for r, a in [(1.0, 1.0), (1.51, 0.6), (2.3, 0.4)]:
        ring += a * np.sin(2 * np.pi * (900 + 40 * v) * r * t) * np.exp(-t / 0.045)
    x = thud * 1.3 + body * 0.9 + scrape + ring * 0.35
    return finish(np.tanh(x), 0.82)


def dodge():
    n = int(0.26 * SR)
    x = moving_band(n, SR, 600, 3200, 1.6) * env_bump(n, SR, 0.09, 0.05)
    x += bp(noise(n), 100, 400, SR) * env_bump(n, SR, 0.07, 0.05) * 0.5  # cloth
    return finish(x, 0.55)


def dash():
    n = int(0.34 * SR)
    t = tt(n, SR)
    x = moving_band(n, SR, 400, 5000, 1.5) * env_bump(n, SR, 0.1, 0.06)
    x += bp(noise(n), 80, 350, SR) * env_bump(n, SR, 0.1, 0.07) * 0.9
    x += np.sin(S.phase_sweep(120, 260, n, SR)) * env_bump(n, SR, 0.09, 0.05) * 0.25
    x += hp(noise(n), 6500, SR) * env_bump(n, SR, 0.03, 0.015) * 0.3
    return finish(x, 0.7)


def issen_draw():
    n = int(0.38 * SR)
    t = tt(n, SR)
    sh = moving_band(n, SR, 1200, 9500, 1.2) * env_bump(n, SR, 0.15, 0.06)
    chirp = np.sin(S.phase_sweep(1400, 7200, n, SR)) * env_bump(n, SR, 0.16, 0.05) * 0.35
    scab = bp(noise(n), 400, 2000, SR) * env_bump(n, SR, 0.01, 0.02) * 0.6  # saya rasp at start
    click = hp(noise(n), 4000, SR) * np.exp(-t / 0.004) * 0.4
    return finish(sh + chirp + scab + click, 0.88)


def issen_ring():
    dur = 2.0
    n = int(dur * SR)
    t = tt(n, SR)
    x = np.zeros(n)
    for r, a, tau in [(1.0, 1.0, 1.3), (2.0, 0.55, 1.0), (3.01, 0.5, 0.6), (4.2, 0.3, 0.35), (5.93, 0.2, 0.2)]:
        for d in (0.0, 1.6):
            x += a * 0.5 * np.sin(2 * np.pi * (1318 * r + d * r) * t) * np.exp(-t / tau)
    x += hp(noise(n), 3000, SR) * np.exp(-t / 0.01) * 0.9
    x += np.sin(S.phase_sweep(90, 38, n, SR)) * np.exp(-t / 0.22) * 1.3  # sub boom
    x += moving_band(n, SR, 3000, 300, 1.8) * env_bump(n, SR, 0.25, 0.12) * 0.5
    x = reverb(x, SR, 1.1, 0.25, damp=7000)
    return finish(np.tanh(x * 0.6), 0.92)


def windup_cue():
    n = int(0.24 * SR)
    t = tt(n, SR)
    x = bp(noise(n), 900, 2400, SR) * env_bump(n, SR, 0.09, 0.05) * 0.5
    x += np.sin(S.phase_sweep(300, 520, n, SR)) * env_bump(n, SR, 0.09, 0.05) * 0.3
    x += bp(noise(n), 1500, 3000, SR) * np.exp(-t / 0.01) * 0.4
    return finish(x, 0.34)


def unblockable_cue():
    dur = 1.5
    n = int(dur * SR)
    t = tt(n, SR)
    x = np.zeros(n)
    # drone sting: dissonant minor second swelling from the hit
    for f, a in [(55.0, 1.0), (58.3, 0.8), (110.0, 0.45), (116.5, 0.35)]:
        x += a * np.tanh(1.5 * np.sin(2 * np.pi * f * t)) * 0.6 * (0.4 + 0.6 * np.minimum(1, t / 0.9)) * np.exp(-np.clip(t - 1.0, 0, None) / 0.25)
    # riser right up to the strike
    x += moving_band(n, SR, 400, 5000, 1.4) * env_bump(n, SR, 1.0, 0.35) * 0.3
    # two taiko hits ("!!")
    for off, f, v in [(0.0, 62, 1.0), (0.2, 62, 0.9)]:
        tk = S.taiko(SR, f, 0.9, v)
        x[int(off * SR):int(off * SR) + len(tk)] += tk[: n - int(off * SR)] * 1.6
    # sharp shrill double ping, unmistakable
    for off in (0.0, 0.2):
        m = int(0.16 * SR)
        tm = tt(m, SR)
        ping = (np.sin(2 * np.pi * 1760 * tm) + 0.5 * np.sin(2 * np.pi * 2637 * tm) + 0.3 * np.sin(2 * np.pi * 3520 * tm)) * np.exp(-tm / 0.07)
        x[int(off * SR):int(off * SR) + m] += ping * 0.55
    x = reverb(x, SR, 0.5, 0.12)
    return finish(np.tanh(x * 0.8), 0.95)


def unblockable_ping():
    n = int(0.3 * SR)
    t = tt(n, SR)
    x = np.zeros(n)
    for off in (0.0, 0.11):
        m = n - int(off * SR)
        tm = tt(m, SR)
        x[int(off * SR):] += (np.sin(2 * np.pi * 2349 * tm) + 0.4 * np.sin(2 * np.pi * 3520 * tm)) * np.exp(-tm / 0.05)
    x += hp(noise(n), 4000, SR) * np.exp(-t / 0.004) * 0.4
    return finish(x, 0.7)


def posture_break():
    dur = 2.6
    n = int(dur * SR)
    t = tt(n, SR)
    g = S.gong(SR, 128.0, dur, 1.0)
    x = g * 0.9
    x += hp(noise(n), 2000, SR) * np.exp(-t / 0.03) * 1.4  # crack
    x += bp(noise(n), 300, 3000, SR) * np.exp(-t / 0.05) * 0.9
    x += np.sin(S.phase_sweep(120, 40, n, SR)) * np.exp(-t / 0.18) * 1.2
    x = reverb(x, SR, 0.9, 0.2, damp=5000)
    return finish(np.tanh(x * 0.55), 0.95)


def enemy_death():
    dur = 1.15
    n = int(dur * SR)
    t = tt(n, SR)
    hiss = moving_band(n, SR, 5500, 1200, 1.6) * env_exp(n, SR, 0.4, 0.01)
    # crumbling: random grain modulation
    grains = lp(np.abs(noise(n)), 90, SR)
    grains = np.clip(grains * 2.4, 0.15, 1.6)
    hiss *= grains
    crack = np.zeros(n)
    count = 55
    times = np.sort(S.rng.exponential(0.28, count))
    for tm in times:
        i = int(tm * SR)
        if i >= n - 200:
            continue
        m = int(S.rng.uniform(0.002, 0.008) * SR)
        pulse = bp(noise(m), S.rng.uniform(1500, 5000), S.rng.uniform(5500, 9000), SR) * np.exp(-tt(m, SR) / 0.0015)
        crack[i:i + m] += pulse * S.rng.uniform(0.3, 1.0)
    low = bp(noise(n), 80, 400, SR) * env_bump(n, SR, 0.1, 0.12) * 0.8
    thump = np.sin(S.phase_sweep(130, 50, n, SR)) * np.exp(-t / 0.08) * 0.8
    x = hiss * 0.8 + crack * 0.8 + low + thump
    return finish(x, 0.75)


def player_hurt():
    n = int(0.4 * SR)
    t = tt(n, SR)
    thud = np.sin(S.phase_sweep(120, 55, n, SR)) * np.exp(-t / 0.08) * 1.1
    slap = bp(noise(n), 500, 4000, SR) * np.exp(-t / 0.02)
    ph = S.phase_sweep(190, 120, n, SR)
    voc = np.zeros(n)
    for k in range(1, 12):
        voc += np.sin(ph * k) / k
    voc = (bp(voc, 500, 800, SR) + bp(voc, 1000, 1400, SR) * 0.6) * env_bump(n, SR, 0.07, 0.07)
    br = bp(noise(n), 800, 3000, SR) * env_bump(n, SR, 0.08, 0.07) * 0.4
    return finish(thud + slap * 0.8 + voc * 1.8 + br, 0.85)


def player_death():
    dur = 2.6
    n = int(dur * SR)
    t = tt(n, SR)
    x = np.sin(S.phase_sweep(140, 28, n, SR)) * np.exp(-t / 0.5) * 1.3
    x += bp(noise(n), 200, 2500, SR) * np.exp(-t / 0.06) * 0.9
    x += S.gong(SR, 98.0, dur) * 0.4
    for r, a in [(1.0, 1.0), (2.76, 0.4)]:
        x += a * 0.3 * np.sin(2 * np.pi * 587 * r * t) * np.exp(-t / 0.9)
    x += moving_band(n, SR, 2500, 150, 1.8) * env_bump(n, SR, 0.5, 0.35) * 0.4
    x = reverb(x, SR, 1.6, 0.35, damp=3500)
    return finish(np.tanh(x * 0.6), 0.9)


def footstep(v):
    n = int(0.17 * SR)
    t = tt(n, SR)
    cut = (650, 520, 780, 600)[v % 4]
    soft = lp(noise(n), cut, SR) * np.exp(-t / 0.035)
    thump = np.sin(S.phase_sweep(110 + 8 * v, 60, n, SR)) * np.exp(-t / 0.04)
    grit = bp(noise(n), 2500, 7000, SR) * env_exp(n, SR, 0.02, 0.002) * (0.05 + 0.03 * (v % 2))
    return finish(soft * 1.3 + thump * 0.7 + grit, 0.30)


def wave_start():
    dur = 1.9
    n = int(dur * SR)
    x = S.taiko(SR, 56.0, dur, 1.0, tight=1.6) * 1.4
    x2 = S.taiko(SR, 74.0, 0.7, 0.6)
    j = int(0.26 * SR)
    x[j:j + len(x2)] += x2[: n - j]
    t = tt(n, SR)
    x += np.sin(2 * np.pi * 28 * t) * np.exp(-t / 0.5) * 0.4
    x = reverb(x, SR, 1.1, 0.25, damp=3000)
    return finish(np.tanh(x * 0.9), 0.95)


def elite_arrival():
    dur = 3.2
    n = int(dur * SR)
    x = S.horn(SR, 46.0, dur) * 1.0 + S.horn(SR, 69.0, dur) * 0.5
    t = tt(n, SR)
    x += moving_band(n, SR, 150, 900, 1.8) * env_bump(n, SR, 1.4, 0.7) * 0.2
    tk = S.taiko(SR, 52.0, 1.5, 1.0, tight=1.8)
    x[: len(tk)] += tk * 0.9
    j = int(1.2 * SR)
    x[j:j + len(tk)] += tk[: n - j] * 0.8
    x = reverb(x, SR, 1.4, 0.2, damp=2500)
    return finish(np.tanh(x * 0.7), 0.95)


def ui_hover():
    n = int(0.09 * SR)
    t = tt(n, SR)
    x = np.sin(2 * np.pi * 1568 * t) * np.exp(-t / 0.03) * 0.5 + bp(noise(n), 1000, 4000, SR) * np.exp(-t / 0.006) * 0.4
    return finish(x, 0.28)


def ui_confirm():
    n = int(0.9 * SR)
    a = S.koto(SR, 587.33, 0.9, 1.0)
    b = S.koto(SR, 880.0, 0.7, 0.8)
    x = a.copy()
    j = int(0.07 * SR)
    x[j:j + len(b)] += b[: n - j]
    x += bp(noise(n), 1500, 4000, SR) * np.exp(-tt(n, SR) / 0.004) * 0.2
    x = reverb(x, SR, 0.5, 0.18)
    return finish(x, 0.55)


def ui_back():
    n = int(0.55 * SR)
    a = S.koto(SR, 466.16, 0.55, 1.0)
    b = S.koto(SR, 349.23, 0.5, 0.8)
    x = a.copy()
    j = int(0.06 * SR)
    x[j:j + len(b)] += b[: n - j]
    return finish(reverb(x, SR, 0.35, 0.12), 0.45)


def dodge_empty():
    n = int(0.07 * SR)
    t = tt(n, SR)
    x = np.sin(2 * np.pi * 330 * t) * np.exp(-t / 0.012) * 0.7 + bp(noise(n), 600, 2500, SR) * np.exp(-t / 0.004) * 0.8
    return finish(x, 0.4)


def thread_cut():
    n = int(0.7 * SR)
    t = tt(n, SR)
    x = np.sin(S.phase_sweep(2100, 640, n, SR)) * np.exp(-t / 0.05) * 0.8  # the string lets go
    x += hp(noise(n), 3500, SR) * np.exp(-t / 0.006) * 0.9
    for r, a, tau in [(1.0, 0.5, 0.22), (2.76, 0.25, 0.12)]:
        x += a * np.sin(2 * np.pi * 415 * r * t) * np.exp(-t / tau)
    x += lp(noise(n), 500, SR) * env_bump(n, SR, 0.16, 0.05) * 0.9  # what it held comes down
    return finish(reverb(x, SR, 0.6, 0.18), 0.7)


def thread_rise():
    n = int(0.8 * SR)
    t = tt(n, SR)
    creak = np.sign(np.sin(S.phase_sweep(14, 46, n, SR))) * bp(noise(n), 500, 1800, SR)
    x = creak * env_bump(n, SR, 0.35, 0.16) * 0.7
    x += np.sin(S.phase_sweep(180, 420, n, SR)) * env_bump(n, SR, 0.45, 0.16) * 0.35
    return finish(reverb(x, SR, 0.5, 0.15), 0.5)


def bell(f, dur, partials):
    n = int(dur * SR)
    t = tt(n, SR)
    x = np.zeros(n)
    for r, a, tau in partials:
        for d in (0.0, 0.7):
            x += a * 0.5 * np.sin(2 * np.pi * (f * r + d * r) * t) * np.exp(-t / tau)
    return x + bp(noise(n), 800, 4000, SR) * np.exp(-t / 0.008) * 0.6


def morthis_tell():
    x = bell(311, 0.9, [(1.0, 0.8, 0.4), (2.4, 0.5, 0.25), (4.1, 0.25, 0.12)])
    n = len(x)
    x += moving_band(n, SR, 700, 3200, 1.0) * env_bump(n, SR, 0.55, 0.2) * 0.35  # strings drawn tight
    return finish(reverb(x, SR, 0.6, 0.15), 0.72)


def morthis_toll():
    x = bell(98, 2.4, [(0.5, 0.9, 1.6), (1.0, 1.0, 1.2), (1.19, 0.5, 0.9), (2.0, 0.5, 0.6), (3.01, 0.3, 0.3)])
    n = len(x)
    x += np.sin(S.phase_sweep(85, 40, n, SR)) * np.exp(-tt(n, SR) / 0.2) * 1.2
    return finish(np.tanh(reverb(x, SR, 1.2, 0.25, damp=4000) * 0.7), 0.9)


def kagari_still():
    n = int(1.1 * SR)
    t = tt(n, SR)
    x = np.zeros(n)
    swell = np.clip(t / 0.4, 0, 1) ** 2 * (t < 0.4)
    for f in (740.0, 1108.7, 1480.0):
        x += np.sin(2 * np.pi * f * t) * (swell * 0.4 + (t >= 0.4) * np.exp(-(t - 0.4) / 0.18) * 0.25)
    x += hp(noise(n), 5000, SR) * swell * 0.25  # drawn in, then held
    return finish(reverb(x, SR, 0.8, 0.22, damp=7000), 0.55)


def morthis_sfx():
    """Chapter III. Its own seed, so the older sounds stay byte-identical."""
    S.seed(7003)
    return {"thread_cut": thread_cut(), "thread_rise": thread_rise(), "morthis_tell": morthis_tell(),
            "morthis_toll": morthis_toll(), "kagari_still": kagari_still()}


def all_sfx():
    S.seed(7001)
    out = {}
    for i in range(3):
        out[f"swing_light_{i+1}"] = swing("light", i)
    out["swing_heavy"] = swing("heavy", 0)
    out["swing_finish"] = swing("finish", 0)
    for i in range(3):
        out[f"hit_flesh_light_{i+1}"] = hit_flesh(False, i)
    for i in range(2):
        out[f"hit_flesh_heavy_{i+1}"] = hit_flesh(True, i)
    for i in range(2):
        out[f"hit_armor_{i+1}"] = clank(False, i)
    out["hit_armor_heavy"] = clank(True, 0)
    out["hit_armored_clank"] = clank(False, 2, dull=True)
    out["perfect_guard"] = perfect_guard()
    for i in range(2):
        out[f"guard_block_{i+1}"] = guard_block(i)
    out["dodge"] = dodge()
    out["dash"] = dash()
    out["issen_draw"] = issen_draw()
    out["issen_ring"] = issen_ring()
    out["windup_cue"] = windup_cue()
    out["unblockable_cue"] = unblockable_cue()
    out["unblockable_ping"] = unblockable_ping()
    out["posture_break"] = posture_break()
    out["enemy_death_1"] = enemy_death()
    out["enemy_death_2"] = enemy_death()
    out["player_hurt"] = player_hurt()
    out["player_death"] = player_death()
    for i in range(4):
        out[f"footstep_{i+1}"] = footstep(i)
    out["wave_start"] = wave_start()
    out["elite_arrival"] = elite_arrival()
    out["ui_hover"] = ui_hover()
    out["ui_confirm"] = ui_confirm()
    out["ui_back"] = ui_back()
    out["dodge_empty"] = dodge_empty()
    return out


def render(outdir):
    os.makedirs(outdir, exist_ok=True)
    for name, x in {**all_sfx(), **morthis_sfx()}.items():
        assert np.max(np.abs(x)) <= 0.97, name
        S.save_wav(os.path.join(outdir, name + ".wav"), x, SR)
