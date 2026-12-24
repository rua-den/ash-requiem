"""Rebuilds every sound and music file of the game from the recorded downloads and the project synthesis.

    python game/audio/tools/build_audio.py [sfx|music|all] --dl <directory> [--fetch]

`sources.json` lists each download (URL, SHA-256). `--fetch` downloads what is missing into <directory>/<key>/ and
unpacks archives; every file is checked against its recorded hash. Downloads are data only: nothing in them is run.
Needs numpy, scipy, py7zr (one archive is 7z) and ffmpeg on PATH. Rights and credits: ../PROVENANCE.md.
"""
import argparse
import hashlib
import json
import re
import subprocess
import sys
import urllib.request
import wave
import zipfile
from fractions import Fraction
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.ndimage import minimum_filter1d, uniform_filter1d

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import gen_sfx as G  # noqa: E402  (synthesis layers)
import synth as S  # noqa: E402

AUDIO = HERE.parent
SR = 44100
SOURCES = json.loads((HERE / "sources.json").read_text(encoding="utf-8"))

## name -> (source, start s, end s (None = the whole file, already a loop), crossfade s, target LUFS)
MUSIC = {
    "menu": ("mus_menu", 0.0, 80.0, 2.0, -19.0),
    "calm": ("mus_calm", 10.0, 150.0, 3.0, -22.0),
    "battle": ("mus_battle", 0.0, None, 0.0, -18.0),
    "elite": ("mus_elite", 25.0, 146.0, 1.5, -17.0),
    "boss_varkhan": ("mus_varkhan", 30.0, 188.0, 2.0, -17.0),
    "boss_kagari": ("mus_kagari", 0.5, 186.0, 1.5, -17.0),
    "boss_morthis": ("mus_morthis", 18.0, 98.0, 2.5, -17.0),
}


# ---------------------------------------------------------------- files

def fetch(dl: Path) -> None:
    for key, src in SOURCES.items():
        folder = dl / key
        target = folder / src["file"]
        if not target.exists():
            folder.mkdir(parents=True, exist_ok=True)
            request = urllib.request.Request(src["url"], headers={"User-Agent": "generic-asset-fetcher/1.0"})
            with urllib.request.urlopen(request, timeout=300) as response:
                target.write_bytes(response.read())
    for key, src in SOURCES.items():
        archive = dl / key / src["file"]
        if archive.suffix not in (".zip", ".7z") or (dl / key / "x").exists():
            continue
        if archive.suffix == ".zip":
            with zipfile.ZipFile(archive) as z:
                z.extractall(dl / key / "x")
        else:
            import py7zr
            with py7zr.SevenZipFile(archive) as z:
                z.extractall(dl / key / "x")


def verify(dl: Path) -> None:
    for key, src in SOURCES.items():
        digest = hashlib.sha256((dl / key / src["file"]).read_bytes()).hexdigest()
        if digest != src["sha256"]:
            sys.exit(f"{key}: SHA-256 differs from sources.json")


def decode(path: Path, channels: int) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", str(channels), "-ar", str(SR),
                          "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(np.float64).reshape(-1, channels)


def limit(x: np.ndarray, ceiling: float = 0.89) -> np.ndarray:
    """Look-ahead peak limiter for (frames, channels): never exceeds the ceiling, no hard clipping."""
    peak = np.abs(x).max(axis=1)
    gain = np.minimum(1.0, ceiling / np.maximum(peak, 1e-9))
    hold = int(0.006 * SR) | 1
    gain = uniform_filter1d(minimum_filter1d(gain, hold * 2 + 1), hold)
    return x * gain[:, None]


# ---------------------------------------------------------------- music

def lufs(x: np.ndarray) -> float:
    out = subprocess.run(["ffmpeg", "-nostats", "-f", "f32le", "-ar", str(SR), "-ac", str(x.shape[1]), "-i", "-",
                          "-af", "ebur128", "-f", "null", "-"], input=x.astype(np.float32).tobytes(),
                         capture_output=True, check=True).stderr.decode()
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", out)[-1])


