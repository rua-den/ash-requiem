# Kane and Ember & Rime: Blade Native

Approved Lab source: [cd189d3](https://github.com/rua-den/ash-asset-lab/tree/cd189d3987a05b9c663d0b4615b28054b538cd2c/godot_scratch/duals).
Original ASH game artwork; Asset Lab and ASH REQUIEM share the same Kane R4 JawPinned rig.
Kane and the V5/E mesh keep their existing provenance. No cameras, character geometry,
combat logic or external assets were moved over.

The exact `Animation` resource is authored by the Lab scene's built-in `--bake` with
Godot 4.8 stable. SHA-256 `43b2900a05a6edc9bc606d880f3a8fb16cab0441f651c6680a5c7d3a8593ce4f`.
195 bone tracks, 223 keys per track at 60 Hz, 3.7 seconds. The game samples this one
resource in five adjacent slices; source marks 17/33/50/66/86 at 30 fps align to each live
light attack's first active tick. No gameplay resource or guard clip is retimed. The artist's
same physical grip transforms are converted to the runtime mesh's local blade coordinates,
not mirrored, and kept at their approved offsets from the hand bones.

The production `.res` is written with `ResourceSaver.FLAG_COMPRESS`, SHA-256
`6b973b5e7b005f004f70f970fa5521972e1dac918c80a5d8ee85c4193c4b9236`.
Load-after-save verified identical key values, timestamps, marker list, track paths/types,
length and sampling step against the original text bake. The source `.tres` is not duplicated here.

The source is the previous `191b4ae` study plus a right-arm follow-through between
approved contact frame 50 and recovery frame 54.5. Direct comparison found
43,415/43,485 key values literally equal; the 70 differences are on the right
upper arm, forearm and hand only, sampled at frames 50.5–54.0. All seven marker
poses match exactly, including J3 and J4.
