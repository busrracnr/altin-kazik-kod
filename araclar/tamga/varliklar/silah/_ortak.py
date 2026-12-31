# Shared weapon-icon helpers: an oriented axis to lay shapes along, and the final outline + upscale.
from __future__ import annotations

import math

from cekirdek.ciz2b import Tuval


class Eksen:
    """Local frame along a weapon: u runs from the butt (0) to the tip (1), v is across, in pixels."""

    def __init__(self, a, b):
        self.ax, self.ay = a
        self.dx, self.dy = b[0] - a[0], b[1] - a[1]
        L = math.hypot(self.dx, self.dy)
        self.nx, self.ny = -self.dy / L, self.dx / L

    def p(self, u, v=0.0):
        return (self.ax + self.dx * u + self.nx * v, self.ay + self.dy * u + self.ny * v)

    def seri(self, pts):
        return [self.p(u, v) for u, v in pts]


def bitir(t: Tuval, boyut: int):
    t.dis_cizgi()
    im = t.resim()
    return im if im.width == boyut else im.resize((boyut, boyut), resample=0)
