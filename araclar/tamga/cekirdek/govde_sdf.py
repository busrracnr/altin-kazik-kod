# Signed-distance body renderer: parts melt into one smooth form, sphere-traced at the hero's 3/4 camera, then hand-finished like pixel art.
from __future__ import annotations

import math
from dataclasses import dataclass

import numpy as np

from .govde3b import EGIM, YONLER, rot
from .palet import CIZGI, PARLAK, RAMPALAR

ISIK = np.array([-0.5, 0.78, 0.38]) / np.linalg.norm([-0.5, 0.78, 0.38])
YARIM = (ISIK + np.array([0, 0, 1.0])) / np.linalg.norm(ISIK + np.array([0, 0, 1.0]))


@dataclass
class Sekil:
    """'elips' (c, r, R) or 'koni' (a, b, r1, r2: a rounded cone, for tapering limbs, snouts, ears, tails)."""
    tur: str
    rampa: str
    a: np.ndarray
    b: np.ndarray = None
    r: np.ndarray = None
    R: np.ndarray = None
    r1: float = 0.0
    r2: float = 0.0
    yumusak: float = 4.0  # blend radius into everything drawn before it
    kurk: float = 0.0  # fur: roughens the silhouette into tufts and gets painted strokes
    parlak: float = 0.0
    etiket: str = ""  # "bacak" parts on the far side of the body are drawn a step darker
    parilti: float = 0.0  # 0..1 specular glint (wet nose, eyes, metal)
    desen: float = 0.0  # how ragged this marking's colour border is (fur-like edge instead of a clean patch)


@dataclass
class Isaret:
    """A painted detail at a model-space point, drawn after shading if it faces the camera: goz, burun, agiz, kulak."""
    tur: str
    p: np.ndarray
    q: np.ndarray = None
    renk: str = "goz"


def elips(c, r, rampa, R=None, yumusak=4.0, kurk=0.0, parlak=0.0, etiket="", parilti=0.0, desen=0.0) -> Sekil:
    return Sekil("elips", rampa, np.array(c, float), r=np.array(r, float), R=np.eye(3) if R is None else R,
                 yumusak=yumusak, kurk=kurk, parlak=parlak, etiket=etiket, parilti=parilti, desen=desen)


def koni(a, b, r1, r2, rampa, yumusak=3.0, kurk=0.0, parlak=0.0, etiket="", parilti=0.0, desen=0.0) -> Sekil:
    return Sekil("koni", rampa, np.array(a, float), b=np.array(b, float), r1=r1, r2=r2, yumusak=yumusak, kurk=kurk,
                 parlak=parlak, etiket=etiket, parilti=parilti, desen=desen)


def isaret(tur, p, q=None, renk="goz") -> Isaret:
    return Isaret(tur, np.array(p, float), None if q is None else np.array(q, float), renk)


def _d(s: Sekil, p: np.ndarray) -> np.ndarray:
    if s.tur == "elips":
        q = (p - s.a) @ s.R
        k0 = np.linalg.norm(q / s.r, axis=-1)
        k1 = np.linalg.norm(q / (s.r * s.r), axis=-1) + 1e-9
        return k0 * (k0 - 1) / k1
    # exact rounded cone (Inigo Quilez)
    ba = s.b - s.a
    l2 = float(ba @ ba) or 1e-9
    rr = s.r1 - s.r2
    a2 = l2 - rr * rr
    il2 = 1.0 / l2
    pa = p - s.a
    y = pa @ ba
    z = y - l2
    x2 = np.sum(np.square(pa * l2 - y[..., None] * ba), -1)
    y2, z2 = y * y * l2, z * z * l2
    k = math.copysign(1, rr) * rr * rr * x2
    d_b = np.sqrt(x2 + z2) * il2 - s.r2
    d_a = np.sqrt(x2 + y2) * il2 - s.r1
    d_m = (np.sqrt(np.maximum(x2 * a2 * il2, 0)) + y * rr) * il2 - s.r1
    return np.where(np.sign(z) * a2 * z2 > k, d_b, np.where(np.sign(y) * a2 * y2 < k, d_a, d_m))


