#!/usr/bin/env python3
"""Builds the rigged player GLB files from the CC0 MakeHuman base mesh.

Usage:  python3 tools/build_players.py /path/to/makehuman/makehuman/data
Output: assets/players/player_{a,b,c,d}.glb

Only data files released by MakeHuman under CC0 are read (no MakeHuman code).
"""
import json
import math
import os
import struct
import sys

DATA = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "players")
MACRO = os.path.join(DATA, "targets", "macrodetails")

# ---------------------------------------------------------------- base mesh
VERTS, FACES, group = [], {}, None
for line in open(os.path.join(DATA, "3dobjs", "base.obj")):
    p = line.split()
    if not p:
        continue
    if p[0] == "v":
        VERTS.append([float(x) for x in p[1:4]])
    elif p[0] == "g":
        group = p[1]
    elif p[0] == "f":
        FACES.setdefault(group, []).append([int(x.split("/")[0]) - 1 for x in p[1:]])

RIG = json.load(open(os.path.join(DATA, "rigs", "default.mhskel")))
WEIGHTS = json.load(open(os.path.join(DATA, "rigs", "default_weights.mhw")))["weights"]

# simplified game skeleton: name -> (parent, source bone whose head is the joint)
SKEL = [
    ("hips", None, "spine05"), ("spine", "hips", "spine03"), ("chest", "spine", "spine02"),
    ("neck", "chest", "neck01"), ("head", "neck", "head"),
]
for s in ("L", "R"):
    SKEL += [
        ("clav_" + s, "chest", "clavicle." + s), ("uarm_" + s, "clav_" + s, "upperarm01." + s),
        ("farm_" + s, "uarm_" + s, "lowerarm01." + s), ("hand_" + s, "farm_" + s, "wrist." + s),
        ("thigh_" + s, "hips", "upperleg01." + s), ("shin_" + s, "thigh_" + s, "lowerleg01." + s),
        ("foot_" + s, "shin_" + s, "foot." + s), ("toe_" + s, "foot_" + s, "toe1-1." + s),
    ]
BONE_INDEX = {b[0]: i for i, b in enumerate(SKEL)}


def map_bone(name):
    side = name[-1] if name.endswith((".L", ".R")) else ""
    n = name.split(".")[0]
    if n in ("root", "pelvis", "spine05"):
        return "hips"
    if n in ("spine04", "spine03"):
        return "spine"
    if n in ("spine02", "spine01", "breast"):
        return "chest"
    if n.startswith("neck"):
        return "neck"
    for prefix, target in (("clavicle", "clav"), ("shoulder", "clav"), ("upperarm", "uarm"),
                           ("lowerarm", "farm"), ("wrist", "hand"), ("metacarpal", "hand"),
                           ("finger", "hand"), ("upperleg", "thigh"), ("lowerleg", "shin"),
                           ("foot", "foot"), ("toe", "toe")):
        if n.startswith(prefix):
            return target + "_" + side
    return "head"


def load_target(name):
    out = {}
    for line in open(os.path.join(MACRO, name + ".target")):
        p = line.split()
        if len(p) == 4 and not line.startswith("#"):
            out[int(p[0])] = (float(p[1]), float(p[2]), float(p[3]))
    return out


def morphed(mix):
    v = [list(x) for x in VERTS]
    for name, w in mix.items():
        for i, d in load_target(name).items():
            for k in range(3):
                v[i][k] += d[k] * w
    return v


# per-vertex skin weights on the simplified skeleton
vw = [dict() for _ in VERTS]
lips = {}
for bone, pairs in WEIGHTS.items():
    target = BONE_INDEX[map_bone(bone)]
    for i, w in pairs:
        vw[i][target] = vw[i].get(target, 0.0) + w
        if bone.startswith("oris"):
            lips[i] = lips.get(i, 0.0) + w


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def norm(a):
    l = math.sqrt(a[0] ** 2 + a[1] ** 2 + a[2] ** 2) or 1.0
    return (a[0] / l, a[1] / l, a[2] / l)


def vertex_normals(v, faces):
    n = {}
    for f in faces:
        fn = cross(sub(v[f[2]], v[f[0]]), sub(v[f[-1]], v[f[1]]))
        for i in f:
            a = n.get(i, (0, 0, 0))
            n[i] = (a[0] + fn[0], a[1] + fn[1], a[2] + fn[2])
    return {i: norm(a) for i, a in n.items()}


def joint_pos(v, bone, end="head"):
    idx = RIG["joints"][RIG["bones"][bone][end]]
    return tuple(sum(v[i][k] for i in idx) / len(idx) for k in range(3))


def eye_center(v, g):
    idx = {i for f in FACES[g] for i in f}
    return tuple(sum(v[i][k] for i in idx) / len(idx) for k in range(3))


