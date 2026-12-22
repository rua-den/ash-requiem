"""Pack the exact approved ASH Asset Lab GLB into two grip-local runtime meshes.

Run: python scripts/pack_ember_rime.py PATH/TO/ASH-Ember-Rime-V5.glb
Requires numpy (authoring only). Never downloads the input. No decimation, baking,
or material substitution: join triangles per original material, retain all UVs,
normals and embedded images, and express vertices around the wrapped grip pivot.
"""
from collections import defaultdict
from hashlib import sha256
from pathlib import Path
import json
import struct
import sys

import numpy as np


SOURCE = "7c25b2dcba0d4a05b9c272632dd8435b5f258e96625e8397f5666bce0ac71bc8"
DEST = Path(__file__).resolve().parents[1] / "game/weapons/twin_blades/ember_rime_v5.glb"


def pack(source):
    data = source.read_bytes()
    if sha256(data).hexdigest() != SOURCE:
        raise ValueError("Not the approved V5/E GLB")
    n = struct.unpack_from("<I", data, 12)[0]
    src = json.loads(data[20:20+n])
    body = memoryview(data)[28+n:]
    dst = {k: src[k] for k in ("asset", "extensionsUsed", "materials", "images", "textures", "samplers")}
    dst.update(scenes=[{"nodes": [0, 1]}], scene=0, nodes=[], meshes=[], accessors=[], bufferViews=[])
    blob = bytearray()

    def read_view(i):
        view = src["bufferViews"][i]
        start = view.get("byteOffset", 0)
        return body[start:start+view["byteLength"]]

    def read(i):
        acc = src["accessors"][i]
        t = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[acc["componentType"]]
        width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[acc["type"]]
        return np.frombuffer(read_view(acc["bufferView"]), dtype=t, count=acc["count"]*width,
                             offset=acc.get("byteOffset", 0)).reshape(-1, width)

    def view(raw):
        blob.extend(bytes(-len(blob) % 4))
        dst["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw)})
        blob.extend(raw)
        return len(dst["bufferViews"]) - 1

    def write(array, component, kind, bounds=False):
        acc = {"bufferView": view(array.tobytes()), "count": len(array),
               "componentType": component, "type": kind}
        if bounds:
            acc.update(min=array.min(axis=0).tolist(), max=array.max(axis=0).tolist())
        dst["accessors"].append(acc)
        return len(dst["accessors"]) - 1

    for image in dst["images"]:
        image["bufferView"] = view(read_view(image["bufferView"]))
    tris = 0
    for root_id in src["scenes"][0]["nodes"]:
        root = src["nodes"][root_id]
        name = root["name"].split("_")[0]
        groups = defaultdict(list)
        for node_id in root["children"]:
            child = src["nodes"][node_id]
            assert set(child) == {"mesh", "name"}, "Unexpected child transform; refuse to misregister"
            for primitive in src["meshes"][child["mesh"]]["primitives"]:
                points = read(primitive["attributes"]["POSITION"])
                normals = read(primitive["attributes"]["NORMAL"])
                uv = read(primitive["attributes"]["TEXCOORD_0"]) if "TEXCOORD_0" in primitive["attributes"] else np.zeros((len(points), 2), np.float32)
                groups[primitive["material"]].append((points, normals, uv, read(primitive["indices"])))
        tip = np.array([-1.36256, -0.0494988, 0.0])
        up = tip / np.linalg.norm(tip)
        edge = np.array([-up[1], up[0], 0.0])
        basis = np.array([edge, up, np.cross(edge, up)]).T
        assert np.linalg.det(basis) > 0.99999
        # Bake only a proper rotation + uniform scale. The import mesh's +Y is
        # grip -> physical point, +X is the silver cutting edge, +Z the broadside.
        scale = (0.55 if name == "Ember" else 0.50) / np.linalg.norm(tip)
        mesh = {"name": name, "primitives": []}
        for mat, group in groups.items():
            points = (np.concatenate([x[0] for x in group]) @ basis * scale).astype("<f4")
            normals = (np.concatenate([x[1] for x in group]) @ basis).astype("<f4")
            uv = np.concatenate([x[2] for x in group]).astype("<f4")
            offset, indices = 0, []
            for p, _, _, ix in group:
                indices.append(ix.astype(np.uint32) + offset)
                offset += len(p)
            ix = np.concatenate(indices).astype("<u4" if offset >= 65536 else "<u2")
            tris += len(ix) // 3
            mesh["primitives"].append({"material": mat, "attributes": {
                "POSITION": write(points, 5126, "VEC3", True),
                "NORMAL": write(normals, 5126, "VEC3"),
                "TEXCOORD_0": write(uv, 5126, "VEC2")},
                "indices": write(ix, 5125 if ix.dtype.itemsize == 4 else 5123, "SCALAR")})
        dst["nodes"].append({"name": name, "mesh": len(dst["meshes"])})
        dst["meshes"].append(mesh)
    assert tris == 66628
    dst["buffers"] = [{"byteLength": len(blob)}]
    header = json.dumps(dst, ensure_ascii=False, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    blob.extend(bytes(-len(blob) % 4))
    DEST.write_bytes(struct.pack("<4s4I", b"glTF", 2, 28+len(header)+len(blob), len(header), 0x4e4f534a)
                     + header + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print(f"{DEST.name}: {tris} triangles, 2 meshes, {len(dst['materials'])} original materials")


if __name__ == "__main__":
    pack(Path(sys.argv[1]))
