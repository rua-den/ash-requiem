"""Offline renderer for all ASH REQUIEM audio. Needs numpy + scipy.

    python game/audio/tools/generate_audio.py [sfx|music|all]

Everything is synthesised from scratch (no samples, no third-party audio). Output:
  game/audio/sfx/*.wav    32 kHz mono 16-bit
  game/audio/music/*.wav  22.05 kHz mono 16-bit (loop stems + stings)
Output is deterministic (fixed seeds).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.normpath(os.path.join(HERE, ".."))


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("sfx", "all"):
        import gen_sfx
        gen_sfx.render(os.path.join(ROOT, "sfx"))
    if what in ("music", "all"):
        import gen_music
        gen_music.render(os.path.join(ROOT, "music"))


if __name__ == "__main__":
    main()
