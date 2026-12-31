# Hosted native Godot ward comparison

[Workflow 52940326751](https://github.com/rua-den/ash-requiem/actions/runs/52940326751) SUCCESS; exact tested candidate `3d383b0ebf63365dd97f9a63ae129a49db3e9ba2` tree `2c3527ba44e8dc5adc41bb9ae3e296bcfc40c029`, exact RED `ddafbb5caacd2032169287361428b54f419d1411`. Godot 4.8 Linux X11/Xvfb, GL compatibility **llvmpipe CPU rendering**, not hardware FPS, not Windows. All candidate center-pocket visual checks 141/141 at both normal resolutions with real pause/resize/restore. RED A PASS and B intentional FAIL at each resolution, matching headless traces. Old B actual K damage 28; new B actual K no damage. 96 raw PNGs verified against [frame hashes](frame-hashes.txt) (43 each 720/1080, 10 at 960x540). Full ZIP [hosted artifact](https://github.com/rua-den/ash-requiem/actions/runs/52940326751/artifacts/18320355856), 165348690 bytes SHA-256 `b1c1cb9f407a23b9d3930fad464780309f14362d21bc505c6c8f4dac398dc821`, expiry 7 Jan 2027; CRC and SHA checked after download. Native screenshots are actual gameplay; selected durable previews below re-encoded from raw PNG to WebP quality84, same pixel dimensions, no retouch or content changes. No side-pocket render claim (side-pocket physical checks in focused headless matrix).

| Frame | Source raw PNG |
|---|---|
| [RED A 720 contact](gallery/before-720-A-contact.webp) | red-720-A/1-A-contact.png |
| [RED B 720 contact](gallery/before-720-B-contact.webp) | red-720-B/1-B-contact.png |
| [GREEN A 720 contact](gallery/after-720-A-contact.webp) | candidate-720/1-A-contact.png |
| [GREEN B 720 refused](gallery/after-720-B-refused.webp) | candidate-720/1-B-closed-after-strike.png |
| [GREEN A 720 frozen shard](gallery/after-720-A-freeze.webp) | candidate-720/1-A-freeze.png |
| [GREEN D 1080 re-entry contact](gallery/after-1080-D-contact.webp) | candidate-1080/1-D-contact.png |
| [GREEN E 1080 side exit contact](gallery/after-1080-E-contact.webp) | candidate-1080/1-E-contact.png |
| [GREEN E 540 resize](gallery/after-540-E-resize.webp) | candidate-1080/1-E-resized.png |

Actual fixed normal camera. Logs retained for each tested path, [candidate 720](candidate-720.log), [1080](candidate-1080.log). This is runtime capture, not owner personal viewing, human playtime or hardware acceptance. Temporary workflow was removed from integration branch after dispatch; it never enters main.
