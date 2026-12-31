# Effects as code: a frame with a colour buffer and an additive light buffer, a brush in local coordinates, particles and lights.
from __future__ import annotations

import math
import random

import numpy as np

from .palet import RAMPALAR, hx

BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16
BEYAZ = (1.0, 1.0, 1.0)
YERCEKIMI = 520.0  # px/s^2 at this pixel scale
TAU = math.tau


def renk(c) -> tuple:
    if isinstance(c, str):
        return tuple(v / 255 for v in hx(c))
    if max(c) > 1.0:
        return tuple(v / 255 for v in c)
    return tuple(c)


def rampa(ad_ya_da_liste, n: int | None = None) -> list[tuple]:
    r = RAMPALAR[ad_ya_da_liste] if isinstance(ad_ya_da_liste, str) else ad_ya_da_liste
    r = [renk(c) for c in r]
    if n and n != len(r):
        r = [r[round(i * (len(r) - 1) / max(1, n - 1))] for i in range(n)]
    return r


def adim(r: list, v: float) -> tuple:
    """Hard step along a ramp for v in 0..1: pixel art wants steps in colour, softness only in light."""
    return r[max(0, min(len(r) - 1, int(v * len(r))))]


class Kare:
    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.renk = np.zeros((h, w, 4), np.float32)
        self.isik = np.zeros((h, w, 3), np.float32)
        self.disari = 0  # draws that fell outside the canvas, for the checker

    def bitir(self) -> np.ndarray:
        """Colour over transparency plus light, glow baked into colour with alpha (reads as additive over dark scenes)."""
        a = self.renk[..., 3:4]
        rgb = self.renk[..., :3] * a + self.isik
        la = np.clip(self.isik.max(-1, keepdims=True), 0, 1)
        out_a = np.clip(np.maximum(a, la), 0, 1)
        out_rgb = np.where(out_a > 1e-4, rgb / np.maximum(out_a, 1e-4), 0)
        return (np.concatenate([np.clip(out_rgb, 0, 1), out_a], -1) * 255 + 0.5).astype(np.uint8)


