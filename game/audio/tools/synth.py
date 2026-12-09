"""Shared DSP helpers for the ASH REQUIEM offline audio generator (numpy/scipy only)."""
import numpy as np
from scipy import signal

SFX_SR = 32000
MUS_SR = 22050
rng = np.random.default_rng(20261210)


def seed(s):
    global rng
    rng = np.random.default_rng(s)


def tt(n, sr):
    return np.arange(n) / sr


def noise(n):
    return rng.standard_normal(n)


def _clampf(f, sr):
    return float(min(max(f, 8.0), sr * 0.46))


def bp(x, lo, hi, sr, order=2):
    lo, hi = _clampf(lo, sr), _clampf(hi, sr)
    if hi <= lo * 1.05:
        hi = lo * 1.1
    sos = signal.butter(order, [lo, hi], btype="band", fs=sr, output="sos")
    return signal.sosfilt(sos, x)


def lp(x, f, sr, order=2):
    sos = signal.butter(order, _clampf(f, sr), btype="low", fs=sr, output="sos")
    return signal.sosfilt(sos, x)


def hp(x, f, sr, order=2):
    sos = signal.butter(order, _clampf(f, sr), btype="high", fs=sr, output="sos")
    return signal.sosfilt(sos, x)


def clp(x, f, sr, order=2):
    """Circular lowpass (filters a tiled copy, keeps the middle) for seamless loops."""
    n = len(x)
    return lp(np.tile(x, 3), f, sr, order)[n:2 * n]


def env_exp(n, sr, tau, attack=0.002):
    t = tt(n, sr)
    e = np.exp(-t / tau)
    if attack > 0:
        e *= np.minimum(1.0, t / attack)
    return e


def env_bump(n, sr, peak, width):
    t = tt(n, sr)
    return np.exp(-0.5 * ((t - peak) / width) ** 2)


def env_ar(n, sr, attack, release_tail):
    t = tt(n, sr)
    a = np.minimum(1.0, t / max(attack, 1e-4))
    total = n / sr
    r = np.clip((total - t) / max(release_tail, 1e-4), 0.0, 1.0)
    return a * np.sin(r * np.pi / 2) ** 2


def phase_sweep(f0, f1, n, sr):
    t = tt(n, sr)
    k = t / (n / sr)
    f = f0 * (f1 / f0) ** k
    return 2 * np.pi * np.cumsum(f) / sr


def moving_band(n, sr, f0, f1, width_oct=1.2, bands=9):
    """Noise through a band whose centre sweeps f0 -> f1 (bank crossfade, click-free)."""
    centers = f0 * (f1 / f0) ** np.linspace(0, 1, bands)
    out = np.zeros(n)
    t = np.linspace(0, 1, n)
    base = noise(n)
    pos = np.linspace(0, 1, bands)
    for c, p in zip(centers, pos):
        lo = c / 2 ** (width_oct / 2)
        hi = c * 2 ** (width_oct / 2)
        w = np.exp(-0.5 * ((t - p) / (0.6 / bands)) ** 2)
        out += bp(base, lo, hi, sr) * w
    return out


def reverb(x, sr, t60=0.8, wet=0.3, damp=3500, total=None, predelay=0.008):
    total = total or len(x)
    xp = np.zeros(total)
    k = min(len(x), total)
    xp[:k] = x[:k]
    m = int(t60 * sr)
    t = tt(m, sr)
    ir = lp(noise(m), damp, sr) * np.exp(-6.9 * t / t60)
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    ir = np.concatenate([np.zeros(int(predelay * sr)), ir])
    y = signal.fftconvolve(xp, ir)[:total]
    return xp + wet * y * 2.0


def circ_reverb(x, sr, t60=1.5, wet=0.3, damp=3000):
    """Circular (loop-safe) reverb: tail wraps onto the start."""
    n = len(x)
    m = min(int(t60 * sr), n - 1)
    t = tt(m, sr)
    ir = lp(noise(m), damp, sr) * np.exp(-6.9 * t / t60)
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    y = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir, n), n)
    return x + wet * 2.0 * y


def finish(x, peak=0.8, fade=0.008, sr=SFX_SR, dc=True):
    x = np.asarray(x, dtype=np.float64)
    if dc:
        x = hp(x, 18, sr, 1)
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    f = int(fade * sr)
    if f > 0 and len(x) > 2 * f:  # fade == 0 for loops: leave both ends untouched
        x[-f:] *= np.linspace(1, 0, f)
        x[:3] *= np.array([0.3, 0.7, 1.0])
    return x


def save_wav(path, x, sr):
    import wave
    x = np.clip(x, -1.0, 1.0)
    pcm = (x * 32767.0).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(pcm.tobytes())


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12.0)


class Loop:
    """Circular buffer: anything past the end wraps to the start (seamless loops)."""

    def __init__(self, seconds, sr):
        self.sr = sr
        self.n = int(round(seconds * sr))
        self.x = np.zeros(self.n)

    def add(self, sig, start_sec, gain=1.0):
        i = int(round(start_sec * self.sr)) % self.n
        pos = 0
        m = len(sig)
        while pos < m:
            k = min(m - pos, self.n - i)
            self.x[i:i + k] += sig[pos:pos + k] * gain
            pos += k
            i = (i + k) % self.n


# ------------------------------------------------------------------ instruments

