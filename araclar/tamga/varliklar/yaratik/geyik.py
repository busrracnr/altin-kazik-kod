# Ak Geyik: the sacred white deer; slender body, long thin legs on hooves, an upright neck, and branching antlers with golden tips.
from __future__ import annotations

import math

from cekirdek import govde_sdf as G
from cekirdek import iskelet as I
from cekirdek.ciz2b import rng
from cekirdek.govde3b import rot

META = {
    "id": "yaratik/geyik",
    "ad": "Geyik",
    "aciklama": "Dört ayaklı geyik: Ak Geyik (tarafsız kutsal varlık) ya da kahverengi av geyiği. Boynuz dal sayısı, renk, boy, tohum.",
    "tur": "karakter",
    "boyut": [256, 256],
    "ayak": [0.5, 0.734],
    "animasyonlar": {"Idle": {"kare": 8, "fps": 8, "dongu": True}, "Walk": {"kare": 8, "fps": 10, "dongu": True}},
    "secenekler": {"post": "ak_post", "karin": "ak_post", "boynuz": "boynuz", "goz": "goz_koyu", "dal": 3, "boy": 1.0, "tohum": 1},
}


def _boynuz(S, kok, yan, dal, b, r, rampa):
    """A main beam that sweeps out and back, then hooks forward at the top; long tines rise forward off it; tips glint."""
    gov = [kok]
    x, y, z = kok
    adimlar = [(-3.5, 5.0, 3.6), (-3.8, 5.5, 3.0), (-2.5, 6.0, 2.2), (-0.8, 6.0, 1.2), (1.2, 5.2, 0.2), (2.6, 4.0, -0.6)]
    for dx, dy, dz in adimlar:
        x, y, z = x + dx * b, y + dy * b, z + yan * dz * b
        gov.append((x, y, z))
    for i, (a, c) in enumerate(zip(gov, gov[1:])):
        S.append(G.koni(a, c, (2.2 - i * 0.25) * b, (1.95 - i * 0.25) * b, rampa, yumusak=0.8, parlak=0.04 * i))
    S.append(G.elips(gov[0], (2.6 * b, 1.6 * b, 2.6 * b), rampa, yumusak=0.8, parlak=-0.1))
    for k in range(min(dal, 4)):
        a = gov[(1, 2, 3, 4)[k]]
        L = (10 - k * 1.2 + r.uniform(-0.8, 1.0)) * b
        uc = (a[0] + L * 0.78, a[1] + L * 0.62, a[2] + yan * r.uniform(0.0, 1.2) * b)
        S.append(G.koni(a, uc, (1.6 - k * 0.12) * b, 0.7 * b, rampa, yumusak=0.8, parlak=0.12, parilti=0.35))
    S.append(G.elips(gov[-1], (1.0 * b, 1.0 * b, 1.0 * b), rampa, yumusak=0.5, parlak=0.3, parilti=0.6))


def govde(t: float, anim: str, o: dict) -> list:
    r = rng(o["tohum"], "geyik")
    b = o["boy"]
    post, karin = o["post"], o["karin"]
    yuru = anim == "Walk"
    faz = t * math.tau
    nefes = math.sin(faz) * (0.4 if not yuru else 0.15)
    zip_ = (abs(math.sin(faz * 2)) - 0.5) * 1.0 if yuru else 0.0
    y = lambda v: v * b + zip_
    S = []
    S.append(G.elips((0, y(51), 0), (b * 21, b * (11 + nefes * 0.3), b * 9.2), post, R=rot("z", 2)))
    S.append(G.elips((b * 13, y(51), 0), (b * 11, b * 13, b * 9.2), post, yumusak=5 * b))
    S.append(G.elips((b * -15, y(52.5), 0), (b * 11, b * 12, b * 9.4), post, yumusak=5 * b))
    S.append(G.elips((b * 1, y(45.5), 0), (b * 15, b * 4.5, b * 7), karin, yumusak=4 * b, parlak=0.12, desen=1.6))
    S.append(G.elips((b * -2, y(60), 0), (b * 17, b * 3.5, b * 6.5), post, R=rot("z", 2), yumusak=3 * b, parlak=-0.16, desen=2.0))
    egil = math.sin(faz * 2) * 1.2 if yuru else nefes * 1.5
    bas = (b * 30, y(76) + egil, 0)
    S.append(G.koni((b * 16, y(56), 0), (bas[0] - 3 * b, bas[1] - 3 * b, 0), 8.5 * b, 4.6 * b, post, yumusak=5 * b))
    S.append(G.elips((b * 19, y(57), 0), (b * 6, b * 7, b * 7), karin, yumusak=3 * b, parlak=0.1, desen=1.4))
    S.append(G.elips(bas, (b * 6.2, b * 5, b * 4.7), post, yumusak=2.5 * b))
    S.append(G.koni((bas[0] + 3 * b, bas[1] - 1 * b, 0), (bas[0] + 11 * b, bas[1] - 5 * b, 0), 3.6 * b, 2 * b, karin, yumusak=2 * b, parlak=0.05))
    S.append(G.elips((bas[0] + 11.4 * b, bas[1] - 5 * b, 0), (b * 1.5, b * 1.3, b * 1.4), "kara", yumusak=0.4, parilti=1.0))
    S.append(G.isaret("burun", (bas[0] + 11.8 * b, bas[1] - 3.6 * b, 0)))
    for zz in (-1, 1):
        S.append(G.koni((bas[0] - 2 * b, bas[1] + 2.5 * b, zz * 3 * b), (bas[0] - 5 * b, bas[1] + 5 * b, zz * 8.5 * b), 2.3 * b, 0.6 * b, post, yumusak=1.2 * b))
        S.append(G.isaret("kulak", (bas[0] - 3 * b, bas[1] + 3.6 * b, zz * 4.6 * b), (bas[0] - 4.5 * b, bas[1] + 4.6 * b, zz * 7.6 * b)))
        S.append(G.isaret("goz", (bas[0] + 3.2 * b, bas[1] + 1.4 * b, zz * 3.9 * b), renk=o["goz"]))
        _boynuz(S, (bas[0] - 1 * b, bas[1] + 4 * b, zz * 2.2 * b), zz, int(o["dal"]), b, rng(o["tohum"], "boynuz", zz if o["tohum"] % 2 else 1), o["boynuz"])
    sw = math.sin(faz * 2 + 0.5) * 1.5
    S.append(G.koni((b * -23, y(58), 0), (b * -27, y(56) + sw, 0), 3.2 * b, 2.6 * b, karin, yumusak=2 * b, kurk=0.6))
    adim = 9 * b if yuru else 0.0
    for zz, f in ((-1, 0.0), (1, math.pi)):
        I.on_bacak(S, (b * 13, y(44), zz * 4.8 * b), faz + f, adim, 6 * b, 15 * b, 16 * b, 4.8 * b, 1.8 * b, 1.7 * b, post, "kara", bilek_boy=5 * b, toynak=True)
        I.arka_bacak(S, (b * -15, y(46), zz * 4.8 * b), faz + f + math.pi, adim, 6 * b, 16 * b, 15 * b, 7 * b, 1.8 * b, 1.7 * b, post, "kara",
                     topuk_geri=5 * b, topuk_boy=14 * b, toynak=True)
    return S


def uret(o: dict, _g=None) -> dict:
    return I.uret8(META, govde, o)


def tek(o: dict, yon="south-east", anim="Walk", t=0.25):
    return I.tek(META, govde, o, yon, anim, t)
