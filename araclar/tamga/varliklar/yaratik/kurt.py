# A wolf as one smooth signed-distance body: deep chest, tucked waist, tapered snout and ears, fur ruff and tail, dog-jointed legs.
from __future__ import annotations

import math

from cekirdek import govde_sdf as G
from cekirdek.govde3b import YONLER, rot
from cekirdek.ciz2b import rng

META = {
    "id": "yaratik/kurt",
    "ad": "Kurt",
    "aciklama": "Dört ayaklı kurt: Ay Yiyen Kurt, Kara Tilki, Yedi Kurt. Boy, renk, göz, kuyruk ve tohumla değişir.",
    "tur": "karakter",
    "boyut": [256, 256],
    "ayak": [0.5, 0.734],  # the hero's feet sit at y=188 of its 256 frame
    "animasyonlar": {"Idle": {"kare": 8, "fps": 8, "dongu": True}, "Walk": {"kare": 8, "fps": 12, "dongu": True}},
    "secenekler": {"post": "kurt", "karin": "ak", "goz": "goz", "boy": 1.25, "kuyruk": 1.0, "yele": 1.0, "tohum": 1},
}


def _iki_kemik(a, hedef, l1, l2, geri: int):
    """Joint between a and hedef for bones l1, l2 in the x-y plane; geri=+1 puts the joint behind (towards -x)."""
    dx, dy = hedef[0] - a[0], hedef[1] - a[1]
    L = min(math.hypot(dx, dy), l1 + l2 - 0.3)
    ang = math.atan2(dy, dx)
    k = math.acos(max(-1.0, min(1.0, (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L))))
    j1 = (a[0] + math.cos(ang + k) * l1, a[1] + math.sin(ang + k) * l1)
    j2 = (a[0] + math.cos(ang - k) * l1, a[1] + math.sin(ang - k) * l1)
    j = j1 if (j1[0] - j2[0]) * -geri > 0 else j2
    return (j[0], j[1], a[2])


def _ayak(kalca, faz, adim, kaldir):
    s = math.sin(faz)
    lift = max(0.0, math.cos(faz)) * kaldir if adim else 0.0
    return (kalca[0] + s * adim, lift, kalca[2])