class Firca:
    """Draws into a Kare in local coordinates: (0, 0) is the anchor (the feet, the point of impact), x right, y down."""

    def __init__(self, k: Kare, ox: float, oy: float, ayna=False):
        self.k, self.ox, self.oy, self.ayna = k, ox, oy, ayna

    def _xy(self, x, y):
        return int(math.floor(self.ox + (-x if self.ayna else x))), int(math.floor(self.oy + y))

    def _ic(self, sx, sy):
        if 0 <= sx < self.k.w and 0 <= sy < self.k.h:
            return True
        self.k.disari += 1
        return False

    def px(self, x, y, c):
        sx, sy = self._xy(x, y)
        if self._ic(sx, sy):
            self.k.renk[sy, sx] = (*renk(c), 1.0)

    def nokta(self, x, y, c, a=1.0):
        """One pixel, dithered against a 4x4 Bayer matrix: opaque pixels only, the pixel-art way to fade."""
        sx, sy = self._xy(x, y)
        if self._ic(sx, sy) and a > BAYER[sy % 4, sx % 4]:
            self.k.renk[sy, sx] = (*renk(c), 1.0)

    def karistir(self, x, y, c, a):
        sx, sy = self._xy(x, y)
        if self._ic(sx, sy) and a > 0:
            p = self.k.renk[sy, sx]
            na = a + p[3] * (1 - a)
            if na > 0:
                p[:3] = (np.array(renk(c)) * a + p[:3] * p[3] * (1 - a)) / na
            p[3] = na

    def disk(self, x, y, r, c, a=1.0, yumusak=0.6):
        """A truly translucent disc (smoke, mist, vapour), denser in the middle."""
        cx, cy = self._xy(x, y)
        R = int(math.ceil(r)) + 1
        x0, x1, y0, y1 = max(0, cx - R), min(self.k.w, cx + R + 1), max(0, cy - R), min(self.k.h, cy + R + 1)
        if x0 >= x1 or y0 >= y1:
            self.k.disari += 1
            return
        yy, xx = np.mgrid[y0:y1, x0:x1]
        d = np.hypot(xx + 0.5 - (self.ox + (-x if self.ayna else x)), yy + 0.5 - (self.oy + y)) / max(r, 0.5)
        al = np.where(d <= 1, a * (1 - yumusak * d * d), 0)
        p = self.k.renk[y0:y1, x0:x1]
        na = al + p[..., 3] * (1 - al)
        cc = np.array(renk(c), np.float32)
        safe = np.maximum(na, 1e-6)[..., None]
        p[..., :3] = np.where(na[..., None] > 0, (cc * al[..., None] + p[..., :3] * (p[..., 3] * (1 - al))[..., None]) / safe, p[..., :3])
        p[..., 3] = na

    def daire(self, x, y, r, c):
        cx, cy = self.ox + (-x if self.ayna else x), self.oy + y
        R = int(math.ceil(r)) + 1
        for sy in range(int(cy) - R, int(cy) + R + 1):
            for sx in range(int(cx) - R, int(cx) + R + 1):
                if (sx + 0.5 - cx) ** 2 + (sy + 0.5 - cy) ** 2 <= r * r and self._ic(sx, sy):
                    self.k.renk[sy, sx] = (*renk(c), 1.0)

    def cizgi(self, x0, y0, x1, y1, c, a=1.0):
        n = int(max(abs(x1 - x0), abs(y1 - y0), 1) * 1.5) + 1
        for i in range(n + 1):
            u = i / n
            self.nokta(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, c(u) if callable(c) else c, a(u) if callable(a) else a)

    def halka(self, x, y, r, c, a=1.0, sy=1.0, arka=None):
        """A ring, flattened by sy onto the floor (sy ~0.35); arka True keeps only the far half, False only the near half."""
        n = max(12, int(r * 7))
        for i in range(n):
            g = TAU * i / n
            if arka is not None and ((math.sin(g) < 0) != arka):
                continue
            self.nokta(x + math.cos(g) * r, y + math.sin(g) * r * sy, c, a)

    def isik(self, x, y, r, c, k=1.0):
        """Additive light: a soft pool that brightens whatever is under it and glows over nothing."""
        cx, cy = self.ox + (-x if self.ayna else x), self.oy + y
        R = int(math.ceil(r))
        x0, x1 = max(0, int(cx) - R), min(self.k.w, int(cx) + R + 1)
        y0, y1 = max(0, int(cy) - R), min(self.k.h, int(cy) + R + 1)
        if x0 >= x1 or y0 >= y1 or k <= 0:
            return
        yy, xx = np.mgrid[y0:y1, x0:x1]
        d = np.clip(1 - np.hypot(xx + 0.5 - cx, yy + 0.5 - cy) / max(r, 0.5), 0, 1)
        self.k.isik[y0:y1, x0:x1] += (d * d * k)[..., None] * np.array(renk(c), np.float32)

    def parilti(self, x, y, kol, c, uc=None, a=1.0):
        """A four-point glint: white heart, arms fading to the tip colour."""
        self.nokta(x, y, BEYAZ, a)
        for i in range(1, int(kol) + 1):
            col = c if i < kol else (uc or c)
            for dx, dy in ((i, 0), (-i, 0), (0, i), (0, -i)):
                self.nokta(x + dx, y + dy, col, a * (1 - i / (kol + 1)) * 1.4)


def dongu(t, periyot, adet, tohum, omur, fn):
    """Seamlessly looping particles: each is born somewhere in the period and lives `omur(rng)` seconds; fn(age, life, rng)."""
    for i in range(adet):
        r = random.Random(f"{tohum}:{i}")
        dogum = r.random() * periyot
        L = omur(r)
        yas = (t - dogum) % periyot
        if yas < L:
            fn(yas, L, r)


