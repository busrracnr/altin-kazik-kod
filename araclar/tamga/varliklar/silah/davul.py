# Kam davulu: a shaman's frame drum icon with a painted hide (world tree, sun and moon, horse or stars), a wooden rim and iron pendants.
from __future__ import annotations

import math

from cekirdek.ciz2b import Tuval, rng
from cekirdek.palet import RAMPALAR
from varliklar.silah._ortak import bitir

META = {
    "id": "silah/davul",
    "ad": "Kam Davulu",
    "aciklama": "Kam davulu ikonu: deri üstü motif (agac, gunes, at, yildiz), çerçeve, boya rengi, çıngırak sayısı, tohum.",
    "tur": "ikon",
    "secenekler": {"motif": "agac", "deri": "ak", "cerceve": "agac", "boya": "kan", "cingirak": 3, "boyut": 32, "tohum": 1},
}


def _motif(t: Tuval, ad: str, cx, cy, rx, ry, renk, r, k):
    c = renk
    if ad == "agac":
        t.cizgi(cx, cy + ry * 0.75, cx, cy - ry * 0.7, c, sahip=7)
        for i, yy in enumerate((0.45, 0.1, -0.25)):
            w = rx * (0.62 - i * 0.14)
            t.cizgi(cx, cy + ry * yy, cx - w, cy + ry * (yy - 0.28), c, sahip=7)
            t.cizgi(cx, cy + ry * yy, cx + w, cy + ry * (yy - 0.28), c, sahip=7)
        t.cizgi(cx - rx * 0.7, cy + ry * 0.8, cx + rx * 0.7, cy + ry * 0.8, c, sahip=7)
    elif ad == "gunes":
        t.golgeli(t.maske_elips(cx - rx * 0.32, cy - ry * 0.1, 2.6 * k, 2.6 * k), "kan", sahip=7)
        for a in range(8):
            ang = a * math.tau / 8
            t.cizgi(cx - rx * 0.32 + math.cos(ang) * 3.8 * k, cy - ry * 0.1 + math.sin(ang) * 3.8 * k,
                    cx - rx * 0.32 + math.cos(ang) * 5 * k, cy - ry * 0.1 + math.sin(ang) * 5 * k, c, sahip=7)
        m = t.maske_elips(cx + rx * 0.4, cy - ry * 0.1, 2.6 * k, 2.6 * k) & ~t.maske_elips(cx + rx * 0.52, cy - ry * 0.18, 2.2 * k, 2.2 * k)
        t.golgeli(m, "kan", sahip=7)
        t.cizgi(cx - rx * 0.8, cy + ry * 0.4, cx + rx * 0.8, cy + ry * 0.4, c, sahip=7)
    elif ad == "at":
        pts = [(-0.55, 0.1), (-0.3, -0.05), (0.25, -0.05), (0.45, -0.35), (0.55, -0.3), (0.35, 0.05), (0.3, 0.1)]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            t.cizgi(cx + x0 * rx, cy + y0 * ry, cx + x1 * rx, cy + y1 * ry, c, sahip=7)
        for lx in (-0.4, -0.25, 0.15, 0.3):
            t.cizgi(cx + lx * rx, cy + 0.0 * ry, cx + (lx + r.uniform(-0.08, 0.08)) * rx, cy + 0.45 * ry, c, sahip=7)
        t.cizgi(cx - rx * 0.05, cy - 0.1 * ry, cx - rx * 0.05, cy - 0.55 * ry, c, sahip=7)
    else:
        for _ in range(7):
            a, d = r.uniform(0, math.tau), r.uniform(0.15, 0.7)
            x, y = cx + math.cos(a) * rx * d, cy + math.sin(a) * ry * d
            t.cizgi(x - k, y, x + k, y, c, sahip=7)
            t.cizgi(x, y - k, x, y + k, c, sahip=7)


def uret(o: dict, _govde3b=None):
    S = o["boyut"]
    k = S / 32
    r = rng(o["tohum"], "davul")
    t = Tuval(S, S)
    cx, cy, rx, ry = 16 * k, 14.5 * k, 11.5 * k, 12.5 * k
    dis = t.maske_elips(cx, cy, rx, ry)
    ic = t.maske_elips(cx, cy, rx - 2 * k, ry - 2 * k)
    t.golgeli(dis & ~ic, o["cerceve"], sahip=1)
    t.golgeli(ic, o["deri"], sahip=2, kenar_koyu=False)
    renk = RAMPALAR[o["boya"]][2]
    _motif(t, o["motif"], cx, cy, rx - 2 * k, ry - 2 * k, renk, r, k)
    n = max(0, min(5, int(o["cingirak"])))
    for i in range(n):
        a = math.pi / 2 + (i - (n - 1) / 2) * 0.38
        x, y = cx + math.cos(a) * (rx - 0.5 * k), cy + math.sin(a) * (ry - 0.5 * k)
        t.cizgi(x, y, x, y + 3 * k, (0x4E, 0x49, 0x49), sahip=8 + i)
        t.golgeli(t.maske_elips(x, y + 3.8 * k, 1.3 * k, 1.5 * k), "demir", sahip=8 + i)
    return bitir(t, S)
