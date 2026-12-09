"""Renders the requiem score to game/audio/music/*.wav (22.05 kHz mono 16-bit).

Mode: miyako-bushi on D  (D Eb G A Bb), the classic "grief" scale of Japanese music.
All loop stems of one theme have the SAME length (whole bars) and are rendered into circular
buffers (tails wrap onto the start, FFT filters/reverbs are circular), so they loop seamlessly
and can be crossfaded in sync.
"""
import os
import numpy as np
import synth as S
from synth import MUS_SR as SR, tt, noise, bp, lp, hp, midi, Loop

MENU_BPM = 54.0
MENU_BEAT = 60.0 / MENU_BPM
MENU_BEATS = 32
COMBAT_BPM = 100.0
COMBAT_BEAT = 60.0 / COMBAT_BPM
COMBAT_BEATS = 32

# midi numbers in the scale
D2, A2, D3, Eb3, G3, A3, Bb3 = 38, 45, 50, 51, 55, 57, 58
D4, Eb4, G4, A4, Bb4, D5, Eb5, G5, A5 = 62, 63, 67, 69, 70, 74, 75, 79, 81


def shape_fft(n, sr, fn, seed_offset=0):
    """Circular filtered noise: white spectrum * fn(freq)."""
    spec = np.fft.rfft(S.noise(n))
    f = np.fft.rfftfreq(n, 1.0 / sr)
    spec *= fn(f)
    x = np.fft.irfft(spec, n)
    return x / (np.std(x) + 1e-9)


def periodic_tone(L, n, sr, f, amp=1.0, phase=0.0):
    """Sine whose frequency is snapped so it is exactly periodic over the loop."""
    f = round(f * L) / L
    t = tt(n, sr)
    return amp * np.sin(2 * np.pi * f * t + phase)


def lfo(L, n, sr, cycles, phase=0.0):
    return np.sin(2 * np.pi * cycles * tt(n, sr) / L + phase)


def drone(L, n, sr, base, dark=1.0):
    x = np.zeros(n)
    for k, a in [(1, 1.0), (2, 0.55), (3, 0.38), (4, 0.2), (6, 0.1)]:
        for d in (-0.12, 0.0, 0.14):
            x += periodic_tone(L, n, sr, base * k + d * k * 0.3, a * (0.7 if d else 1.0), phase=k + d * 40)
    return x


# ------------------------------------------------------------------- menu

def render_menu():
    S.seed(1101)
    L = MENU_BEATS * MENU_BEAT
    b = MENU_BEAT
    n = int(round(L * SR))

    # ---- ambience stem: drone + rain + ash + distant temple bell
    amb = drone(L, n, SR, midi(D2) * 0.99, 1.0)
    amb = S.clp(amb, 600, SR, 2)
    amb *= 0.65 + 0.35 * lfo(L, n, SR, 4, 0.5)
    amb += 0.25 * S.clp(drone(L, n, SR, midi(A2), 1.0), 400, SR) * (0.6 + 0.4 * lfo(L, n, SR, 3, 2.0))
    rain = shape_fft(n, SR, lambda f: np.where((f > 1800) & (f < 9000), 1.0 / (1 + (f / 4000) ** 2), 0.0))
    rain *= 0.5 + 0.2 * lfo(L, n, SR, 2, 1.0) + 0.1 * lfo(L, n, SR, 5, 3.0)
    wind = shape_fft(n, SR, lambda f: np.where((f > 150) & (f < 900), 1.0, 0.0)) * (0.5 + 0.5 * lfo(L, n, SR, 3, 0.2) ** 2)
    buf = Loop(L, SR)
    # sparse ash ticks / embers
    for _ in range(90):
        tm = S.rng.uniform(0, L)
        m = int(S.rng.uniform(0.002, 0.006) * SR)
        pulse = bp(noise(m), S.rng.uniform(1200, 3500), S.rng.uniform(4000, 8000), SR) * np.exp(-tt(m, SR) / 0.001)
        buf.add(pulse, tm, S.rng.uniform(0.15, 0.5))
    for beat in (0, 16):
        buf.add(S.pluck_bell(SR, midi(D4 + 12 * 0) * 0.5, 7.0, 1.0), beat * b, 0.35)
    ambience = amb * 0.55 + rain * 0.045 + wind * 0.05 + buf.x * 0.16
    ambience = S.circ_reverb(ambience, SR, 1.2, 0.1)

    # ---- melody stem: shakuhachi + koto
    mel = Loop(L, SR)
    # (midi, start_beat, dur_beats, velocity)
    flute = [
        (A4, 0.0, 3.0, 0.9), (Bb4, 3.0, 1.0, 0.8), (A4, 4.0, 1.0, 0.8), (G4, 5.0, 3.0, 0.85),
        (D5, 8.5, 2.0, 1.0), (Eb5, 10.5, 1.5, 0.9), (D5, 12.0, 1.0, 0.85), (A4, 13.0, 3.0, 0.9),
        (G4, 16.0, 2.0, 0.85), (A4, 18.0, 1.0, 0.8), (Bb4, 19.0, 2.0, 0.9), (A4, 21.0, 1.0, 0.8), (G4, 22.0, 2.0, 0.85),
        (Eb4, 24.0, 2.0, 0.8), (D4, 26.0, 5.0, 0.9),
    ]
    for note, start, d, v in flute:
        mel.add(S.shaku(SR, midi(note), d * b, v, breath=1.0), start * b, 0.5)
    cyc1 = [(D3, 0), (A3, 1.5), (D4, 2.5), (Eb4, 3.5), (D4, 4), (A3, 5.5), (G3, 6.5), (A3, 7)]
    cyc2 = [(D3, 0), (Bb3, 1.5), (A3, 2.5), (G3, 3.5), (A3, 4), (D4, 5.5), (A4, 6), (G4, 7)]
    cycles = [cyc1, cyc2, cyc1, cyc2]
    for ci, cyc in enumerate(cycles):
        for note, off in cyc:
            bend = 0.03 if (note in (Eb4, Bb3) and ci % 2 == 0) else 0.0
            vel = 0.8 if off == 0 else S.rng.uniform(0.5, 0.75)
            mel.add(S.koto(SR, midi(note), 3.0, vel, bend), (ci * 8 + off) * b, 0.33)
    mel_x = S.circ_reverb(mel.x, SR, 2.2, 0.3, damp=3500)

    return {"menu_ambience": (ambience, 0.55), "menu_melody": (mel_x, 0.7)}


