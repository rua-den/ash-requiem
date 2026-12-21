# Kane R4 · Ash Side Graphite
Optional Kane skin. Exact artist handoff: [rua-den/ash-asset-lab@0d171ab](https://github.com/rua-den/ash-asset-lab/tree/0d171ab6d9b3179e80720ca229693446c660b8ea/input/kane/r4/Kane-Godot/KaneR4). Original authored R4 costume, face/hair, side-lock colours and material pass for ASH REQUIEM; project use requested by owner on 2026-12-21. No reference board, donor tool or gallery shipped. No new design or generated concept added. Quaternius base and UAL1; ambientCG and Poly Haven material sources: see notices below and THIRD_PARTY_NOTICES.md.

The upstream glTF references the complete parent Kane-R4.glb as a byte buffer, plus the incremental Kane-Rework.bin and three external maps. We repack only the **referenced buffer views** into 4 MiB-sized groups and embed the exact three published texture bytes. No re-encoding, mesh/weight/key/clip/morph/material edits or copied cameras. The upstream glTF's skeleton, all 45 animation channels/clips, and all accessor/block contents are preserved. Godot imports at the same settings as the existing authored R34.

Source SHA-256 (before byte-equivalent repack):
- `d06d13cda4fd3f5581fa46866bb2b5f364bbbefbbd71a9f507723c51b8a38d5b` Kane-Rework.gltf
- `c14c2c6d9d2567574001d0093280373fffee56c227d3dd8be04103d9a3104be9` Kane-Rework.bin
- `2b51898f599e32e17302d5244a4fb0d0d92532d30dfdc4aaedac82b634ff6d68` Kane-R4.glb
- `0f21d69926f07320485b05479f8fc958b86cbd4b8f903825274bed31927ccb61` RW-KaneFace.jpg
- `a4af03417219fc0e5bd8cc2c030eb035a53187362b1273657ac82dca44b0e5d5` RW-KaneHair.jpg
- `b7fd0f710419af8c72f1d1b02256322388aa1e49893187bb4bdb816a143a16c8` RW-KaneArmorGilt.png

Quaternius sources:

Quaternius - Superhero Male + Universal Animation Library (UAL1 Standard)

Author:   Quaternius (https://quaternius.com)
Sources:  https://quaternius.com/packs/universalanimationlibrary.html (Standard tier, CC0)
          https://godotengine.org/asset-library/asset/5235 (Godot Asset Library, "Quaternius_IK_Rigged", CC0)
          https://codeberg.org/jamesonBradfield/Quaternius_IK_Rigged_with_animations at commit 5c4dae72e49ad4e5959571e00a25d3d872cacba5
License:  CC0 1.0 Universal, https://creativecommons.org/publicdomain/zero/1.0/ (repository LICENSE.txt shipped next to this file)
Verified: 2026-12-11. Pack page, asset library entry and repository LICENSE all state CC0.

Kagari V2 PBR scan inputs

All listed maps are available under CC0 1.0 Universal.
https://creativecommons.org/publicdomain/zero/1.0/legalcode

Leather037 and Metal032 — ambientCG (Lennart Demes).
https://ambientcg.com/a/Leather037
https://ambientcg.com/a/Metal032
Mirror: https://github.com/PolyMarsDev/Furry-Friend/tree/94a575e00b6db2180832f9c11efadc0c9648f0bf/Assets/Texture
CC0 notices and original referenced map names are included in the accompanying USD manifests.

Fabric054 — ambientCG (Lennart Demes).
https://ambientcg.com/a/Fabric054
Mirror: https://github.com/corishdev/memory-palace/tree/8a1498085afe4d8aedee9987787f0ad91f6329bc/textures/fabric_054
CC0 notice and original referenced map names are included in Fabric054.usda.

Rough Linen — Rico Cilliers and colormass, Poly Haven.
https://polyhaven.com/a/rough_linen
Maps: https://github.com/Crystalclear9/SandBoxSim/tree/ff11a118c97366da59c8d6a61c505640229514c6/src/SandBoxSim.Godot/assets/materials/scanned/rough_linen
License and attribution manifest: https://github.com/Many0nne/Death/blob/2a1890698784301fe6e05a3d532460827739e0f4/assets/textures/cc0/sources.json
Original diffuse and roughness payloads were verified against that repository's SHA-256 Git LFS pointers.

The stored PNG copies are resized to 512 × 512, 8 bits per channel, with source metadata removed.
The leather and metal normals use OpenGL tangent-space convention. Linen and cape weave normals
are derived from the scanned albedos. Scripts apply garment tint, stitch relief, wear and ORM packing.
