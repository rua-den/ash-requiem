# Kane R4 · JawPinned

Optional Kane skin, replacing Ash Side Graphite at the existing save slot. Exact artist handoff: [Asset Lab source](https://github.com/rua-den/ash-asset-lab/tree/55cb4f7ca7a9aad57a692eb9c88379f3f6b5a629/input/kane/r4/Kane-Godot/KaneR4) · [JawPinned review](https://github.com/rua-den/ash-asset-lab/blob/55cb4f7ca7a9aad57a692eb9c88379f3f6b5a629/reports/kane-r4-62-rework/jaw-pinned-review.md).
Project-owned costume, face/hair and rework for ASH REQUIEM. Integration authorized by the owner on 2026-12-21. No reference boards, donor scripts, gallery or weapons from the source scene are shipped. CC0 terms apply to the Quaternius, ambientCG and Poly Haven inputs, not to original ASH additions.

The exact upstream glTF views from the parent GLB and the incremental Kane-Rework.bin are repacked into at-most-4 MiB groups. The three external textures are embedded byte-for-byte. This does not re-encode textures, alter mesh/weight/animation/morph/material data, copy any camera or change Godot import settings. 65 skin joints, 45 animation clips, 5 face morphs and all 9,046 source/image payloads are preserved.

Source SHA-256 (before byte-equivalent repack):
- `b9685a07e8341593841042969ab8330e9f5136c0485228557701463b9f44acc3` Kane-Rework.gltf
- `44bd63a0b332b1ffb34a885515087df182ee42cc82871f51f4b27fa8f0017ef6` Kane-Rework.bin
- `2b51898f599e32e17302d5244a4fb0d0d92532d30dfdc4aaedac82b634ff6d68` Kane-R4.glb
- `0f21d69926f07320485b05479f8fc958b86cbd4b8f903825274bed31927ccb61` RW-KaneFace.jpg
- `a4af03417219fc0e5bd8cc2c030eb035a53187362b1273657ac82dca44b0e5d5` RW-KaneHair.jpg
- `b7fd0f710419af8c72f1d1b02256322388aa1e49893187bb4bdb816a143a16c8` RW-KaneArmorGilt.png

Quaternius sources ([CC0 license text](../third_party/quaternius_superhero/LICENSE.txt)):

Quaternius - Superhero Male + Universal Animation Library (UAL1 Standard)

Author:   Quaternius (https://quaternius.com)
Sources:  https://quaternius.com/packs/universalanimationlibrary.html (Standard tier, CC0)
          https://godotengine.org/asset-library/asset/5235 (Godot Asset Library, "Quaternius_IK_Rigged", CC0)
          https://codeberg.org/jamesonBradfield/Quaternius_IK_Rigged_with_animations at commit 5c4dae72e49ad4e5959571e00a25d3d872cacba5
License:  CC0 1.0 Universal, https://creativecommons.org/publicdomain/zero/1.0/
Verified: 2026-12-11. Pack page, asset library entry and repository LICENSE all state CC0.

CC0 PBR scan inputs shared by the R4 art source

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


## Lip matte material pass

The material pass is original ASH game work approved after a same-angle visual comparison. Its lossless linear RG weight map is generated from the JawPinned face skin surface's authored UVs and rest-space lip region. The R channel feathers the visible outer lip; G weights the closed-mouth crease across its UV charts. This is a procedural mask, not a copied, redrawn or recompressed face image. The shader samples the existing face albedo and emission, and discards outside the nonzero mask. The unchanged shared glTF material, skin geometry, face morphs, textures, animations and equipment remain the base. The mesh-instance overlay keeps every authored surface material in place, including their ordering. The UV support does not meet the eye and glint charts. It is used only by JawPinned, including its two Character Select previews.


## Authored JawPinned helmet

`jaw_pinned_helmet.glb` is the exact 1,936,596-byte Asset Lab [helmet-only GLB](https://github.com/rua-den/ash-asset-lab/blob/55cb4f7ca7a9aad57a692eb9c88379f3f6b5a629/input/kane/r4/Kane-Godot/KaneR4/Kane-Vesper.glb), renamed here to distinguish it from the game's Vesper katana. SHA-256: `68b0eae3c1d8a7e18d261408272d09fcd31b2a97da2ee2fce6c626ae7b5fc8ec`. This GLB contains one helmet mesh, its skinned rig and embedded materials; it contains no weapon or animation. It is original ASH project art on the same Quaternius rig and CC0 material inputs documented above. No artist reference is included.

The JawPinned adapter uses only the donor helmet mesh. It verifies the skin bind table, mounts the mesh to the existing rig, and makes the original face, brows, hair, strands and wisps invisible without deleting them. The optional skin wears it by default in both Character Select viewports and gameplay. Stock Kane and other skins are unchanged.
