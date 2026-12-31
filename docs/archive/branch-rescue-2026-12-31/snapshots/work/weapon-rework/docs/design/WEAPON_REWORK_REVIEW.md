# ASH REQUIEM · Combined weapon test

**Test branch only.** Both weapons are equipped, not library thumbnails. No changes to combat actions, balance, animation clips or hitboxes; neither main is modified.

| Select in Loadout | Included visual | Fitting |
| --- | --- | --- |
| Vesper / katana | [Asset Lab Final Fit at 0233f985](https://github.com/rua-den/ash-asset-lab/commit/0233f9854442fbc400f9034327186b5fdbc255b9), GLB SHA-256 `7817d7ccaedc8c6bee38393f79506953122c2a8bae176da0472638176fc7f4c1` | Existing grip/trail adapter and six game shader materials retained. |
| MOON / gauntlets | [MOON visual correction R02](https://github.com/rua-den/ash-asset-lab/tree/work/moon-visual-correction-r01), GLB SHA-256 `ae9302a601eedcd561ca05676d8c0132a43c8921e6cd68a8549552b515183159` | FistL/R on old FistModel, ShinL/R on ShinShell, FootL/R on FootShell. Both original character boots stay visible; when equipped on Ronin, only the two *old outer shin plates* hide and they return on switch. No replica boot, heel or sole. |

## Local test

Open the project in Godot 4.8, let it import, then **F5 → TRAINING → Ronin → Loadout**. Select the katana and MOON in the two weapon slots, confirm, then **Tab** to switch (default keyboard binding). With MOON active, press light attack at successive combo links to see jab, cross, kick and spin finisher; then run and jump. Set the game keyboard bindings as usual. No Blender build, asset ZIP or release download is required.

## Scope of verification

Both GLBs were exercised by the Linux Godot 4.8 headless fixture and MOON was also captured natively in Compatibility rendering. Native material inspection takes stills with VFX hidden only during that shot; the standalone game does not suppress combat effects.

Reproduce the mount check with `godot --headless --path . --script res://tests/playtest/moon_mounts_smoke.gd`. Scope also included existing gear fit, loadout, gauntlet body/chain, weapon content/visual/switch plus a Vesper Final Fit comparison. This is not full production QA, a Windows/FPS signoff or an exact art match. In 225 sampled native MOON poses, right shin/foot surface contact occurred in 13/225 frames (R01: 16); left gauntlet/shin contact occurred in 1/225 frames (R01: 2). No guarantee of globally clip-free animation. See the asset branch for the reviewed visuals.


**R02 art only:** crisper bevels and silver claw ridgelines; restrained inset gold; all three plates taper over the existing stock boot. Vesper GLB, character assets, weapon adapter, animations and gameplay remain unchanged.
