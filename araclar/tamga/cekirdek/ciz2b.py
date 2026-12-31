# 2D pixel helpers on a numpy RGBA canvas: lines, discs, polygons, ramp-shaded shapes, outlines and seeded randomness.
from __future__ import annotations

import math
import random

import numpy as np
from PIL import Image

from .palet import CIZGI, RAMPALAR


class Tuval:
    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)
        self.malz = np.full((h, w), -1, np.int16)  # which shape owns a pixel, for inner contour lines

    def px(self, x, y, rgb, a=255, sahip=-1):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = (*rgb, a)
            if sahip >= 0:
                self.malz[y, x] = sahip

    def cizgi(self, x0, y0, x1, y1, rgb, kalin=1, sahip=-1):
        n = int(max(abs(x1 - x0), abs(y1 - y0), 1) * 2)
        for i in range(n + 1):
            x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
            for k in range(kalin):
                off = k - kalin // 2
                if abs(x1 - x0) > abs(y1 - y0):
                    self.px(x, y + off, rgb, sahip=sahip)
                else:
                    self.px(x + off, y, rgb, sahip=sahip)

    def golgeli(self, maske: np.ndarray, rampa: str, isik=(-0.6, -0.8), sahip=0, kenar_koyu=True):
        """Fill a boolean mask, lit from the top-left: distance to the lit edge picks the ramp step."""
        r = RAMPALAR[rampa]
        ys, xs = np.nonzero(maske)
        if len(xs) == 0:
            return
        cx, cy = xs.mean(), ys.mean()
        span = max(np.ptp(xs), np.ptp(ys), 1) / 2 + 0.5
        lx, ly = isik
        v = 0.55 - ((xs - cx) * lx + (ys - cy) * ly) / span * 0.45
        up = np.roll(maske, 1, 0); up[0] = False
        dn = np.roll(maske, -1, 0); dn[-1] = False
        lf = np.roll(maske, 1, 1); lf[:, 0] = False
        rt = np.roll(maske, -1, 1); rt[:, -1] = False
        top = ~up[ys, xs] | ~lf[ys, xs]
        bot = ~dn[ys, xs] | ~rt[ys, xs]
        v = v + np.where(top, 0.22, 0) - np.where(bot & kenar_koyu, 0.2, 0)
        idx = np.clip((v * len(r)).astype(int), 0, len(r) - 1)
        cols = np.array(r, np.uint8)[idx]
        self.a[ys, xs, :3] = cols
        self.a[ys, xs, 3] = 255
        self.malz[ys, xs] = sahip

    def maske_poligon(self, pts) -> np.ndarray:
        img = Image.new("L", (self.w, self.h), 0)
        from PIL import ImageDraw
        ImageDraw.Draw(img).polygon([(float(x), float(y)) for x, y in pts], fill=1)
        return np.array(img, bool)

    def maske_elips(self, cx, cy, rx, ry) -> np.ndarray:
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        return ((xx + 0.5 - cx) / max(rx, 0.5)) ** 2 + ((yy + 0.5 - cy) / max(ry, 0.5)) ** 2 <= 1

    def dis_cizgi(self, rgb=CIZGI, ic_cizgi=True):
        """1 px outline round the silhouette, and a darker seam where two different shapes touch."""
        dolu = self.a[:, :, 3] > 0
        kom = np.zeros_like(dolu)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            kom |= np.roll(np.roll(dolu, dy, 0), dx, 1)
        dis = kom & ~dolu
        self.a[dis] = (*rgb, 255)
        if ic_cizgi:
            m = self.malz
            sag = np.roll(m, -1, 1); alt = np.roll(m, -1, 0)
            seam = dolu & (((sag != m) & (sag >= 0) & (m >= 0) & (sag > m)) | ((alt != m) & (alt >= 0) & (m >= 0) & (alt > m)))
            self.a[seam, :3] = (self.a[seam, :3] * 0.55).astype(np.uint8)

    def resim(self) -> Image.Image:
        return Image.fromarray(self.a, "RGBA")


def rng(tohum: int, *tuz) -> random.Random:
    return random.Random(":".join(map(str, (tohum,) + tuz)))  # str seeds are stable across runs; hash() of str is not


def yay_egrisi(n: int, f):
    return [f(i / (n - 1)) for i in range(n)]


TAU = math.tau