def _tutam(p: np.ndarray) -> np.ndarray:
    """Cheap smooth 3D ripple, in 0..1, for fur tufts on the silhouette."""
    return 0.5 + 0.25 * (np.sin(p[..., 0] * 0.9 + p[..., 1] * 1.7) * np.sin(p[..., 2] * 1.3 - p[..., 0] * 0.6)
                         + np.sin(p[..., 1] * 2.3 + p[..., 2] * 0.7))


def alan(sekiller: list[Sekil], p: np.ndarray, kim=False):
    d = best = bi = None
    for i, s in enumerate(sekiller):
        di = _d(s, p)
        if s.kurk:
            di = di - s.kurk * _tutam(p)
        if d is None:
            d, best, bi = di, di, np.zeros(di.shape, np.int32)
            continue
        k = s.yumusak
        h = np.clip(0.5 + 0.5 * (d - di) / k, 0, 1)
        d = d * (1 - h) + di * h - k * h * (1 - h)
        if kim:
            dm = di
            if s.desen:
                cell = np.floor(p / 1.7).astype(np.int64)
                jit = (((cell[..., 0] * 73856093) ^ (cell[..., 1] * 19349663) ^ (cell[..., 2] * 83492791)) & 255) / 255.0
                dm = di + s.desen * (jit - 0.5) + s.desen * 0.6 * (_tutam(p * 1.6) - 0.5)
            near = dm < best
            best = np.where(near, dm, best)
            bi = np.where(near, i, bi)
    return (d, bi) if kim else d


def ciz(parcalar: list, yon: str, w: int, h: int, ayak=(0.5, 0.74), golge=True) -> np.ndarray:
    # numpy 2 on Apple Accelerate raises spurious matmul FP warnings; results are unaffected
    with np.errstate(all="ignore"):
        sek = [p for p in parcalar if isinstance(p, Sekil)]
        isr = [p for p in parcalar if isinstance(p, Isaret)]
        return _ciz(sek, isr, yon, w, h, ayak, golge)


def _komsu_say(m: np.ndarray) -> np.ndarray:
    return sum(np.roll(np.roll(m, dy, 0), dx, 1).astype(int) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))