class Parcaciklar:
    """kivilcim: speed-stretched spark that falls and bounces; kor: rising cooling ember; duman: swelling translucent
    puff; toz: low spreading dust; yildiz: a twinkling glint. Stepped at 120 Hz by the runner, so motion is frame-rate free."""

    def __init__(self, tohum: int, kivilcim=("#ffffff", "#fff4dc", "#dab163", "#a67843")):
        self.r = random.Random(f"parcacik:{tohum}")
        self.p: list[dict] = []
        self.kiv = rampa(list(kivilcim))

    def at(self, tur, x, y, vx, vy, omur, c=None, boyut=1.0, gecikme=0.0):
        self.p.append({"t": tur, "x": x, "y": y, "vx": vx, "vy": vy, "L": omur, "yas": -gecikme, "c": c, "b": boyut})

    def guncelle(self, dt):
        for p in self.p:
            p["yas"] += dt
            if p["yas"] < 0:
                continue
            t = p["t"]
            if t == "kivilcim":
                p["vy"] += YERCEKIMI * dt
                p["vx"] *= 1 - 1.2 * dt
                if p["y"] > 0 and p["vy"] > 0:
                    p["y"], p["vy"], p["vx"] = 0, -p["vy"] * 0.35, p["vx"] * 0.6
            elif t == "kor":
                p["vy"] -= 25 * dt
                p["vx"] += math.sin(p["yas"] * 6 + p["x"]) * 30 * dt
                p["vx"] *= 1 - 1.5 * dt
            elif t in ("duman", "toz"):
                p["vx"] *= 1 - 2.2 * dt
                p["vy"] = p["vy"] * (1 - 2.2 * dt) - (14 if t == "duman" else 0) * dt
            p["x"] += p["vx"] * dt
            p["y"] += p["vy"] * dt
        self.p = [p for p in self.p if p["yas"] < p["L"]]

    def ciz(self, f: Firca):
        for p in self.p:
            if p["yas"] < 0:
                continue
            u = p["yas"] / p["L"]
            t = p["t"]
            if t == "kivilcim":
                sp = math.hypot(p["vx"], p["vy"]) or 1
                L = min(5.0, sp * 0.018) + 0.5
                c0 = adim(self.kiv, u)
                f.cizgi(p["x"], p["y"], p["x"] - p["vx"] / sp * L, p["y"] - p["vy"] / sp * L, c0, 1 - u * 0.6)
                f.isik(p["x"], p["y"], 3, c0, 0.25 * (1 - u))
            elif t == "kor":
                c0 = adim(self.kiv, 0.3 + u * 0.7)
                f.nokta(p["x"], p["y"], c0, 1.3 - u)
                f.isik(p["x"], p["y"], 2.5, c0, 0.18 * (1 - u))
            elif t == "duman":
                f.disk(p["x"], p["y"], p["b"] * (1 + u * 1.6), p["c"] or "#4e4949", 0.55 * (1 - u) ** 1.5)
            elif t == "toz":
                f.disk(p["x"], p["y"], p["b"] * (1 + u * 1.2), p["c"] or "#846249", 0.5 * (1 - u) ** 1.3, yumusak=0.8)
            elif t == "yildiz":
                k = math.sin(math.pi * u)
                f.parilti(p["x"], p["y"], 1 + int(p["b"] * k * 2), p["c"] or "#fff4dc", a=k)


class Isiklar:
    def __init__(self):
        self.l: list[list] = []

    def ekle(self, x, y, r, c, k, omur, gecikme=0.0):
        self.l.append([x, y, r, c, k, omur, -gecikme])

    def guncelle(self, dt):
        for i in self.l:
            i[6] += dt
        self.l = [i for i in self.l if i[6] < i[5]]

    def ciz(self, f: Firca):
        for x, y, r, c, k, L, yas in self.l:
            if yas >= 0:
                f.isik(x, y, r, c, k * (1 - yas / L) ** 2)
