# Türk yayı: a recurved composite bow icon with horn tips (siyah), a wrapped grip and a taut string; curl and colors vary.
from __future__ import annotations

import math

from cekirdek.ciz2b import Tuval, rng
from varliklar.silah._ortak import bitir

META = {
    "id": "silah/yay",
    "ad": "Yay",
    "aciklama": "Türk kompozit yayı ikonu: kıvrım, uç (siyah) rengi, kabza sargısı, kiriş, tohum.",
    "tur": "ikon",
    "secenekler": {"govde": "agac", "siyah": "altin", "kabza": "kece", "kiris": "ak", "kivrim": 1.0, "boyut": 32, "tohum": 1},
}


def _nokta(s: float, kiv: float, k: float):
    """s in -1..1 along the limb; grip forward (left), limbs drawn back towards the string, siyah tips flicking forward again."""
    y = 16 * k + s * 12.5 * k
    x = 12 * k + (s * s) * 9 * k
    uc = max(0.0, abs(s) - 0.7) / 0.3
    x -= uc * uc * 7.5 * k * kiv
    return x, y


def uret(o: dict, _govde3b=None):
    S = o["boyut"]
    k = S / 32
    r = rng(o["tohum"], "yay")
    t = Tuval(S, S)
    kiv = o["kivrim"] * r.uniform(0.85, 1.15)
    n = 40
    pts = [_nokta(-1 + 2 * i / (n - 1), kiv, k) for i in range(n)]
    # the string leaves from the siyah tips and lies on the limbs' outer bend (the string bridge), as on a strung Turkish bow
    top_ = _nokta(-1, kiv, k)
    alt = _nokta(1, kiv, k)
    kopru = max(_nokta(-0.75, kiv, k)[0], top_[0]) + 0.6 * k
    t.cizgi(top_[0], top_[1], kopru, _nokta(-0.75, kiv, k)[1], (0xCA, 0xC2, 0xBE) if o["kiris"] == "ak" else (0x84, 0x62, 0x49), sahip=1)
    t.cizgi(alt[0], alt[1], kopru, _nokta(0.75, kiv, k)[1], (0xCA, 0xC2, 0xBE) if o["kiris"] == "ak" else (0x84, 0x62, 0x49), sahip=1)
    top_ = (kopru, _nokta(-0.75, kiv, k)[1])
    alt = (kopru, _nokta(0.75, kiv, k)[1])
    t.cizgi(top_[0], top_[1], alt[0], alt[1], (0xCA, 0xC2, 0xBE) if o["kiris"] == "ak" else (0x84, 0x62, 0x49), sahip=1)
    for i in range(n - 1):
        s = -1 + 2 * i / (n - 1)
        kal = (2.2 - abs(s) * 1.1) * k
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        ang = math.atan2(y1 - y0, x1 - x0) + math.pi / 2
        dx, dy = math.cos(ang) * kal / 2, math.sin(ang) * kal / 2
        rampa = o["siyah"] if abs(s) > 0.8 else o["govde"]
        t.golgeli(t.maske_poligon([(x0 - dx, y0 - dy), (x1 - dx, y1 - dy), (x1 + dx, y1 + dy), (x0 + dx, y0 + dy)]), rampa,
                  sahip=2 if abs(s) > 0.8 else 3, kenar_koyu=False)
    gx, gy = _nokta(0, kiv, k)
    t.golgeli(t.maske_elips(gx, gy, 2.2 * k, 3.4 * k), o["kabza"], sahip=4)
    for j in (-1, 1):
        t.cizgi(gx - 2 * k, gy + j * 1.6 * k, gx + 2 * k, gy + j * 1.6 * k, (0xDA, 0xB1, 0x63), sahip=4)
    return bitir(t, S)
