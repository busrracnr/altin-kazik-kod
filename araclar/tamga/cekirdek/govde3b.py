# Tiny 3D body renderer: a creature is oriented ellipsoids, drawn orthographically from 8 yaw angles at the hero's 3/4 view, down to pixels.
from __future__ import annotations

import math
from dataclasses import dataclass

import numpy as np

from .palet import CIZGI, RAMPALAR

# world: x east, y up, z towards the viewer (south); models face +x
YONLER = {"east": 0, "south-east": -45, "south": -90, "south-west": -135, "west": 180, "north-west": 135, "north": 90, "north-east": 45}
EGIM = math.radians(32)  # camera pitch; matches the prototype's low top-down 3/4 look
ISIK = np.array([-0.45, 0.75, 0.5]) / np.linalg.norm([-0.45, 0.75, 0.5])


def rot(ax: str, deg: float) -> np.ndarray:
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    if ax == "x":
        return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
    if ax == "y":
        return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


@dataclass
class Parca:
    """An ellipsoid: centre, radii along its own axes, orientation matrix, ramp name, light offset and draw order tie-break."""
    c: tuple
    r: tuple
    R: np.ndarray
    rampa: str
    parlak: float = 0.0
    ad: str = ""
    doku: float = 1.0


def kemik(a, b, kalin: float, rampa: str, parlak=0.0, ad="") -> Parca:
    """A limb or neck from point a to point b: an ellipsoid stretched along the segment."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    L = float(np.linalg.norm(d)) or 1e-6
    x = d / L
    up = np.array([0, 0, 1.0]) if abs(x[2]) < 0.9 else np.array([0, 1.0, 0])
    y = np.cross(up, x); y /= np.linalg.norm(y)
    z = np.cross(x, y)
    return Parca(tuple((a + b) / 2), (L / 2 + kalin * 0.35, kalin, kalin), np.stack([x, y, z], 1), rampa, parlak, ad)


def top(c, r, rampa: str, R=None, parlak=0.0, ad="") -> Parca:
    return Parca(tuple(c), tuple(r if isinstance(r, (tuple, list)) else (r, r, r)), np.eye(3) if R is None else R, rampa, parlak, ad)


def ciz(parcalar: list[Parca], yon: str, w: int, h: int, ayak=(0.5, 0.74), olcek=1.0, golge=True) -> np.ndarray:
    """Render to an RGBA array; ayak is where the model origin (feet on the ground) lands, as a fraction of the canvas."""
    V = rot("x", math.degrees(EGIM)) @ rot("y", YONLER[yon])
    ox, oy = w * ayak[0], h * ayak[1]
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    X = (xx + 0.5 - ox) / olcek
    Y = -(yy + 0.5 - oy) / olcek
    derin = np.full((h, w), -1e9)
    renk = np.zeros((h, w, 3), np.uint8)
    kim = np.full((h, w), -1, np.int32)
    for i, p in enumerate(parcalar):
        Rv = V @ p.R
        M = Rv @ np.diag(1 / np.square(p.r)) @ Rv.T
        c = V @ np.array(p.c, float)
        dx, dy = X - c[0], Y - c[1]
        # (d + z e3)^T M (d + z e3) = 1, solved for the front-most z
        A = M[2, 2]
        B = 2 * (M[0, 2] * dx + M[1, 2] * dy)
        C = M[0, 0] * dx * dx + 2 * M[0, 1] * dx * dy + M[1, 1] * dy * dy - 1
        disc = B * B - 4 * A * C
        hit = disc >= 0
        if not hit.any():
            continue
        z = np.where(hit, (-B + np.sqrt(np.where(hit, disc, 0))) / (2 * A), -1e9) + c[2]
        on = hit & (z > derin)
        if not on.any():
            continue
        P = np.stack([dx, dy, z - c[2]], -1)
        n = P @ M.T
        n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
        # strong key light with a dark core shadow; parts low on the body sit in a little ambient occlusion
        ay = np.clip((dy + c[1]) / 40.0, 0, 1)
        l = np.clip(n @ ISIK, -1, 1) * 0.72 + 0.16 + p.parlak + (ay - 0.5) * 0.18
        # fur/grain hashed in the part's own coordinates, so it sticks to the body as it turns and walks
        loc = P @ Rv
        cell = np.floor(loc / np.array([2.6, 1.4, 2.6])).astype(np.int64)
        hsh = (cell[..., 0] * 73856093) ^ (cell[..., 1] * 19349663) ^ (cell[..., 2] * 83492791) ^ (i * 2654435761)
        l = l + ((hsh & 255) / 255.0 - 0.5) * 0.16 * p.doku
        ramp = np.array(RAMPALAR[p.rampa], np.uint8)
        idx = np.clip((l * len(ramp)).astype(int), 0, len(ramp) - 1)
        renk[on] = ramp[idx[on]]
        derin[on] = z[on]
        kim[on] = i
    dolu = kim >= 0
    up = np.roll(dolu, 1, 0); lf = np.roll(dolu, 1, 1)
    rim = dolu & (~up | ~lf)
    out_rim = renk.astype(int)
    renk[rim] = np.clip(out_rim[rim] * 1.18 + 10, 0, 255).astype(np.uint8)
    out = np.zeros((h, w, 4), np.uint8)
    out[dolu, :3] = renk[dolu]
    out[dolu, 3] = 255
    # contour: where neighbouring pixels jump in depth, darken the nearer side's far neighbour so parts read apart
    for dx_, dy_ in ((1, 0), (0, 1), (-1, 0), (0, -1)):
        nd = np.roll(np.roll(derin, dy_, 0), dx_, 1)
        nk = np.roll(np.roll(kim, dy_, 0), dx_, 1)
        seam = dolu & (nk >= 0) & (nk != kim) & (nd > derin + 2.5 / olcek)
        out[seam, :3] = (out[seam, :3].astype(int) * 55 // 100).astype(np.uint8)
    kom = np.zeros_like(dolu)
    for dx_, dy_ in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        kom |= np.roll(np.roll(dolu, dy_, 0), dx_, 1)
    out[kom & ~dolu] = (*CIZGI, 255)
    if golge:
        g = ((xx + 0.5 - ox) / (w * 0.2)) ** 2 + ((yy + 0.5 - oy) / (h * 0.035)) ** 2 <= 1
        g &= out[:, :, 3] == 0
        out[g] = (*CIZGI, 90)
    return out
