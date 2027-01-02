# Veyr slagborn shells

The watch, weir and kiln husks are original ASH geometry: a cleft bone muzzle, mineral horns, a hollow rib cage, separate limbs and split feet. The watch carries swept horns, the shield bearer has upright hooked tines and the hammer bearer has a broad ram curl. These are static skinned meshes, not new AI or character rigs.

Rebuild on Godot 4.8: `godot --headless --path . --script res://tests/tools/authoring/bake_veyr_husks.gd`. The recipe measures the existing UAL rest skeleton. Only opaque solid triangles bound to the original weapon hand with the weapon finish are retained from each baked body. No donor head, costume, armor or guard buckler is included.

- Watch/weir sword: existing repo-baked Claymore, Quaternius, LowPoly Medieval Weapons (CC0 1.0). See `game/weapons/third_party/quaternius_medieval_weapons/PROVENANCE.txt` and the project third-party notices.
- Kiln maul: existing ASH-authored forged mesh, `_hammer()` in `tests/tools/authoring/enemy_model_bake.gd`. The weir tower shield is an unchanged ASH runtime prop.
- All still use the existing donor's 65-bone skeleton and animation library (Quaternius UAL Standard, CC0 1.0; see `THIRD_PARTY_NOTICES.md`). No new external assets, textures or samples.