def onsets(x: np.ndarray, hop: int = 512) -> np.ndarray:
    mono = x.mean(axis=1)
    _f, _t, z = signal.stft(mono, SR, nperseg=1024, noverlap=1024 - hop, boundary=None)
    mag = np.log1p(20 * np.abs(z))
    return np.maximum(np.diff(mag, axis=1), 0).sum(axis=0)


def best_end(x: np.ndarray, start: int, end: int, hop: int = 512) -> int:
    """The end near `end` whose following rhythm matches the rhythm after `start`, so the loop lands on the beat."""
    span = int(4.0 * SR)
    head = onsets(x[start:start + span])
    head = head - head.mean()
    lo = end - int(2.0 * SR)
    tail = onsets(x[lo:end + int(2.0 * SR) + span])
    scores = []
    for k in range(len(tail) - len(head)):
        part = tail[k:k + len(head)] - tail[k:k + len(head)].mean()
        scores.append(float(np.dot(head, part)) / (np.linalg.norm(head) * np.linalg.norm(part) + 1e-9))
    return lo + int(np.argmax(scores)) * hop


def make_loop(x: np.ndarray, start_s: float, end_s, fade_s: float) -> np.ndarray:
    """x[start:end], with the material that followed `end` faded out over the head: last sample -> first is the
    original waveform continuing, so the loop point cannot click."""
    if end_s is None:
        return x
    start = int(start_s * SR)
    n = int(fade_s * SR)
    end = best_end(x, start, int(end_s * SR))
    out = x[start:end].copy()
    t = np.linspace(0.0, 1.0, n)[:, None]
    out[:n] = x[end:end + n] * np.cos(t * np.pi / 2) + out[:n] * np.sin(t * np.pi / 2)
    return out


def encode(path: Path, x: np.ndarray, target: float) -> None:
    for _ in range(2):  # the limiter takes a little loudness back
        x = limit(x * 10 ** ((target - lufs(x)) / 20))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    "-c:a", "libvorbis", "-q:a", "4", str(path)], input=x.astype(np.float32).tobytes(), check=True)


def fades(x: np.ndarray, in_s: float, out_s: float) -> np.ndarray:
    x = x.copy()
    a, b = int(in_s * SR), int(out_s * SR)
    x[:a] *= np.linspace(0, 1, a)[:, None]
    x[-b:] *= (np.linspace(1, 0, b) ** 2)[:, None]
    return x


def render_music(dl: Path) -> None:
    out = AUDIO / "music"
    out.mkdir(exist_ok=True)
    for name, (key, start, end, fade, target) in MUSIC.items():
        x = make_loop(decode(dl / key / SOURCES[key]["file"], 2), start, end, fade)
        encode(out / f"{name}.ogg", x, target)
        print(f"music {name}: {len(x) / SR:.1f} s")
    # Victory: the opening of the intro theme. Death: a low choir chord under a gong.
    victory = decode(dl / "sting_src_victory" / SOURCES["sting_src_victory"]["file"], 2)[:int(6.5 * SR)]
    encode(out / "sting_clear.ogg", fades(victory, 0.005, 2.5), -17.0)
    choir = decode(dl / "mus_menu" / SOURCES["mus_menu"]["file"], 2)[int(44 * SR):int(49 * SR)]
    choir = np.stack([pitch(choir[:, c], 0.79) for c in range(2)], axis=1)
    gong = pitch(decode(dl / "sfx100" / "x" / "gong_01.ogg", 1)[:, 0], 0.55)
    length = max(len(choir), len(gong))
    death = np.zeros((length, 2))
    death[:len(choir)] += fades(choir, 0.25, 3.0) * 0.8
    death[:len(gong)] += gong[:, None] / np.abs(gong).max() * 0.55
    encode(out / "sting_death.ogg", fades(death, 0.002, 2.0), -18.0)


