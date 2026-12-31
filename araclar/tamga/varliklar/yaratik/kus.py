# Kara Kuş: a great eagle in flight; wings built from overlapping feather plates that bend more towards the tip, splayed primaries, a fanned tail.
from __future__ import annotations

import math

import numpy as np

from cekirdek import govde_sdf as G
from cekirdek import iskelet as I
from cekirdek.ciz2b import rng
from cekirdek.govde3b import rot

META = {
    "id": "yaratik/kus",
    "ad": "Kuş",
    "aciklama": "Uçan büyük kuş: Kara Kuş (Er-Töştük'ü göğe taşıyan kartal), Merküt, Akbaba. Kanat açıklığı, renk, uçuş yüksekliği, tohum.",
    "tur": "karakter",
    "boyut": [256, 256],
    "ayak": [0.5, 0.734],
    "animasyonlar": {"Fly": {"kare": 10, "fps": 12, "dongu": True}, "Glide": {"kare": 12, "fps": 8, "dongu": True}},
    "secenekler": {"post": "kuzgun", "tuy_ucu": "kuzgun", "ense": "boz", "gaga": "altin", "goz": "altin", "kanat": 1.0, "boy": 1.0, "yukseklik": 58.0, "tohum": 1},
}


def _kanat(S, omuz, yan, aci, kivrim, L, b, o):
    """One wing in its own frame (span along +z), rotated about the body axis by the flap angle, bending more outward."""
    n = 9
    for i in range(n):
        u = (i + 0.5) / n
        on = (7.5 - 1.5 * u - 2.5 * max(0, u - 0.6)) * b
        arka = (-15 + 3 * u + 6 * max(0, u - 0.55)) * b
        cx = omuz[0] + (on + arka) / 2
        phi = math.radians(aci + kivrim * u * u)
        R = rot("x", -yan * math.degrees(phi))
        # integrate the bend so the wing is one continuous surface, not a straight slab tilted at the root
        ys = sum(math.sin(math.radians(aci + kivrim * ((k + 0.5) / n) ** 2)) for k in range(i)) * (L / n)
        zs = sum(math.cos(math.radians(aci + kivrim * ((k + 0.5) / n) ** 2)) for k in range(i)) * (L / n)
        c = (cx, omuz[1] + ys + math.sin(phi) * (L / n) * 0.5, omuz[2] + yan * (zs + math.cos(phi) * (L / n) * 0.5))
        S.append(G.elips(c, ((on - arka) / 2, 1.6 * b, (L / n) * 0.78), o["tuy_ucu"], R=R, yumusak=1.6 * b, parlak=-0.22, kurk=0.3))
        # a lighter band of coverts along the leading edge, so the wing reads as two layers of feathers
        cov = (c[0] + (on - arka) * 0.22, c[1] + math.cos(phi) * 0.9 * b * (1 if True else 0), c[2])
        S.append(G.elips(cov, ((on - arka) * 0.3, 1.5 * b, (L / n) * 0.7), o["post"], R=R, yumusak=1.0 * b, parlak=0.02, desen=1.4))
        if i == n - 1:
            tip = c
    # primaries: long separate fingers fanning out from the wing tip, with gaps between them
    for k in range(5):
        f = (k - 2) / 2
        ang = math.radians(aci + kivrim)
        L2 = (19 - abs(f + 0.5) * 3.5) * b
        dx = (0.6 - k * 0.55) * L2 * 0.55
        uc = (tip[0] + dx, tip[1] + math.sin(ang) * L2, tip[2] + yan * math.cos(ang) * L2)
        kok = (tip[0] + (1.5 - k * 1.6) * b, tip[1], tip[2])
        S.append(G.koni(kok, uc, 1.7 * b, 0.5 * b, o["tuy_ucu"], yumusak=0.3 * b, parlak=-0.25))