def taiko(sr, f=68.0, dur=1.1, vel=1.0, tight=1.0):
    n = int(dur * sr)
    t = tt(n, sr)
    pitch = f * (1 + 1.3 * np.exp(-t / 0.035))
    ph = 2 * np.pi * np.cumsum(pitch) / sr
    body = np.sin(ph) * np.exp(-t / (0.26 * tight))
    mem = (np.sin(ph * 1.59) * 0.35 + np.sin(ph * 2.14) * 0.2) * np.exp(-t / 0.09)
    skin = bp(noise(n), 400, 3500, sr) * np.exp(-t / 0.012) * 0.9
    thump = lp(noise(n), 220, sr) * np.exp(-t / 0.07) * 1.4
    x = (body * 1.2 + mem + skin + thump) * vel
    return np.tanh(x * 1.2) * 0.9


def rim(sr, vel=1.0, f=1100.0):
    n = int(0.12 * sr)
    t = tt(n, sr)
    x = bp(noise(n), 1800, 5200, sr) * np.exp(-t / 0.012) + np.sin(2 * np.pi * f * t) * np.exp(-t / 0.02) * 0.5
    return x * vel


def shaku(sr, f, dur, vel=1.0, breath=1.0, vib=1.0):
    tail = 0.6
    n = int((dur + tail) * sr)
    t = tt(n, sr)
    scoop = 1 - 0.05 * np.exp(-t / 0.06)
    vdepth = 0.004 * vib * np.clip((t - 0.45) / 0.6, 0, 1)
    vibrato = 1 + vdepth * np.sin(2 * np.pi * 5.1 * t + rng.uniform(0, 6))
    drift = 1 + 0.0015 * np.sin(2 * np.pi * 0.37 * t + rng.uniform(0, 6))
    ph = 2 * np.pi * np.cumsum(f * scoop * vibrato * drift) / sr
    tone = np.sin(ph) + 0.16 * np.sin(2 * ph) + 0.07 * np.sin(3 * ph) + 0.03 * np.sin(4 * ph)
    e = np.minimum(1.0, t / 0.16) ** 1.5
    r = np.clip((dur + tail - t) / tail, 0, 1) ** 1.5
    e = e * r * (0.82 + 0.18 * np.sin(np.pi * np.clip(t / max(dur, 0.1), 0, 1)))
    br = bp(noise(n), f * 1.5, f * 5.5, sr) * (0.5 + 0.5 * np.exp(-t / 0.15)) * breath
    br2 = hp(noise(n), 2500, sr) * np.exp(-t / 0.06) * 0.15 * breath
    return (tone * 0.9 + br * 0.55 + br2) * e * vel


def koto(sr, f, dur=2.2, vel=1.0, bend=0.0):
    n = int(dur * sr)
    t = tt(n, sr)
    fb = f * (1 + bend * np.exp(-t / 0.05))
    ph = 2 * np.pi * np.cumsum(fb) / sr
    x = np.zeros(n)
    for k in range(1, 10):
        fk = k * np.sqrt(1 + 0.0003 * k * k)
        amp = 1.0 / k ** 1.25
        tau = 1.5 / (1 + 0.55 * (k - 1))
        x += amp * np.sin(ph * fk + k * 0.7) * np.exp(-t / tau)
    click = bp(noise(n), 1500, 6000, sr) * np.exp(-t / 0.004) * 0.6
    wood = lp(noise(n), 900, sr) * np.exp(-t / 0.02) * 0.5
    return (x + click + wood) * vel


def shamisen(sr, f, dur=0.5, vel=1.0):
    n = int(dur * sr)
    t = tt(n, sr)
    ph = 2 * np.pi * f * t
    x = np.zeros(n)
    for k in range(1, 15):
        amp = 1.0 / k ** 0.85
        x += amp * np.sin(ph * k + k) * np.exp(-t / (0.32 / (1 + 0.25 * k) + 0.04))
    x = np.tanh(2.8 * x) * 0.6  # sawari buzz
    thwack = bp(noise(n), 800, 4500, sr) * np.exp(-t / 0.006) * 1.1
    skin = lp(noise(n), 300, sr) * np.exp(-t / 0.03) * 0.8
    return (x + thwack + skin) * vel


def gong(sr, f, dur=3.0, vel=1.0):
    n = int(dur * sr)
    t = tt(n, sr)
    x = np.zeros(n)
    for i, r in enumerate([1.0, 1.52, 2.03, 2.58, 3.31, 4.12, 5.27, 6.4]):
        amp = 1.0 / (1 + 0.55 * i)
        tau = dur * 0.5 / (1 + 0.35 * i)
        for d in (0.0, 0.9 + 0.3 * i):
            x += amp * 0.5 * np.sin(2 * np.pi * (f * r + d) * t + i) * np.exp(-t / tau)
    x += hp(noise(n), 1500, sr) * np.exp(-t / 0.05) * 0.5
    return x * np.minimum(1.0, t / 0.01) * vel


def pluck_bell(sr, f, dur=2.5, vel=1.0):
    n = int(dur * sr)
    t = tt(n, sr)
    x = np.zeros(n)
    for r, a, tau in [(1.0, 1.0, 1.4), (2.76, 0.5, 0.8), (5.4, 0.25, 0.4), (8.9, 0.1, 0.2)]:
        x += a * np.sin(2 * np.pi * f * r * t) * np.exp(-t / tau)
    return x * np.minimum(1, t / 0.003) * vel


def horn(sr, f, dur=2.5, vel=1.0):
    """Deep ritual horn: detuned harmonic stack through a lowpass, slow swell."""
    n = int(dur * sr)
    t = tt(n, sr)
    x = np.zeros(n)
    for k in range(1, 12):
        for d in (-0.4, 0.5):
            x += np.sin(2 * np.pi * (f * k + d * k * 0.2) * t + k) / k ** 1.1
    x = lp(x, f * 6, sr, 2)
    env = env_ar(n, sr, dur * 0.35, dur * 0.4)
    x = np.tanh(x * 1.6) * env
    x += bp(noise(n), f * 2, f * 8, sr) * 0.15 * env
    return x * vel