def build(variant, mix, hair_style, beard):
    v = morphed(mix)
    body = FACES["body"]
    body_idx = sorted({i for f in body for i in f})
    joints = {name: joint_pos(v, src) for name, _, src in SKEL}
    ground = min(v[i][1] for i in body_idx)
    top = max(v[i][1] for i in body_idx)
    eye = eye_center(v, "helper-l-eye")
    knee_y = joints["shin_L"][1]
    ankle_y = joints["foot_L"][1]
    hip_y = joints["thigh_L"][1]
    waist_y = joints["spine"][1] - 0.15
    neck_y = joints["neck"][1] + 0.12
    elbow = joints["farm_L"]
    shoulder = joints["uarm_L"]
    sleeve_t = 0.62  # fraction of the upper arm covered by the sleeve

    def dominant(i):
        return SKEL[max(vw[i], key=vw[i].get)][0] if vw[i] else "head"

    def arm_t(c):
        s = 1.0 if c[0] > 0 else -1.0
        a = (shoulder[0] * s, shoulder[1], shoulder[2])
        b = (elbow[0] * s, elbow[1], elbow[2])
        ab = sub(b, a)
        ap = sub(c, a)
        return sum(ap[k] * ab[k] for k in range(3)) / sum(x * x for x in ab)

    def hairline(c):
        x = abs(c[0])
        depth = eye[2] - c[2]  # 0 at the eyes, grows towards the back of the head
        if depth < 0.35:
            line = 0.78
        elif depth < 0.9:
            line = 0.78 - (depth - 0.35) * 0.9
        else:
            line = 0.28 - (depth - 0.9) * 0.9
        return max(line, -0.55)

    def hair_face(c):
        ry = c[1] - eye[1]
        if abs(c[0]) > 0.62 and ry < 0.45 and eye[2] - c[2] > 0.55:
            return False  # ears
        return ry > hairline(c)

    def classify(f):
        c = [sum(v[i][k] for i in f) / len(f) for k in range(3)]
        bones = [dominant(i) for i in f]
        b = max(set(bones), key=bones.count)
        if b.startswith(("foot", "toe")) or (b.startswith("shin") and c[1] < ankle_y + 0.25):
            return "boots"
        if b.startswith("hand") or b.startswith("farm"):
            return "skin"
        if b.startswith("uarm"):
            return "jersey" if arm_t(c) < sleeve_t else "skin"
        if b.startswith("clav") or b == "chest":
            return "jersey" if c[1] < neck_y else "skin"
        if b == "neck":
            return "jersey" if c[1] < neck_y else "skin"
        if b == "head":
            return "hair" if hair_face(c) else "skin"
        if c[1] < knee_y - 0.45:
            return "socks"
        if c[1] < knee_y + 0.75:
            return "skin"
        if c[1] < waist_y:
            return "shorts"
        return "jersey"

    surfaces = {k: [] for k in ("skin", "jersey", "shorts", "socks", "boots", "hair")}
    for f in body:
        surfaces[classify(f)].append(f)

    neigh = {}
    for face in body:
        for a, b in zip(face, face[1:] + face[:1]):
            neigh.setdefault(a, set()).add(b)
            neigh.setdefault(b, set()).add(a)
    touching = {}
    for name, faces in surfaces.items():
        for face in faces:
            for i in face:
                touching.setdefault(i, set()).add(name)

    # put the vertices on a garment border exactly on the cut line (no saw-tooth edges)
    for i, names in touching.items():
        pair = frozenset(names)
        if pair == {"jersey", "skin"}:
            if dominant(i).startswith(("uarm", "clav")) and abs(v[i][0]) > abs(shoulder[0]):
                side = 1.0 if v[i][0] > 0 else -1.0
                ab = sub((elbow[0] * side, elbow[1], elbow[2]), (shoulder[0] * side, shoulder[1], shoulder[2]))
                d = sleeve_t - arm_t(v[i])
                v[i] = [v[i][k] + ab[k] * d for k in range(3)]
            else:
                v[i][1] = neck_y
        elif pair == {"shorts", "jersey"}:
            v[i][1] = waist_y
        elif pair == {"shorts", "skin"}:
            v[i][1] = knee_y + 0.75
        elif pair == {"socks", "skin"}:
            v[i][1] = knee_y - 0.45
        elif pair == {"hair", "skin"}:
            target = eye[1] + hairline(v[i])
            if abs(target - v[i][1]) < 0.22:
                v[i][1] = target

    def relax(indices, rounds, amount):
        for _ in range(rounds):
            new = {}
            for i in indices:
                ns = neigh[i]
                new[i] = [v[i][k] + (sum(v[j][k] for j in ns) / len(ns) - v[i][k]) * amount for k in range(3)]
            for i, p in new.items():
                v[i] = p

    relax([i for i, n in touching.items() if n == {"jersey"}], 10, 0.6)
    relax([i for i, n in touching.items() if n == {"shorts"}], 4, 0.5)

    # replace the toes by a rounded boot toe box
    boot_idx = {i for face in surfaces["boots"] for i in face}
    for sign in (1.0, -1.0):
        foot = [i for i in boot_idx if v[i][0] * sign > 0]
        tip = max(v[i][2] for i in foot)
        start = tip - 0.95
        front = [i for i in foot if v[i][2] > start]
        base = [v[i] for i in foot if start - 0.25 < v[i][2] <= start + 0.1]
        cx = (min(p[0] for p in base) + max(p[0] for p in base)) / 2
        half_w = (max(p[0] for p in base) - min(p[0] for p in base)) / 2
        low = min(v[i][1] for i in foot)
        height = max(p[1] for p in base) - low
        for i in front:
            t = (v[i][2] - start) / (tip - start)
            shrink = math.sqrt(max(0.06, 1.0 - t ** 2.6))
            cy = low + height * 0.3 * shrink
            ang = math.atan2((v[i][1] - cy) / (height * 0.5), (v[i][0] - cx) / half_w)
            v[i] = [cx + math.cos(ang) * half_w * shrink,
                    max(low, cy + math.sin(ang) * height * (0.62 if math.sin(ang) > 0 else 0.3) * shrink),
                    v[i][2]]
    relax([i for i in boot_idx if touching[i] == {"boots"}], 9, 0.6)

    # inflate clothing so it reads as fabric and not as paint
    offset = {"jersey": 0.17, "shorts": 0.2, "socks": 0.035, "boots": 0.13, "skin": 0.0,
              "hair": {"short": 0.12, "buzz": 0.045, "full": 0.27, "receding": 0.08}[hair_style]}
    normals = vertex_normals(v, body)
    pos = {}
    for i, names in touching.items():
        o = sum(offset[n] for n in names) / len(names)
        p = [v[i][k] + normals[i][k] * o for k in range(3)]
        if "shorts" in names and dominant(i).startswith("thigh"):
            side = "L" if p[0] > 0 else "R"
            axis_x, axis_z = joints["thigh_" + side][0] * 0.8, joints["thigh_" + side][2]
            flare = 1.0 + 0.16 * max(0.0, min(1.0, (hip_y - p[1]) / (hip_y - knee_y)))
            p[0] = axis_x + (p[0] - axis_x) * flare
            p[2] = axis_z + (p[2] - axis_z) * flare
        pos[i] = p
    for i in boot_idx:  # flat sole
        if i in pos and pos[i][1] < ground + 0.22:
            pos[i][1] = ground
    full = [list(x) for x in v]
    for i, p in pos.items():
        full[i] = p
    normals = vertex_normals(full, body)

    def colour(i, surface):
        p = full[i]
        ry = p[1] - eye[1]
        x = abs(p[0])
        if surface == "skin" and dominant(i) == "head":
            if lips.get(i, 0) > 0.55 and -1.0 < ry < -0.45 and p[2] > eye[2] - 0.15:
                return (0.80, 0.55, 0.55, 1)
            if 0.21 < ry < 0.35 and 0.14 < x < 0.56 and p[2] > eye[2] - 0.2:
                return (0.55, 0.47, 0.42, 1)
            if beard and ry < -0.5 and p[2] > eye[2] - 0.95 and p[1] > neck_y + 0.15:
                k = 0.55 if beard == 2 else 0.74
                return (k, k * 0.97, k * 0.95, 1)
        if surface == "boots" and p[1] < ground + 0.05:
            return (0.25, 0.25, 0.25, 1)
        return (1, 1, 1, 1)

    scale = 1.82 / (top - ground)

    def tf(p):
        return (p[0] * scale, (p[1] - ground) * scale, p[2] * scale)

    prims = []
    for name, faces in surfaces.items():
        index, order, tris = {}, [], []
        for f in faces:
            ids = []
            for i in f:
                if i not in index:
                    index[i] = len(order)
                    order.append(i)
                ids.append(index[i])
            for k in range(1, len(ids) - 1):
                tris += [ids[0], ids[k], ids[k + 1]]
        prims.append((name, [tf(full[i]) for i in order], [normals[i] for i in order],
                      [colour(i, name) for i in order], [vw[i] for i in order], tris))

    # eyes
    index_p, index_n, index_c, index_w, tris = [], [], [], [], []
    for g in ("helper-l-eye", "helper-r-eye"):
        c = eye_center(v, g)
        front = max(v[i][2] for f in FACES[g] for i in f)
        remap = {}
        for f in FACES[g]:
            ids = []
            for i in f:
                if i not in remap:
                    remap[i] = len(index_p)
                    index_p.append(tf(v[i]))
                    index_n.append(norm(sub(v[i], c)))
                    d = math.hypot(v[i][0] - c[0], v[i][1] - c[1])
                    iris = d < 0.075 and v[i][2] > front - 0.06
                    index_c.append((0.09, 0.05, 0.03, 1) if iris else (0.52, 0.49, 0.48, 1))
                    index_w.append({BONE_INDEX["head"]: 1.0})
                ids.append(remap[i])
            for k in range(1, len(ids) - 1):
                tris += [ids[0], ids[k], ids[k + 1]]
    prims.append(("eyes", index_p, index_n, index_c, index_w, tris))

    write_glb(os.path.join(OUT, "player_%s.glb" % variant), prims,
              {n: tf(p) for n, p in joints.items()})