# ------------------------------------------------------------------ combat

def render_combat():
    S.seed(2202)
    L = COMBAT_BEATS * COMBAT_BEAT
    b = COMBAT_BEAT
    n = int(round(L * SR))
    eighth = b / 2

    # ---- drone stem (always on in combat): dark bed, ash wind, uneasy semitone, far bell
    d = drone(L, n, SR, midi(D2) / 2, 1.0) * 0.8
    d = S.clp(d, 500, SR, 2) * (0.7 + 0.3 * lfo(L, n, SR, 8, 0.3))
    unrest = periodic_tone(L, n, SR, midi(Eb3), 0.14) * (0.5 + 0.5 * lfo(L, n, SR, 16, 0.0)) \
        + periodic_tone(L, n, SR, midi(A2), 0.3)
    ash = shape_fft(n, SR, lambda f: np.where((f > 200) & (f < 3500), 1.0 / (1 + (f / 900) ** 2), 0.0)) * (0.4 + 0.3 * lfo(L, n, SR, 5, 1.0))
    buf = Loop(L, SR)
    for beat in (0, 16):
        buf.add(S.pluck_bell(SR, midi(D4) * 0.5, 6.0), beat * b, 0.35)
    for _ in range(60):
        tm = S.rng.uniform(0, L)
        m = int(S.rng.uniform(0.002, 0.006) * SR)
        buf.add(bp(noise(m), S.rng.uniform(1500, 4000), S.rng.uniform(4500, 8500), SR) * np.exp(-tt(m, SR) / 0.001), tm, S.rng.uniform(0.15, 0.45))
    drone_x = d * 0.5 + unrest * 0.35 + ash * 0.05 + buf.x * 0.16
    drone_x = S.circ_reverb(drone_x, SR, 1.4, 0.12)

    # ---- taiko stem
    tk = Loop(L, SR)
    for bar in range(8):
        o = bar * 4
        tk.add(S.taiko(SR, 62, 1.0, 1.0), o * b, 0.9)
        tk.add(S.taiko(SR, 62, 0.8, 0.65), (o + 2) * b, 0.8)
        tk.add(S.taiko(SR, 80, 0.5, 0.45), (o + 3.5) * b, 0.7)
        for off in (1, 3):
            tk.add(S.rim(SR, 0.5), (o + off) * b, 0.5)
        if bar % 4 == 3:  # fill
            for k, off in enumerate((2.5, 2.75, 3.0, 3.25, 3.5, 3.75)):
                tk.add(S.taiko(SR, 70 + 4 * k, 0.4, 0.5 + 0.1 * k), (o + off) * b, 0.8)
    taiko_x = S.circ_reverb(tk.x, SR, 0.8, 0.14, damp=3500)

    # ---- shamisen stem
    sh = Loop(L, SR)
    pat_a = [D3, 0, D3, A3, D3, 0, Eb3, D3]
    pat_b = [D3, 0, A3, Bb3, A3, G3, A3, 0]
    pat_c = [D3, D3, A3, A3, D4, Bb3, A3, G3]
    bars = [pat_a, pat_a, pat_a, pat_b, pat_a, pat_a, pat_a, pat_c]
    for bar, pat in enumerate(bars):
        for i, note in enumerate(pat):
            if note == 0:
                continue
            vel = 1.0 if i % 2 == 0 else 0.7
            if i == 0:
                vel = 1.15
            sh.add(S.shamisen(SR, midi(note), 0.45, vel), (bar * 8 + i) * eighth, 0.5)
        # high accent on 2nd bar of each phrase
        if bar % 4 == 1:
            sh.add(S.shamisen(SR, midi(D5), 0.6, 0.8), (bar * 8 + 6) * eighth, 0.28)
    sham_x = S.circ_reverb(sh.x, SR, 0.7, 0.12, damp=4000)

    # ---- elite stem: horn swells, 16th taiko roll, harsh shakuhachi stabs, gong
    el = Loop(L, SR)
    for bar in (0, 2, 4, 6):
        el.add(S.horn(SR, midi(D2) / 2 * 1.0, 4.4), bar * 4 * b, 0.55)
        el.add(S.horn(SR, midi(A2) / 2 * 1.0, 4.4), bar * 4 * b, 0.28)
    for bar in range(8):
        o = bar * 4
        for k in range(16):
            vel = 0.35 + 0.3 * ((k % 4) == 0)
            if bar >= 4:
                vel *= 1.2
            el.add(S.taiko(SR, 90, 0.25, vel, tight=0.5), (o + k * 0.25) * b, 0.35)
    for bar in (0, 4):
        el.add(S.gong(SR, midi(D3) * 0.5, 4.0), bar * 4 * b, 0.35)
    for (note, beat, dur) in [(D5, 0.0, 1.0), (Eb5, 8.0, 1.0), (D5, 16.0, 1.0), (G5, 24.0, 0.7), (Eb5, 28.0, 3.0)]:
        el.add(S.shaku(SR, midi(note), dur * b, 1.0, breath=1.8, vib=1.5), beat * b, 0.32)
    elite_x = S.circ_reverb(el.x, SR, 1.2, 0.14)

    return {"combat_drone": (drone_x, 0.55), "combat_taiko": (taiko_x, 0.7), "combat_shamisen": (sham_x, 0.7), "combat_elite": (elite_x, 0.7)}