# ---------------------------------------------------------------- sound effects

def pitch(x: np.ndarray, rate: float) -> np.ndarray:
    """Tape-style: rate < 1 is lower and longer."""
    ratio = Fraction(1.0 / rate).limit_denominator(100)
    return signal.resample_poly(x, ratio.numerator, ratio.denominator)


class Bank:
    def __init__(self, dl: Path):
        self.dl = dl

    def get(self, rel: str, rate: float = 1.0, lowpass: float = 0.0, highpass: float = 0.0, dur: float = 0.0):
        """A recording, silence trimmed off the front (so every hit starts at once), peak 1."""
        x = decode(self.dl / rel, 1)[:, 0]
        x = x[max(int(np.argmax(np.abs(x) > 0.08 * np.abs(x).max())) - int(0.002 * SR), 0):]
        x = pitch(x, rate) if rate != 1.0 else x
        if dur:
            x = x[:int(dur * SR)]
        if lowpass:
            x = S.lp(x, lowpass, SR)
        if highpass:
            x = S.hp(x, highpass, SR)
        n = min(len(x), int(0.01 * SR))
        x = x.copy()
        x[-n:] *= np.linspace(1, 0, n)
        return x / (np.abs(x).max() + 1e-9)


def synth_layer(make, seed: int) -> np.ndarray:
    S.seed(seed)
    x = make()
    return signal.resample_poly(x, 441, 320) / (np.abs(x).max() + 1e-9)


def mix(peak: float, *layers, drive: float = 1.2, limit_s: float = 0.0) -> np.ndarray:
    """layers: (signal, gain[, delay s]). Soft saturation for weight, then the peak is set."""
    n = max(len(l[0]) + int((l[2] if len(l) > 2 else 0.0) * SR) for l in layers)
    out = np.zeros(n)
    for layer in layers:
        at = int((layer[2] if len(layer) > 2 else 0.0) * SR)
        out[at:at + len(layer[0])] += layer[0] * layer[1]
    out = np.tanh(out / np.abs(out).max() * drive)
    if limit_s:
        out = out[:int(limit_s * SR)]
    a, b = 16, min(len(out), int(0.03 * SR))
    out[:a] *= np.linspace(0, 1, a)
    out[-b:] *= np.linspace(1, 0, b)
    return out / np.abs(out).max() * peak