def write_glb(path, prims, joints):
    blob, views, accessors = bytearray(), [], []

    def add(fmt, rows, ctype, atype, target=None, minmax=False):
        start = len(blob)
        for r in rows:
            blob.extend(struct.pack(fmt, *r))
        view = {"buffer": 0, "byteOffset": start, "byteLength": len(blob) - start}
        if target:
            view["target"] = target
        views.append(view)
        while len(blob) % 4:
            blob.append(0)
        acc = {"bufferView": len(views) - 1, "componentType": ctype, "count": len(rows), "type": atype}
        if minmax:
            acc["min"] = [min(r[k] for r in rows) for k in range(3)]
            acc["max"] = [max(r[k] for r in rows) for k in range(3)]
        accessors.append(acc)
        return len(accessors) - 1

    primitives, materials = [], []
    for name, pos, nor, col, weights, tris in prims:
        jrows, wrows = [], []
        for w in weights:
            top = sorted(w.items(), key=lambda kv: -kv[1])[:4] or [(BONE_INDEX["head"], 1.0)]
            total = sum(x for _, x in top)
            top += [(0, 0.0)] * (4 - len(top))
            jrows.append([j for j, _ in top])
            wrows.append([x / total for _, x in top])
        attrs = {
            "POSITION": add("<3f", pos, 5126, "VEC3", 34962, True),
            "NORMAL": add("<3f", nor, 5126, "VEC3", 34962),
            "COLOR_0": add("<4f", col, 5126, "VEC4", 34962),
            "JOINTS_0": add("<4B", jrows, 5121, "VEC4", 34962),
            "WEIGHTS_0": add("<4f", wrows, 5126, "VEC4", 34962),
        }
        materials.append({"name": name, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.8}})
        primitives.append({"attributes": attrs, "material": len(materials) - 1,
                           "indices": add("<I", [(t,) for t in tris], 5125, "SCALAR", 34963)})

    # nodes: 0..n-1 bones, n = skinned mesh, n+1 = root
    nodes = []
    for name, parent, _ in SKEL:
        base = joints[parent] if parent else (0, 0, 0)
        node = {"name": name, "translation": list(sub(joints[name], base))}
        kids = [i for i, b in enumerate(SKEL) if b[1] == name]
        if kids:
            node["children"] = kids
        nodes.append(node)
    ibm = [(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -joints[n][0], -joints[n][1], -joints[n][2], 1) for n, _, _ in SKEL]
    ibm_acc = add("<16f", ibm, 5126, "MAT4")
    n = len(SKEL)
    nodes.append({"name": "Body", "mesh": 0, "skin": 0})
    nodes.append({"name": "Player", "children": [0, n]})
    gltf = {
        "asset": {"version": "2.0", "generator": "street-football build_players.py"},
        "scene": 0, "scenes": [{"nodes": [n + 1]}], "nodes": nodes,
        "meshes": [{"name": "body", "primitives": primitives}],
        "skins": [{"joints": list(range(n)), "inverseBindMatrices": ibm_acc, "skeleton": 0}],
        "materials": materials, "accessors": accessors, "bufferViews": views,
        "buffers": [{"byteLength": len(blob)}],
    }
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(path, "wb") as fh:
        fh.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(js) + 8 + len(blob)))
        fh.write(struct.pack("<I4s", len(js), b"JSON") + js)
        fh.write(struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
    print(path, os.path.getsize(path) // 1024, "KB")


U = "universal-male-young-"
os.makedirs(OUT, exist_ok=True)
build("a", {"caucasian-male-young": 1.0, U + "maxmuscle-averageweight": 0.55}, "short", 1)
build("b", {"african-male-young": 1.0, U + "maxmuscle-averageweight": 0.7}, "buzz", 0)
build("c", {"asian-male-young": 0.75, "caucasian-male-young": 0.25, U + "maxmuscle-minweight": 0.5}, "full", 0)
build("d", {"caucasian-male-young": 0.5, "african-male-young": 0.25, "asian-male-young": 0.25,
            U + "averagemuscle-maxweight": 0.25, U + "maxmuscle-averageweight": 0.45}, "receding", 2)
