"""Generate VEL assets: AR marker (PNG + 12 cm PDF) and the roof GLB model.

Run:  python scripts/generate_assets.py
"""
from __future__ import annotations

import json
import math
import os
import random
import struct

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG_DIR = os.path.join(ROOT, "app", "assets", "images")
MODEL_DIR = os.path.join(ROOT, "app", "assets", "models")
DOC_DIR = os.path.join(ROOT, "docs", "marker")

INK = (15, 61, 46)
BAMBOO = (255, 194, 71)
LEAF = (31, 107, 79)


def _font(size: int, bold: bool = True) -> ImageFont.FreeTypeFont:
    candidates = [
        r"C:\Windows\Fonts\arialbd.ttf" if bold else r"C:\Windows\Fonts\arial.ttf",
        r"C:\Windows\Fonts\segoeuib.ttf" if bold else r"C:\Windows\Fonts\segoeui.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    ]
    for path in candidates:
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def make_marker(size: int = 1200) -> Image.Image:
    """High-feature, non-repeating asymmetric fiducial tuned for ARCore Augmented Images.

    Google ARCore requires high corner density distributed across all quadrants without
    large uniform regions or repetitive periodic patterns. Using seeded multi-scale
    asymmetric geometric clusters in dark ink / slate contrast keeps tracking reliable
    and prints cleanly in both color and B/W.
    """
    rng = random.Random(20260412)
    img = Image.new("RGB", (size, size), (244, 248, 245))
    d = ImageDraw.Draw(img)

    # Irregular broken border with asymmetric tick teeth so edges carry corners too.
    m = int(size * 0.032)
    d.rectangle([m, m, size - m, size - m], outline=(18, 32, 25), width=int(size * 0.014))
    for i in range(18):
        pos = m + int((size - 2 * m) * (i + 0.35 + rng.uniform(-0.18, 0.18)) / 18)
        tooth = rng.randint(int(size * 0.014), int(size * 0.032))
        w = rng.randint(4, 10)
        d.line([pos, m, pos, m + tooth], fill=(18, 32, 25), width=w)
        d.line([pos, size - m, pos, size - m - tooth], fill=(18, 32, 25), width=w)
        d.line([m, pos, m + tooth, pos], fill=(18, 32, 25), width=w)
        d.line([size - m, pos, size - m - tooth, pos], fill=(18, 32, 25), width=w)

    # Jittered irregular geometric field (non-repeating polygons, triangles, notches, dots)
    # across an 8x8 grid so every region has strong, unique FAST/ORB feature points.
    grid = 8
    pad = int(size * 0.065)
    cell = (size - 2 * pad) / grid
    palette = [(18, 32, 25), (36, 68, 53), (68, 92, 79), (112, 82, 34)]
    for gx in range(grid):
        for gy in range(grid):
            # Keep clean legibility margin around central emblem card, but still surround it tightly.
            if 2 <= gx <= 5 and 2 <= gy <= 5:
                continue
            cx = pad + (gx + 0.5 + rng.uniform(-0.16, 0.16)) * cell
            cy = pad + (gy + 0.5 + rng.uniform(-0.16, 0.16)) * cell
            r = cell * rng.uniform(0.30, 0.44)
            col = palette[(gx * 3 + gy * 5) % len(palette)]
            kind = (gx * 7 + gy * 3 + rng.randint(0, 4)) % 5

            # Outer irregular polygon with 3..6 vertices
            sides = rng.choice([3, 4, 5, 6])
            rot = rng.uniform(0, math.tau)
            pts = []
            for k in range(sides):
                ang = rot + (k / sides) * math.tau + rng.uniform(-0.22, 0.22)
                rr = r * rng.uniform(0.72, 1.05)
                pts.append((cx + math.cos(ang) * rr, cy + math.sin(ang) * rr))
            d.polygon(pts, outline=col, fill=None)
            d.line(pts + [pts[0]], fill=col, width=rng.randint(5, 9))

            # Nested inner crisp motif for multi-scale corner detection
            if kind == 0:
                ir = r * 0.42
                d.rectangle([cx - ir, cy - ir, cx + ir, cy + ir], fill=col)
                cut = ir * 0.45
                d.rectangle([cx - cut * 0.2, cy - cut, cx + cut, cy + cut * 0.2], fill=(244, 248, 245))
            elif kind == 1:
                for p in pts:
                    d.line([cx, cy, p[0], p[1]], fill=(18, 32, 25), width=4)
                ir = r * 0.26
                d.ellipse([cx - ir, cy - ir, cx + ir, cy + ir], fill=BAMBOO, outline=(18, 32, 25), width=4)
            elif kind == 2:
                # Stepped chevron bars (inspired by ijuk & bamboo weave)
                for b in range(-2, 3):
                    ox = b * r * 0.24
                    d.line(
                        [cx - r * 0.45, cy + ox, cx, cy + ox - r * 0.22, cx + r * 0.45, cy + ox],
                        fill=(18, 32, 25),
                        width=5,
                    )
            elif kind == 3:
                # Starburst + asymmetric satellite dots
                for s in range(5):
                    ang = rot + s * math.tau / 5
                    d.line(
                        [cx + math.cos(ang) * r * 0.18, cy + math.sin(ang) * r * 0.18,
                         cx + math.cos(ang) * r * 0.72, cy + math.sin(ang) * r * 0.72],
                        fill=col,
                        width=5,
                    )
                for s in range(3):
                    ang = rot + s * 2.1 + 0.4
                    dx = cx + math.cos(ang) * r * 0.52
                    dy = cy + math.sin(ang) * r * 0.52
                    d.ellipse([dx - 7, dy - 7, dx + 7, dy + 7], fill=(18, 32, 25))
            else:
                # Split triangle emblem
                tpts = [
                    (cx, cy - r * 0.58),
                    (cx - r * 0.52, cy + r * 0.44),
                    (cx + r * 0.52, cy + r * 0.44),
                ]
                d.polygon(tpts, fill=(18, 32, 25) if (gx + gy) % 2 else (68, 92, 79))
                inner_tri = [
                    (cx - r * 0.12, cy - r * 0.22),
                    (cx - r * 0.30, cy + r * 0.30),
                    (cx + r * 0.22, cy + r * 0.30),
                ]
                d.polygon(inner_tri, fill=(244, 248, 245))

    # Central asymmetric Kampung Naga ethnomathematics diagram card -------------
    cx0, cy0 = int(size * 0.28), int(size * 0.28)
    cx1, cy1 = int(size * 0.72), int(size * 0.72)
    d.rounded_rectangle(
        [cx0, cy0, cx1, cy1],
        radius=28,
        fill=(252, 254, 253),
        outline=(18, 32, 25),
        width=12,
    )
    d.rounded_rectangle(
        [cx0 + 18, cy0 + 18, cx1 - 18, cy1 - 18],
        radius=18,
        outline=(68, 92, 79),
        width=4,
    )

    # Textured ijuk-roof glyph in upper center card
    midx = size // 2
    roof_y0 = cy0 + 52
    roof_y1 = cy0 + 235
    apex = (midx - 24, roof_y0 + 12)
    r_left = (cx0 + 62, roof_y1)
    r_right = (cx1 - 62, roof_y1)
    # Julang ngapak horns
    d.line([apex[0] - 28, apex[1] - 32, apex[0] + 4, apex[1] + 8, apex[0] + 34, apex[1] - 30], fill=(18, 32, 25), width=10)
    d.line([apex, r_left, r_right, apex], fill=(18, 32, 25), width=10, joint="curve")
    d.line([apex, (apex[0] + 64, roof_y0 + 30), r_right], fill=(36, 68, 53), width=6)
    # Non-uniform shingle dashes inside the roof triangle for crisp interior features
    for row in range(1, 5):
        frac = row / 5.0
        yy = int(apex[1] + (roof_y1 - apex[1]) * frac)
        lx = int(apex[0] + (r_left[0] - apex[0]) * frac) + 18
        rx = int(apex[0] + (r_right[0] - apex[0]) * frac) - 18
        x_cur = lx
        while x_cur + 14 < rx:
            seg = rng.randint(14, 34)
            d.line([x_cur, yy, min(x_cur + seg, rx), yy], fill=(18, 32, 25), width=6)
            x_cur += seg + rng.randint(12, 28)

    # Clear wordmark below glyph (zero overlap, inside inner card margins)
    big = _font(int(size * 0.056))
    small = _font(int(size * 0.025), bold=True)
    text = "VEL · 12 CM"
    tw = d.textbbox((0, 0), text, font=big)
    tx = (size - (tw[2] - tw[0])) // 2
    ty = cy0 + 266
    d.text((tx, ty), text, font=big, fill=(18, 32, 25))
    sub = "AR ATAP KAMPUNG NAGA"
    sw = d.textbbox((0, 0), sub, font=small)
    d.text(((size - (sw[2] - sw[0])) // 2, ty + int(size * 0.088)), sub, font=small, fill=(36, 68, 53))

    # Asymmetric corner micro-dots inside the central card so corners carry features too
    for k, (px, py) in enumerate([(cx0 + 52, cy0 + 48), (cx1 - 88, cy0 + 48), (cx0 + 52, cy1 - 48), (cx1 - 102, cy1 - 48)]):
        for j in range(k + 2):
            ox = j * 14
            d.ellipse([px + ox - 4, py - 4, px + ox + 4, py + 4], fill=(18, 32, 25))

    return img


# ---------------------------------------------------------------------------
# GLB roof: triangular prism, 6 m base, 4 m height, 10 m length, no floor
# ---------------------------------------------------------------------------

def srgb_to_linear(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def color(rgb):
    return [srgb_to_linear(v / 255.0) for v in rgb] + [1.0]


def build_glb() -> bytes:
    half_base = 3.0
    height = 4.0
    half_len = 5.0

    a = (-half_base, 0.0, -half_len)
    b = (half_base, 0.0, -half_len)
    c = (0.0, height, -half_len)
    d = (-half_base, 0.0, half_len)
    e = (half_base, 0.0, half_len)
    f = (0.0, height, half_len)

    faces = [
        ("segitiga_depan", [a, c, b], color((127, 227, 181))),
        ("segitiga_belakang", [d, e, f], color((127, 227, 181))),
        ("sisi_kiri", [a, d, f, c], color((74, 59, 47))),
        ("sisi_kanan", [c, f, e, b], color((58, 46, 36))),
    ]

    positions: list[float] = []
    normals: list[float] = []
    buffer_views = []
    accessors = []
    primitives = []
    materials = []

    bin_parts: list[bytes] = []
    bin_len = 0

    def push(data: bytes, target: int) -> int:
        nonlocal bin_len
        while len(data) % 4:
            data += b"\x00"
        offset = bin_len
        bin_parts.append(data)
        bin_len += len(data)
        buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(data), "target": target})
        return len(buffer_views) - 1

    for name, verts, mat_color in faces:
        # Newell normal
        nx = ny = nz = 0.0
        for i in range(len(verts)):
            x1, y1, z1 = verts[i]
            x2, y2, z2 = verts[(i + 1) % len(verts)]
            nx += (y1 - y2) * (z1 + z2)
            ny += (z1 - z2) * (x1 + x2)
            nz += (x1 - x2) * (y1 + y2)
        ln = math.sqrt(nx * nx + ny * ny + nz * nz) or 1.0
        nx, ny, nz = nx / ln, ny / ln, nz / ln

        pos_bytes = b"".join(struct.pack("<3f", *v) for v in verts)
        nrm_bytes = b"".join(struct.pack("<3f", nx, ny, nz) for _ in verts)

        if len(verts) == 3:
            idx = [0, 1, 2]
        else:
            idx = [0, 1, 2, 0, 2, 3]
        idx_bytes = b"".join(struct.pack("<H", i) for i in idx)

        v_pos = push(pos_bytes, 34962)
        v_nrm = push(nrm_bytes, 34962)
        v_idx = push(idx_bytes, 34963)

        pos_min = [min(v[i] for v in verts) for i in range(3)]
        pos_max = [max(v[i] for v in verts) for i in range(3)]

        accessors.append({"bufferView": v_pos, "componentType": 5126, "count": len(verts), "type": "VEC3",
                          "min": pos_min, "max": pos_max})
        a_pos = len(accessors) - 1
        accessors.append({"bufferView": v_nrm, "componentType": 5126, "count": len(verts), "type": "VEC3"})
        a_nrm = len(accessors) - 1
        accessors.append({"bufferView": v_idx, "componentType": 5123, "count": len(idx), "type": "SCALAR"})
        a_idx = len(accessors) - 1

        materials.append({
            "name": name,
            "pbrMetallicRoughness": {
                "baseColorFactor": mat_color,
                "metallicFactor": 0.0,
                "roughnessFactor": 0.75,
            },
            "doubleSided": False,
        })
        primitives.append({
            "attributes": {"POSITION": a_pos, "NORMAL": a_nrm},
            "indices": a_idx,
            "material": len(materials) - 1,
        })

    gltf = {
        "asset": {"version": "2.0", "generator": "VEL asset generator"},
        "scene": 0,
        "scenes": [{"name": "AtapKampungNaga", "nodes": [0]}],
        "nodes": [{"name": "atap_kampung_naga", "mesh": 0}],
        "meshes": [{"name": "atap", "primitives": primitives}],
        "materials": materials,
        "accessors": accessors,
        "bufferViews": buffer_views,
        "buffers": [{"byteLength": bin_len}],
    }

    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4:
        json_bytes += b" "

    bin_bytes = b"".join(bin_parts)
    while len(bin_bytes) % 4:
        bin_bytes += b"\x00"

    total = 12 + 8 + len(json_bytes) + 8 + len(bin_bytes)
    out = b"glTF" + struct.pack("<II", 2, total)
    out += struct.pack("<I", len(json_bytes)) + b"JSON" + json_bytes
    out += struct.pack("<I", len(bin_bytes)) + b"BIN\x00" + bin_bytes
    return out


def main() -> None:
    os.makedirs(IMG_DIR, exist_ok=True)
    os.makedirs(MODEL_DIR, exist_ok=True)
    os.makedirs(DOC_DIR, exist_ok=True)

    marker = make_marker(1200)
    marker.save(os.path.join(IMG_DIR, "marker.png"), optimize=True)
    marker.save(os.path.join(DOC_DIR, "VEL_Marker_12cm.png"), optimize=True)
    marker.save(os.path.join(DOC_DIR, "VEL_Marker_12cm.pdf"), resolution=254.0)  # 100 px/cm -> 12 cm
    print("marker png + pdf written")

    glb = build_glb()
    with open(os.path.join(MODEL_DIR, "atap_kampung_naga.glb"), "wb") as fh:
        fh.write(glb)
    print(f"glb written ({len(glb)} bytes)")


if __name__ == "__main__":
    main()