def govde(t: float, anim: str, o: dict) -> list:
    r = rng(o["tohum"], "kus")
    b = o["boy"]
    faz = t * math.tau
    ucus = anim == "Fly"
    aci = (38 * math.sin(faz) - 5) if ucus else (8 + 4 * math.sin(faz))
    kivrim = (-28 * math.sin(faz + 0.8)) if ucus else 6
    h = o["yukseklik"] * b - (3.5 * math.sin(faz) if ucus else 1.5 * math.sin(faz))
    post = o["post"]
    S = []
    S.append(G.elips((0, h, 0), (b * 15, b * 8.5, b * 8.5), post, R=rot("z", -4), kurk=0.5, parlak=-0.1))
    S.append(G.elips((b * 8, h + 0.5 * b, 0), (b * 10, b * 9, b * 8.8), post, yumusak=4 * b, kurk=0.6, parlak=-0.08))
    bas = (b * 23, h + 5.5 * b, 0)
    S.append(G.koni((b * 13, h + 3 * b, 0), (bas[0] - 2 * b, bas[1], 0), 6.5 * b, 5 * b, post, yumusak=3 * b, kurk=0.9, parlak=0.08))
    S.append(G.elips(bas, (b * 6, b * 5.2, b * 4.8), post, yumusak=2.5 * b, parlak=0.12))
    S.append(G.elips((bas[0] - 3 * b, bas[1] + 1.5 * b, 0), (b * 6, b * 4.5, b * 5.2), o["ense"], yumusak=2 * b, kurk=0.8, desen=1.6, parlak=0.05))
    S.append(G.koni((bas[0] + 4 * b, bas[1] + 0.5 * b, 0), (bas[0] + 9 * b, bas[1] - 1.5 * b, 0), 2.6 * b, 1.4 * b, o["gaga"], yumusak=0.8 * b, parilti=0.6))
    S.append(G.koni((bas[0] + 9 * b, bas[1] - 1.5 * b, 0), (bas[0] + 9.5 * b, bas[1] - 4 * b, 0), 1.4 * b, 0.4 * b, o["gaga"], yumusak=0.5 * b))
    for zz in (-1, 1):
        S.append(G.isaret("goz", (bas[0] + 2.4 * b, bas[1] + 1.8 * b, zz * 3.9 * b), renk=o["goz"]))
        S.append(G.isaret("agiz", (bas[0] + 8.5 * b, bas[1] - 1.6 * b, zz * 1.2 * b), (bas[0] + 4.5 * b, bas[1] - 0.6 * b, zz * 2.6 * b)))
    for k in range(5):
        f = (k - 2) / 2
        a = (b * -12, h + 0.5 * b, f * 2.5 * b)
        uc = (b * -30, h - 1.5 * b + abs(f) * 0.6 * b, f * 7 * b)
        S.append(G.koni(a, uc, 3.2 * b, 2.4 * b, o["tuy_ucu"] if abs(f) > 0.6 else post, yumusak=1.2 * b, parlak=-0.04))
    for zz in (-1, 1):
        S.append(G.koni((b * 2, h - 6 * b, zz * 3 * b), (b * -6, h - 10 * b, zz * 3 * b), 2.6 * b, 1.6 * b, post, yumusak=2 * b, kurk=0.5, etiket="bacak"))
        S.append(G.koni((b * -6, h - 10 * b, zz * 3 * b), (b * -9, h - 11 * b, zz * 3 * b), 1.4 * b, 1.0 * b, o["gaga"], yumusak=0.6 * b, etiket="bacak"))
    span = 52 * b * o["kanat"] * (1 + r.uniform(-0.05, 0.05))
    for zz in (-1, 1):
        _kanat(S, (b * 4, h + 3 * b, zz * 6 * b), zz, aci, kivrim, span, b, o)
    return S


def uret(o: dict, _g=None) -> dict:
    return I.uret8(META, govde, o)


def tek(o: dict, yon="south-east", anim="Fly", t=0.25):
    return I.tek(META, govde, o, yon, anim, t)