def govde(t: float, anim: str, o: dict) -> list:
    r = rng(o["tohum"], "kurt")
    b = o["boy"]
    uz = 1 + r.uniform(-0.07, 0.07)
    post, karin = o["post"], o["karin"]
    yuru = anim == "Walk"
    faz = t * math.tau
    nefes = math.sin(faz) * (0.5 if not yuru else 0.2)
    zip_ = (abs(math.sin(faz * 2)) - 0.5) * 1.2 if yuru else 0.0
    S = []
    y = lambda v: v * b + zip_
    X = lambda v: v * b * uz
    S.append(G.elips((X(-1), y(32), 0), (X(21), b * (8.5 + nefes * 0.3), b * 8), post, R=rot("z", 3), kurk=0.4))
    S.append(G.elips((X(14), y(30), 0), (b * 11.5, b * 11.5, b * 8.8), post, yumusak=6 * b, kurk=0.5))
    S.append(G.elips((X(3), y(26.5), 0), (X(13), b * 5.5, b * 7), karin, yumusak=5 * b, parlak=-0.05, desen=2.0))
    S.append(G.elips((X(-16), y(31.5), 0), (b * 10, b * 9, b * 8.2), post, yumusak=5 * b, kurk=0.4))
    S.append(G.elips((X(17), y(38.5), 0), (b * 9 * o["yele"], b * 6, b * 8.5), post, yumusak=5 * b, kurk=1.3 * o["yele"], parlak=0.04))
    S.append(G.elips((X(0), y(37.5), 0), (X(17), b * 4.5, b * 7.2), post, R=rot("z", 3), yumusak=3 * b, kurk=0.6, parlak=-0.3, desen=2.4))
    bas = (X(33), y(49) + (math.sin(faz * 2) * 0.8 if yuru else nefes), 0)
    S.append(G.koni((X(20), y(37), 0), (bas[0] - 3 * b, bas[1] - 2 * b, 0), 8 * b, 6 * b, post, yumusak=5 * b, kurk=1.0))
    S.append(G.elips((bas[0] - 3 * b, bas[1] - 4 * b, 0), (b * 6, b * 6.5, b * 7.2), karin, yumusak=3 * b, kurk=1.1 * o["yele"], parlak=-0.1, desen=1.8))
    S.append(G.elips(bas, (b * 7.5, b * 6.3, b * 6), post, yumusak=3 * b, parlak=0.0))
    S.append(G.elips((bas[0] - 1 * b, bas[1] + 3.5 * b, 0), (b * 5.5, b * 2.5, b * 4.5), post, yumusak=2 * b, parlak=-0.25, desen=1.4))
    S.append(G.koni((bas[0] + 4 * b, bas[1] - 1.5 * b, 0), (bas[0] + 14 * b, bas[1] - 4.5 * b, 0), 3.8 * b, 1.9 * b, karin, yumusak=2.5 * b, parlak=-0.05))
    S.append(G.koni((bas[0] + 3 * b, bas[1] - 4 * b, 0), (bas[0] + 11 * b, bas[1] - 6 * b, 0), 2.6 * b, 1.3 * b, karin, yumusak=1.5 * b))
    S.append(G.elips((bas[0] + 14.4 * b, bas[1] - 4.3 * b, 0), (b * 1.6, b * 1.4, b * 1.5), "kara", yumusak=0.4, parlak=-0.2, parilti=1.0))
    S.append(G.isaret("burun", (bas[0] + 14.8 * b, bas[1] - 2.7 * b, 0)))
    for zz in (-1, 1):
        S.append(G.koni((bas[0] - 2 * b, bas[1] + 4.5 * b, zz * 3.2 * b), (bas[0] - 3 * b, bas[1] + 12 * b, zz * 3.9 * b), 2.7 * b, 0.35, post, yumusak=1.5 * b))
        S.append(G.isaret("goz", (bas[0] + 5.6 * b, bas[1] + 1.3 * b, zz * 4.0 * b), renk=o["goz"]))
        S.append(G.isaret("kulak", (bas[0] - 0.6 * b, bas[1] + 6 * b, zz * 3.6 * b), (bas[0] - 2.0 * b, bas[1] + 10.5 * b, zz * 4.0 * b)))
        S.append(G.isaret("agiz", (bas[0] + 12.5 * b, bas[1] - 6.2 * b, zz * 1.9 * b), (bas[0] + 6 * b, bas[1] - 5.6 * b, zz * 3.4 * b)))
    sw = math.sin(faz + 1.1) * (4 if not yuru else 6) * o["kuyruk"]
    kq = o["kuyruk"]
    k0, k1 = (X(-22), y(34), 0), (X(-31), y(28), sw * 0.4)
    k2, k3 = (X(-38), y(20), sw), (X(-42), y(12), sw * 1.25)
    S.append(G.koni(k0, k1, 4.2 * b * kq, 4.4 * b * kq, post, yumusak=3 * b, kurk=1.4))
    S.append(G.koni(k1, k2, 4.4 * b * kq, 3.4 * b * kq, post, yumusak=2 * b, kurk=1.6, parlak=-0.22))
    S.append(G.koni(k2, k3, 3.4 * b * kq, 1.0, karin, yumusak=2 * b, kurk=1.2))
    adim = 7.5 * b if yuru else 0.0
    for zz, f in ((-1, 0.0), (1, math.pi)):
        # front leg: elbow points back, a short pastern, the paw ahead of the wrist
        omuz = (X(15), y(27), zz * 4.8 * b)
        ay = _ayak(omuz, faz + f, adim, 4.5 * b)
        bilek = (ay[0] - 0.8 * b, ay[1] + 4.5 * b, ay[2])
        dirsek = _iki_kemik(omuz, bilek, 11 * b, 12 * b, geri=+1)
        S.append(G.koni(omuz, dirsek, 4.6 * b, 3.1 * b, post, yumusak=3.5 * b, etiket="bacak"))
        S.append(G.koni(dirsek, bilek, 2.9 * b, 2.0 * b, post, yumusak=1.2 * b, etiket="bacak"))
        S.append(G.koni(bilek, (ay[0] + 1.5 * b, ay[1] + 1.2 * b, ay[2]), 2.0 * b, 1.9 * b, karin, yumusak=1 * b, etiket="bacak"))
        # hind leg: broad thigh, stifle forward, hock backward, a long metatarsus
        kalca = (X(-16), y(30), zz * 4.8 * b)
        ah = _ayak(kalca, faz + f + math.pi, adim, 4.5 * b)
        topuk = (ah[0] - 4.5 * b, ah[1] + 9 * b, ah[2])
        diz = _iki_kemik(kalca, topuk, 12 * b, 11 * b, geri=-1)
        S.append(G.koni(kalca, diz, 6.2 * b, 3.4 * b, post, yumusak=4 * b, kurk=0.3, etiket="bacak"))
        S.append(G.koni(diz, topuk, 3.0 * b, 1.9 * b, post, yumusak=1.2 * b, etiket="bacak"))
        S.append(G.koni(topuk, (ah[0] + 1.5 * b, ah[1] + 1.2 * b, ah[2]), 1.9 * b, 1.9 * b, karin, yumusak=1 * b, etiket="bacak"))
    return S


def uret(o: dict, _govde3b=None) -> dict:
    W, H = META["boyut"]
    out = {}
    for anim, am in META["animasyonlar"].items():
        out[anim] = {}
        for yon in YONLER:
            out[anim][yon] = [G.ciz(govde(i / am["kare"], anim, o), yon, W, H, tuple(META["ayak"])) for i in range(am["kare"])]
    return out


def tek(o: dict, yon="south-east", anim="Walk", t=0.25):
    return G.ciz(govde(t, anim, o), yon, META["boyut"][0], META["boyut"][1], tuple(META["ayak"]))