def _ciz(sekiller, isaretler, yon, w, h, ayak, golge) -> np.ndarray:
    V = rot("x", math.degrees(EGIM)) @ rot("y", YONLER[yon])
    ox, oy = w * ayak[0], h * ayak[1]
    pts = []
    for s in sekiller:
        pts += [(s.a, float(s.r.max()) + 3)] if s.tur == "elips" else [(s.a, s.r1 + 3), (s.b, s.r2 + 3)]
    vs = np.array([V @ c for c, _ in pts])
    rad = np.array([r for _, r in pts])
    x0 = int(max(0, math.floor(ox + (vs[:, 0] - rad).min())))
    x1 = int(min(w, math.ceil(ox + (vs[:, 0] + rad).max())))
    y0 = int(max(0, math.floor(oy - (vs[:, 1] + rad).max())))
    y1 = int(min(h, math.ceil(oy - (vs[:, 1] - rad).min())))
    zmax, zmin = float((vs[:, 2] + rad).max()), float((vs[:, 2] - rad).min())
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(float)
    X, Y = xx + 0.5 - ox, -(yy + 0.5 - oy)
    z = np.full(X.shape, zmax)
    aktif = np.ones(X.shape, bool)
    vur = np.zeros(X.shape, bool)
    for _ in range(64):
        idx = np.nonzero(aktif)
        if len(idx[0]) == 0:
            break
        pv = np.stack([X[idx], Y[idx], z[idx]], -1)
        d = alan(sekiller, pv @ V)
        z[idx] -= np.maximum(d, 0.05) * 0.9
        hit = d < 0.3
        vur[idx[0][hit], idx[1][hit]] = True
        dur = hit | (z[idx] < zmin)
        aktif[idx[0][dur], idx[1][dur]] = False
    out = np.zeros((h, w, 4), np.uint8)
    hy, hx = np.nonzero(vur)
    if len(hy) == 0:
        return out
    pv = np.stack([X[hy, hx], Y[hy, hx], z[hy, hx]], -1)
    pm = pv @ V
    _, kim = alan(sekiller, pm, kim=True)
    e = 0.6
    n = np.stack([alan(sekiller, pm + np.array(dv)) - alan(sekiller, pm - np.array(dv)) for dv in ((e, 0, 0), (0, e, 0), (0, 0, e))], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
    nv = n @ V.T
    occ = np.zeros(len(hy))
    for i, hh in enumerate((2.0, 4.5, 8.0)):
        occ += np.clip(hh - alan(sekiller, pm + n * hh), 0, None) / hh * (0.5 ** i)
    ao = np.clip(1 - occ * 0.55, 0, 1)
    lam = np.clip(nv @ ISIK, -1, 1)
    S = sekiller
    parlak = np.array([S[i].parlak for i in kim])
    kurk = np.array([S[i].kurk > 0 for i in kim])
    gloss = np.array([S[i].parilti for i in kim])
    # far-side legs sit a step back in value, like a painter separates near and far limbs
    govde_z = float(np.mean([(V @ s.a)[2] for s in S if s.etiket != "bacak"]))
    uzak = np.array([S[i].etiket == "bacak" and (V @ S[i].a)[2] < govde_z for i in kim])
    names = sorted({s.rampa for s in S})
    rid = {nm: i for i, nm in enumerate(names)}
    ramps = [RAMPALAR[nm] for nm in names]
    ri = np.array([rid[S[i].rampa] for i in kim])
    L = np.array([len(ramps[r]) for r in ri])
    # a painter's four tones per material: shadow, base, light, highlight; everything else only shifts whole steps
    ton = np.select([lam < -0.15, lam < 0.35, lam < 0.8], [0, 1, 2], 3)
    yer = np.round(np.array([0.2, 0.45, 0.7, 0.86])[ton] * (L - 1)).astype(int)
    adim = np.round(parlak / 0.12).astype(int) - (ao < 0.55).astype(int) - uzak.astype(int)
    bi = np.clip(yer + adim, 0, L - 1)
    # painted fur strokes: short dark dashes that run along the body in model space, so they stay put as it moves
    f = pm[:, 0] * 0.22 + pm[:, 1] * 0.55 + np.sin(pm[:, 2] * 0.8 + pm[:, 0] * 0.3) * 1.2
    cell = np.floor(pm / np.array([5.0, 3.5, 3.5])).astype(np.int64)
    hsh = ((cell[:, 0] * 73856093) ^ (cell[:, 1] * 19349663) ^ (cell[:, 2] * 83492791)) & 255
    cizik = kurk & ((f % 3.1) < 0.55) & (hsh > 70) & (ton >= 1) & (ton <= 2)
    bi = np.where(cizik, bi - 1, bi)
    spec = np.clip(nv @ YARIM, 0, 1) ** 24
    bi = np.where((spec * (0.35 + gloss) > 0.3) & (lam > 0.3), L - 1, bi)
    Yh, Xh = hy + y0, hx + x0
    band = np.zeros((h, w), np.int32)
    ramp_id = np.full((h, w), -1, np.int32)
    derin = np.full((h, w), -1e9)
    band[Yh, Xh] = bi
    ramp_id[Yh, Xh] = ri
    derin[Yh, Xh] = pv[:, 2]
    dolu = ramp_id >= 0
    # clean the silhouette: drop one-pixel spikes a hand would never leave
    for _ in range(2):
        spike = dolu & (_komsu_say(dolu) <= 1)
        ramp_id[spike] = -1
        dolu = ramp_id >= 0
    # cluster cleanup: a pixel unlike all four neighbours takes their most common step (no orphan pixels)
    for _ in range(2):
        nb = [np.roll(np.roll(band, dy, 0), dx, 1) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        same_r = [np.roll(np.roll(ramp_id, dy, 0), dx, 1) == ramp_id for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        diff = np.ones_like(dolu)
        for b_, s_ in zip(nb, same_r):
            diff &= ~(s_ & (b_ == band))
        stack = np.stack(nb, -1)
        mode = np.apply_along_axis(lambda a: np.bincount(a.clip(0)).argmax(), -1, stack[diff & dolu]) if (diff & dolu).any() else None
        if mode is not None:
            band[diff & dolu] = mode
    # rim light on the top and left silhouette edge
    up = np.roll(dolu, 1, 0); lf = np.roll(dolu, 1, 1)
    band[dolu & (~up | ~lf)] += 1
    # contour only where one limb passes in front of another with a real depth gap
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nd = np.roll(np.roll(derin, dy, 0), dx, 1)
        nr = np.roll(np.roll(ramp_id, dy, 0), dx, 1)
        band[dolu & (nr >= 0) & (nd > derin + 7)] = 0
    for r, ramp in enumerate(ramps):
        m = ramp_id == r
        cols = np.array(ramp, np.uint8)
        out[m, :3] = cols[np.clip(band[m], 0, len(ramp) - 1)]
        out[m, 3] = 255
    # outline: line colour all round, the colour's own darkest step only where the light hits the top-left edge
    kom = _komsu_say(dolu) > 0
    edge = kom & ~dolu
    out[edge] = (*CIZGI, 255)
    for dx, dy in ((0, 1), (1, 0)):
        src_r = np.roll(np.roll(ramp_id, -dy, 0), -dx, 1)
        src_b = np.roll(np.roll(band, -dy, 0), -dx, 1)
        for r, ramp in enumerate(ramps):
            m = edge & (src_r == r) & (src_b >= len(ramp) - 2)
            out[m, :3] = ramp[0]
    # painted details: eyes with a socket and a glint, a nose highlight, a mouth line, darker inner ears
    for s in isaretler:
        q = V @ s.p
        px, py = int(round(ox + q[0] - 0.5)), int(round(oy - q[1] - 0.5))
        if not (0 <= px < w and 0 <= py < h) or not dolu[py, px] or derin[py, px] - q[2] > 2.5:
            continue
        if s.tur == "goz":
            g = RAMPALAR[s.renk]
            if sum(out[py, px, :3]) < 90:
                out[py, px, :3] = g[-1]
                if px + 1 < w and dolu[py, px + 1]:
                    out[py, px + 1, :3] = g[-2]
                continue
            for ex in (-1, 0, 1, 2):
                for ey in (-1, 0, 1):
                    tx, ty = px + ex, py + ey
                    if 0 <= tx < w and 0 <= ty < h and dolu[ty, tx] and (ex in (-1, 2) or ey != 0):
                        out[ty, tx, :3] = CIZGI
            out[py, px, :3] = g[-1]
            if px + 1 < w:
                out[py, px + 1, :3] = g[-2]
        elif s.tur == "burun":
            for ex in (-1, 0, 1):
                if 0 <= px + ex < w and dolu[py, px + ex]:
                    out[py, px + ex, :3] = CIZGI
            if py > 0 and dolu[py - 1, px]:
                out[py - 1, px, :3] = (0xC4, 0xBC, 0xB4)
        elif s.tur in ("agiz", "kulak") and s.q is not None:
            q2 = V @ s.q
            qx, qy = ox + q2[0] - 0.5, oy - q2[1] - 0.5
            for k in range(9):
                tx = int(round(px + (qx - px) * k / 8)); ty = int(round(py + (qy - py) * k / 8))
                if 0 <= tx < w and 0 <= ty < h and dolu[ty, tx]:
                    out[ty, tx, :3] = CIZGI if s.tur == "agiz" else (out[ty, tx, :3] * 0.6).astype(np.uint8)
    if golge:
        gy, gx = np.mgrid[0:h, 0:w]
        gm = ((gx + 0.5 - ox) / (w * 0.21)) ** 2 + ((gy + 0.5 - oy) / (h * 0.032)) ** 2 <= 1
        gm &= out[:, :, 3] == 0
        out[gm] = (*CIZGI, 90)
    return out
