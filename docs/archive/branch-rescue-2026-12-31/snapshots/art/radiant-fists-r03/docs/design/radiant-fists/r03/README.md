# Radiant Fists • Hands of the Last Sun r03

**Standalone visual draft for owner review. This branch does not integrate the asset into the game or change gameplay.** Applies to the existing `gauntlets` weapon. No public build or release.

![Matched r02 / r03 visual comparison in Godot](Radiant-Fists-r03-Shape-Compare.jpg)

## Editable art
- [Blender source](Hands-of-the-Last-Sun-r03.blend). Authored in Blender 4.5.18 LTS (4b433dc91dcc). Open it in Material Preview. For edit-origin geometry, hide **Showcase** and unhide **Last Sun • fitting origins**.
- [GLB](Hands-of-the-Last-Sun-r03.glb). Six render-only mesh parts: `FistR`, `FistL`, `ShinR`, `ShinL`, `FootR`, `FootL`. Both hands and both sides of the shin and ankle/toe armor are included. Four lower-leg meshes are unchanged from r02. No new rig, player animation, hitbox, particles, external textures, or additional weapon.
- Compared with r02, the back of the hand and knuckle guard read as one rounded forging with a continuous low ridge, a thin etched sun, and separate dark fingers below it. Basalt steel and dusk gold remain the palette.

## Review evidence and limitations
- Native Godot 4.8 Linux Compatibility preview from ASH REQUIEM source `7079ae92273aba351137e1fc3b6c00d9e08b92fa`; experimental mesh shown only under existing fitted mounts in memory. Native Blender reopened the editable r03 successfully.
- Stock Ronin pose, camera, original charge halo: idle, light 1 active at tick 6, heavy charge level 1 at tick 10. In those matched states [all six anchor transforms are identical](pose-parity.json); the four shin/foot meshes also match r02. The preview harness reported 9/9 assertions. This is not all-frame clipping clearance or hardware performance evidence.
- 7,720 solid triangles vs 6,768 in r02. No optimization pass, production material binding, game build inclusion, Windows playtest or FPS sign-off. If the owner later approves integration, check polygon budget and fit on the actual gameplay rig before any release decision.

## Provenance
The six draft meshes and their materials are original artwork made for ASH REQUIEM, from the r02 authoring file (SHA-256 `a2183c2a453d80f33dc1e486f14c16c957180535d2648cbb9b3543b52fe762a7`). No third-party asset bytes are redistributed in the design files. The screenshot depicts the game's existing Ronin, including the Quaternius Superhero Male and UAL Standard motion under CC0 1.0, with ASH-authored generated armor. Prior source, license, and attribution: [Third-party notices](../../../../THIRD_PARTY_NOTICES.md#quaternius-superhero--universal-animation-library-standard-cc0) and [asset manifest](../../../asset_manifest.csv).