# ------------------------------------------------------------------ stings

def render_stings():
    S.seed(3303)
    out = {}
    # death: huge low hit, gong, falling flute, descending koto, drone fade
    L = 6.0
    n = int(L * SR)
    x = np.zeros(n)
    tk = S.taiko(SR, 44.0, 2.2, 1.2, tight=2.5)
    x[: len(tk)] += tk * 0.9
    g = S.gong(SR, 82.0, 5.0)
    x[: len(g)] += g * 0.5
    for note, st, d in [(A4, 0.5, 1.6), (G4, 2.1, 1.4), (D4, 3.5, 2.4)]:
        s = S.shaku(SR, midi(note), d, 0.9, breath=1.3)
        i = int(st * SR)
        x[i:i + len(s)] += s[: n - i] * 0.4
    for note, st in [(D4, 0.8), (A3, 1.5), (D3, 2.3), (D3 - 12, 3.4)]:
        k = S.koto(SR, midi(note), 3.0, 0.9)
        i = int(st * SR)
        x[i:i + len(k)] += k[: n - i] * 0.35
    t = tt(n, SR)
    dr = np.zeros(n)
    for f, a in [(midi(D2) / 2, 1.0), (midi(A2) / 2, 0.5), (midi(Eb3) / 2, 0.15)]:
        dr += a * np.sin(2 * np.pi * f * t)
    x += dr * 0.35 * np.minimum(1, t / 0.5) * np.clip((L - t) / 2.5, 0, 1)
    x = S.reverb(x, SR, 2.2, 0.3, damp=3000)
    out["sting_death"] = (x, 0.9)
    # clear: ascending koto in scale + held flute resolving on D, soft taiko, bell
    L = 5.0
    n = int(L * SR)
    x = np.zeros(n)
    for note, st in [(D4, 0.0), (G4, 0.28), (A4, 0.56), (D5, 0.9), (A4, 1.3), (D5, 1.6)]:
        k = S.koto(SR, midi(note), 3.0, 0.85)
        i = int(st * SR)
        x[i:i + len(k)] += k[: n - i] * 0.35
    for note, st, d in [(A4, 0.4, 1.4), (D5, 1.8, 2.4)]:
        s = S.shaku(SR, midi(note), d, 0.9)
        i = int(st * SR)
        x[i:i + len(s)] += s[: n - i] * 0.4
    tkh = S.taiko(SR, 62.0, 1.4, 0.9)
    x[: len(tkh)] += tkh * 0.55
    bell = S.pluck_bell(SR, midi(D5), 3.5)
    i = int(0.9 * SR)
    x[i:i + len(bell)] += bell[: n - i] * 0.22
    x = S.reverb(x, SR, 1.8, 0.3, damp=4000)
    out["sting_clear"] = (x, 0.85)
    return out


def render(outdir):
    os.makedirs(outdir, exist_ok=True)
    stems = {}
    stems.update(render_menu())
    stems.update(render_combat())
    stems.update(render_stings())
    for name, (x, peak) in stems.items():
        is_loop = not name.startswith("sting")
        y = S.finish(x, peak, fade=0.0 if is_loop else 0.05, sr=SR, dc=False)
        if is_loop:
            y -= y.mean()
        assert np.max(np.abs(y)) <= 0.97, name
        S.save_wav(os.path.join(outdir, name + ".wav"), y, SR)
