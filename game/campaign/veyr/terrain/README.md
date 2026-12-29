# Veyr R03 terrain

`layout.gd` builds one map in metre space. Stage 1 is the Ash Field, Causeway, Aqueduct, North Weir and courtyard. Stage 2 is the Bellfoundry, vault and banner court. North is local −Z. The layout exposes local, floor-height points and `Marker3D` children under `Anchors`. The encounter ID is preserved in each marker’s `veyr_id` metadata and in `points`. The map controller owns gates and encounter activation.

| Connection | Clear deck width | Markers |
| --- | ---: | --- |
| Aqueduct to courtyard | 6.4 m | `court_a` |
| North Weir to courtyard | 6.4 m | `court_b` |
| North Weir bridge | 4.6 m | `bridge_gate`, `bridge_winch_forward`, `bridge_winch` |
| Courtyard shortcut | 4.6 m | `shortcut_gate`, `shortcut_gate_court`, `shortcut_winch` |
| Foundry vault entrance | 5.6 m | `vault_gate`, `vault_winch` |
| Red door approach | 6.0 m | `red_door`, `boss_entry` |

`path(id)` supplies waypoints through junctions. `A` and `B` run from CPR to CP1. `shortcut` runs from CP1 to CPR. `wheel_access` branches from A3 to T04. `approach`, `forge`, `vault` and `boss` cover the other playable connections. The terrain smoke runs the production motor along each route in both directions, checks floor and marker placement, tests jump and dodge clearance, and casts layer-one projectile rays against the teaching pillars.

## Physical cross-sections (R03 map revision)

`section_paths.gd` authors each changing deck as descending Z stations: centre X, floor Y, Z, full width. The ashfield slumps west around a fallen drum; the west canal loses its east bank while the opposing weir climbs two offset shoulders and crosses the reservoir. The forge apron rises to a flat hammer station at 9.3 m; the banner court stays flat with chamfered corners. Collision, parapets, jump fences, engravings, spawn and retry anchors use these stations. Reflected A/B spawns sample the **destination** section. The vault, T04 side landing and gate mouths retain their original axes. No Blender module was regenerated: this revision edits runtime assembly, not generated glTFs.

## Art source

All sixteen glTF modules are original Veyr assets made with Blender. [The Blender generator](authoring/build_modules.py) is the editable source for their geometry, materials, pivots and export. It uses Blender primitives and authored meshes without external assets. Regenerate with Blender 4.3 or later.

```sh
blender --background --factory-startup --python game/campaign/veyr/terrain/authoring/build_modules.py
GODOT_BIN=godot python scripts/run_smokes.py veyr_terrain
```

Godot assembles the meshes with material weathering, route engravings, a bell inlay, lights and fog. The blockout bodies remain the authoritative collision for decks, ramps, parapets and cover. Scenery beyond the parapets supplies depth around the navigable terrain.

The preview tool uses the production camera and Kane. Run it with a Linux display to save static 720p and 1080p images at the fork, Aqueduct, North Weir, courtyard, Bellfoundry and banner court. Pass `-- --blockout` to review the terrain without the decorative modules and floor engravings. Captures are saved under `.agent-work/previews/`.

```sh
godot --path . --fixed-fps 60 --rendering-method gl_compatibility --audio-driver Dummy \
  --script tests/tools/veyr_terrain_capture.gd
```
