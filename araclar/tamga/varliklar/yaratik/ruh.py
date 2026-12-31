# Örek: a wailing dead spirit that floats without legs; a hooded head with hollow eyes, drooping arms, a tattered hem that streams behind.
from __future__ import annotations

import math

from cekirdek import govde_sdf as G
from cekirdek import iskelet as I
from cekirdek.ciz2b import rng
from cekirdek.govde3b import rot

META = {
    "id": "yaratik/ruh",
    "ad": "Ruh",
    "aciklama": "Süzülen ruh: Örek (inleyen ölü ruhu), Albastı, Yayuçı ruhu. Renk, etek parçası sayısı, süzülme yüksekliği, tohum.",
    "tur": "karakter",
    "boyut": [256, 256],
    "ayak": [0.5, 0.734],
    "animasyonlar": {"Idle": {"kare": 12, "fps": 10, "dongu": True}, "Walk": {"kare": 12, "fps": 12, "dongu": True}},
    "secenekler": {"post": "ruh", "goz": "ruh", "parca": 6, "boy": 1.55, "yukseklik": 12.0, "tohum": 1},
}


def govde(t: float, anim: str, o: dict) -> list:
    r = rng(o["tohum"], "ruh")
    b = o["boy"]
    post = o["post"]
    faz = t * math.tau
    gez = anim == "Walk"
    h = o["yukseklik"] * b + math.sin(faz) * 2.5 * b
    egim = 12 if gez else 3  # leans into the drift
    akis = 7 * b if gez else 2 * b  # how far the hem streams back
    S = []
    S.append(G.koni((0, h + 18 * b, 0), (-2 * b, h + 44 * b, 0), 9.5 * b, 7.5 * b, post, yumusak=5 * b, kurk=0.2, parlak=-0.05))
    bas = (2 * b + math.sin(faz * 0.5) * 0.6, h + 52 * b, 0)
    S.append(G.elips(bas, (b * 8, b * 9, b * 8.2), post, R=rot("z", -egim), yumusak=4 * b, parlak=0.1))
    S.append(G.elips((bas[0] - 2 * b, bas[1] + 2 * b, 0), (b * 9.2, b * 9.5, b * 9.4), post, R=rot("z", -egim), yumusak=2.5 * b, kurk=0.6, parlak=0.0, desen=1.2))
    S.append(G.elips((bas[0] + 4.5 * b, bas[1] - 1 * b, 0), (b * 4.5, b * 6, b * 5.5), "bos", yumusak=1.6 * b, parlak=-0.3))
    for zz in (-1, 1):
        S.append(G.isaret("goz", (bas[0] + 9.4 * b, bas[1] + 0.6 * b, zz * 2.3 * b), renk=o["goz"]))
    S.append(G.isaret("agiz", (bas[0] + 9.6 * b, bas[1] - 3.0 * b, 0), (bas[0] + 9.2 * b, bas[1] - 5.6 * b, 0)))
    for zz in (-1, 1):
        # arms reach forward and droop at the wrist, the way a wailing spirit begs
        omuz = (0.5 * b, h + 38 * b, zz * 9.5 * b)
        sal = math.sin(faz + zz * 0.7) * 1.8 * b
        dirsek = (3 * b, h + 27 * b + sal, zz * 13.5 * b)
        el = (7 * b - akis * 0.3, h + 18 * b + sal * 1.5, zz * 14 * b)
        uc = (9 * b - akis * 0.4, h + 11 * b + sal * 1.8, zz * 13 * b)
        S.append(G.koni(omuz, dirsek, 3.4 * b, 2.4 * b, post, yumusak=2.5 * b, kurk=0.2, etiket="bacak"))
        S.append(G.koni(dirsek, el, 2.4 * b, 1.6 * b, post, yumusak=1.0 * b, kurk=0.2, etiket="bacak", parlak=0.05))
        S.append(G.koni(el, uc, 1.6 * b, 0.4 * b, post, yumusak=0.8 * b, etiket="bacak", parlak=0.08))
    n = max(3, int(o["parca"]))
    for k in range(n):
        g = (k / n) * math.tau + r.uniform(-0.25, 0.25)
        a = (math.cos(g) * 8 * b, h + 19 * b, math.sin(g) * 8 * b)
        uz = r.uniform(0.75, 1.25)
        ph = faz + k * 1.7
        yay = 1.35  # the hem flares outwards as it falls
        p1 = (a[0] * 1.1 - akis * 0.5 + math.sin(ph) * 1.5 * b, h + 9 * b, a[2] * yay)
        p2 = (a[0] * 1.15 - akis * 1.1 + math.sin(ph + 0.9) * 2.5 * b, h - 1 * b * uz, a[2] * yay * 1.15 + math.cos(ph) * 1.5 * b)
        p3 = (a[0] * 1.2 - akis * 1.9 + math.sin(ph + 1.8) * 3.5 * b, h - 10 * b * uz, a[2] * yay * 1.25 + math.cos(ph + 0.7) * 2 * b)
        S.append(G.koni(a, p1, 4.6 * b, 3.4 * b, post, yumusak=2.2 * b, kurk=0.2))
        S.append(G.koni(p1, p2, 3.4 * b, 2.0 * b, post, yumusak=0.9 * b, kurk=0.3, parlak=-0.06))
        S.append(G.koni(p2, p3, 2.0 * b, 0.35 * b, post, yumusak=0.6 * b, kurk=0.2, parlak=-0.14))
    return S


def uret(o: dict, _g=None) -> dict:
    return I.uret8(META, govde, o)


def tek(o: dict, yon="south-east", anim="Idle", t=0.25):
    return I.tek(META, govde, o, yon, anim, t)