def all_sfx(dl: Path) -> dict:
    b = Bank(dl)
    y = synth_layer
    swish = lambda i, **k: b.get(f"swishes/x/swishes/swish-{i}.wav", **k)
    blade = lambda i, **k: b.get(f"sword_atk/x/sword - StarNinjas/sword.{i}.ogg", **k)
    clash = lambda i, **k: b.get(f"sword_clash/x/sword_clash.{i}.ogg", **k)
    edge = lambda i, **k: b.get(f"weapons/x/sfx/sword-knife-clash-{i:02d}.wav", **k)
    thwack = lambda i, **k: b.get(f"thwack/x/PCM/thwack-{i:02d}.wav", **k)
    crack = lambda i, **k: b.get(f"cracks/x/Deep Break {i}.wav", **k)
    brk = lambda n, **k: b.get(f"breakfall/x/bfh1_{n}.ogg", **k)
    cc = lambda n, **k: b.get(f"sfx100/x/{n}.ogg", **k)
    rpg = lambda n, **k: b.get(f"rpgpack/x/RPG Sound Pack/{n}.wav", **k)
    wet = lambda **k: b.get("squish/squishsplat_impact.mp3", **k)
    step = lambda n, **k: b.get(f"steps/x/Fantozzi-footsteps/flac/Fantozzi-Stone{n}.flac", **k)
    tiny = lambda n, **k: b.get(f"tiny/x/sfx-cc0/{n}.wav", **k)
    out = {}

    for i, (s, m) in enumerate([(1, 6), (3, 3), (5, 4), (9, 7)]):
        out[f"swing_light_{i + 1}"] = mix(0.62, (swish(s, rate=0.9), 1.0), (blade(m, highpass=2500, dur=0.3), 0.22),
                                          (y(lambda: G.swing("light", i % 3), 100 + i), 0.35))
    for i, (s, m) in enumerate([(7, 4), (8, 3), (9, 6)]):
        out[f"swing_heavy_{i + 1}"] = mix(0.85, (swish(s, rate=0.68), 1.0), (y(lambda: G.swing("heavy", i), 110 + i), 0.8),
                                          (blade(m, rate=0.8, highpass=1800, dur=0.45), 0.22, 0.04), drive=1.5)
    for i, s in enumerate([7, 4]):
        out[f"swing_finish_{i + 1}"] = mix(0.88, (swish(s, rate=0.6), 1.0), (y(lambda: G.swing("finish", i), 120 + i), 0.8),
                                           (rpg(f"battle/sword-unsheathe{i + 2}", rate=0.85), 0.3, 0.08), drive=1.6)

    for i, t in enumerate([3, 2, 6, 7]):
        out[f"hit_flesh_light_{i + 1}"] = mix(0.74, (thwack(t), 0.9), (wet(rate=1.0 + 0.1 * i), 0.55, 0.006),
                                              (y(lambda: G.hit_flesh(False, i % 3), 130 + i), 0.8), drive=1.6)
    for i, (t, c) in enumerate([(5, 1), (8, 2), (4, 8)]):
        out[f"hit_flesh_heavy_{i + 1}"] = mix(0.92, (thwack(t, rate=0.75), 0.9), (crack(c, rate=1.15, dur=0.4), 0.55),
                                              (wet(rate=0.8), 0.6, 0.01), (y(lambda: G.hit_flesh(True, i % 2), 140 + i), 1.0),
                                              drive=1.9)
    for i, (m, c) in enumerate([("02", 2), ("04", 4), ("05", 5)]):
        out[f"hit_armor_{i + 1}"] = mix(0.82, (brk(f"metal_hit_{m}"), 1.0), (clash(c, rate=0.8, dur=0.3), 0.4),
                                        (thwack(3, lowpass=900), 0.45), (y(lambda: G.clank(False, i), 150 + i), 0.35),
                                        drive=1.5)
    for i, (m, c) in enumerate([("metal_07", 6), ("metal_10", 8)]):
        out[f"hit_armor_heavy_{i + 1}"] = mix(0.92, (cc(m, rate=0.75), 0.8), (brk("metal_hit_06", rate=0.7), 1.0),
                                              (clash(c, rate=0.65, dur=0.5), 0.35), (thwack(5, rate=0.6, lowpass=600), 0.8),
                                              (y(lambda: G.clank(True, i), 160 + i), 0.45), drive=1.8)
    for i, (m, r) in enumerate([("05", 0.7), ("01", 0.62)]):
        out[f"hit_armored_clank_{i + 1}"] = mix(0.85, (brk(f"metal_hit_{m}", rate=r, lowpass=3600), 1.0),
                                                (y(lambda: G.clank(False, 2 + i, dull=True), 170 + i), 0.7), drive=1.4)

    out["perfect_guard"] = mix(0.92, (y(G.perfect_guard, 200), 1.0), (tiny("sword-clash-01"), 0.6),
                               (brk("metal_hit_01"), 0.3), drive=1.2)
    for i, c in enumerate([2, 4, 5]):
        out[f"guard_block_{i + 1}"] = mix(0.84, (clash(c, dur=0.4), 0.75), (brk("metal_hit_03", rate=0.8), 0.4),
                                          (y(lambda: G.guard_block(i), 210 + i), 0.9), drive=1.5)
    for i, s in enumerate([2, 3, 6]):
        out[f"dodge_{i + 1}"] = mix(0.56, (swish(s, rate=0.72, lowpass=4500), 0.8), (rpg("inventory/cloth", rate=1.2, dur=0.25), 0.4),
                                    (y(G.dodge, 220 + i), 0.55))
    out["dash"] = mix(0.72, (y(G.dash, 230), 1.0), (swish(8, rate=0.52), 0.6), (rpg("inventory/cloth-heavy", dur=0.3), 0.3))
    out["issen_draw"] = mix(0.88, (rpg("battle/sword-unsheathe5"), 0.9), (y(G.issen_draw, 240), 0.8),
                            (tiny("seax-unsheathe-01"), 0.5))
    out["issen_ring"] = mix(0.93, (y(G.issen_ring, 250), 1.0), (clash(3, dur=0.6), 0.5), (tiny("sword-clash-02"), 0.3))

    # Tells: the synthesised shapes stay the signature, so each is still the sound the player has learnt.
    out["windup_cue"] = mix(0.34, (y(G.windup_cue, 300), 1.0), (rpg("inventory/cloth", rate=1.5, dur=0.2), 0.2), drive=1.0)
    out["unblockable_cue"] = mix(0.95, (y(G.unblockable_cue, 310), 1.0), (cc("gong_01", rate=0.6), 0.3),
                                 (cc("gong_01", rate=0.6), 0.25, 0.2), drive=1.2, limit_s=1.6)
    out["unblockable_ping"] = mix(0.72, (y(G.unblockable_ping, 320), 1.0), drive=1.0)
    out["morthis_tell"] = mix(0.74, (y(G.morthis_tell, 330), 1.0), (cc("bell_01", rate=0.56), 0.3), drive=1.0, limit_s=0.95)

    out["posture_break"] = mix(0.95, (y(G.posture_break, 400), 1.0), (brk("metal_hit_02", rate=0.55), 0.7),
                               (brk("rock_breaking_01", rate=0.85, dur=0.7), 0.4), (cc("gong_01", rate=0.7), 0.45), drive=1.6)
    for i, (c, r) in enumerate([(2, "rock_falling_02"), (4, "rock_falling_05"), (8, "wood_falling_01")]):
        out[f"enemy_death_{i + 1}"] = mix(0.78, (y(G.enemy_death, 410 + i), 1.0), (crack(c, rate=0.85), 0.6),
                                          (brk(r, rate=0.8, dur=0.8), 0.35, 0.12), drive=1.4)
    for i, t in enumerate([4, 9, 5]):
        out[f"player_hurt_{i + 1}"] = mix(0.86, (thwack(t, rate=0.7), 0.7), (y(G.player_hurt, 420 + i), 1.0),
                                          (rpg("inventory/armor-light", rate=0.85, dur=0.35), 0.3), drive=1.5)
    out["player_death"] = mix(0.9, (y(G.player_death, 430), 1.0), (cc("gong_01", rate=0.45), 0.4),
                              (brk("metal_falling_02", rate=0.75), 0.25, 0.35))
    for i, n in enumerate(["L1", "R1", "L2", "R2", "L3", "R3"]):
        out[f"footstep_{i + 1}"] = mix(0.32, (step(n, rate=0.88, lowpass=6000), 1.0),
                                       (y(lambda: G.footstep(i % 4), 440 + i), 0.45), drive=1.0, limit_s=0.22)

    out["wave_start"] = mix(0.95, (y(G.wave_start, 500), 1.0), (cc("gong_01", rate=0.5), 0.35), drive=1.3)
    out["elite_arrival"] = mix(0.95, (y(G.elite_arrival, 510), 1.0), (cc("gong_01", rate=0.4), 0.4),
                               (rpg("NPC/giant/giant1", rate=0.7, lowpass=2000), 0.25, 0.5), drive=1.3)
    out["ui_hover"] = mix(0.28, (y(G.ui_hover, 600), 0.7), (tiny("knife-sheathe-01", dur=0.09, highpass=2500), 0.5), drive=1.0)
    out["ui_confirm"] = mix(0.55, (y(G.ui_confirm, 610), 1.0), (rpg("battle/sword-unsheathe", highpass=1500, dur=0.45), 0.2),
                            drive=1.0)
    out["ui_back"] = mix(0.45, (y(G.ui_back, 620), 1.0), (rpg("inventory/cloth", dur=0.2), 0.2), drive=1.0)
    out["dodge_empty"] = mix(0.4, (y(G.dodge_empty, 630), 1.0), drive=1.0)

    out["bow_shot_1"] = mix(0.72, (cc("spring_03", rate=0.55, dur=0.2), 0.45), (thwack(2, highpass=300), 0.6),
                            (swish(2, rate=1.25), 0.8, 0.02), (tiny("arrow-feathers-01", dur=0.2), 0.35, 0.03))
    out["bow_shot_2"] = mix(0.72, (cc("spring_03", rate=0.62, dur=0.2), 0.45), (thwack(3, highpass=300), 0.6),
                            (swish(6, rate=1.3), 0.8, 0.02), (tiny("arrow-feathers-01", rate=0.9, dur=0.2), 0.35, 0.03))
    out["bow_draw"] = mix(0.45, (b.get("weapons/x/sfx/quiver-leather-squeeze-03.wav", rate=0.8, dur=0.35), 1.0),
                          (b.get("weapons/x/sfx/sheath-squeeze-02.wav", rate=0.7, dur=0.35), 0.6, 0.05), drive=1.0)
    for i, s in enumerate([3, 9]):
        out[f"whip_{i + 1}"] = mix(0.74, (swish(s, rate=0.65), 0.8), (rpg(f"inventory/chainmail{i + 1}", rate=0.9, dur=0.35), 0.45),
                                   (thwack(1, highpass=2500, dur=0.08), 0.6, 0.11 + 0.02 * i), drive=1.3)

    out["thread_cut"] = mix(0.72, (y(G.thread_cut, 700), 1.0), (cc("spring_02", rate=1.3, dur=0.45), 0.4),
                            (edge(7, highpass=2000, dur=0.2), 0.3), drive=1.2)
    out["thread_rise"] = mix(0.5, (y(G.thread_rise, 710), 1.0), (b.get("weapons/x/sfx/sheath-squeeze-04.wav", rate=0.6, dur=0.6), 0.35, 0.1),
                             drive=1.0, limit_s=0.85)
    out["morthis_toll"] = mix(0.92, (y(G.morthis_toll, 720), 1.0), (cc("bell_03", rate=0.34), 0.45),
                              (cc("gong_01", rate=0.45), 0.35), limit_s=3.2)
    out["kagari_still"] = mix(0.55, (y(G.kagari_still, 730), 1.0), (cc("bell_01", rate=1.0, highpass=2000), 0.08, 0.4),
                              drive=1.0, limit_s=1.15)
    return out


def render_sfx(dl: Path) -> None:
    out = AUDIO / "sfx"
    out.mkdir(exist_ok=True)
    for name, x in all_sfx(dl).items():
        assert np.max(np.abs(x)) <= 0.97, name
        with wave.open(str(out / f"{name}.wav"), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(SR)
            f.writeframes(np.round(x * 32767).astype("<i2").tobytes())
        print(f"sfx {name}: {len(x) / SR:.2f} s")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("what", nargs="?", default="all", choices=["sfx", "music", "all"])
    parser.add_argument("--dl", type=Path, required=True)
    parser.add_argument("--fetch", action="store_true")
    args = parser.parse_args()
    if args.fetch:
        fetch(args.dl)
    verify(args.dl)
    if args.what in ("sfx", "all"):
        render_sfx(args.dl)
    if args.what in ("music", "all"):
        render_music(args.dl)


if __name__ == "__main__":
    main()
