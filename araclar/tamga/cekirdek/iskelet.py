# Shared creature rig pieces: two-bone joints, a foot cycle, dog-style front and hind legs, and an 8-direction frame runner.
from __future__ import annotations

import math

from . import govde_sdf as G
from .govde3b import YONLER


def iki_kemik(a, hedef, l1, l2, geri: int):
    """Joint between a and hedef for bones l1, l2 in the x-y plane; geri=+1 puts the joint behind (towards -x)."""
    dx, dy = hedef[0] - a[0], hedef[1] - a[1]
    L = min(math.hypot(dx, dy), l1 + l2 - 0.3)
    ang = math.atan2(dy, dx)
    k = math.acos(max(-1.0, min(1.0, (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L))))
    j1 = (a[0] + math.cos(ang + k) * l1, a[1] + math.sin(ang + k) * l1)
    j2 = (a[0] + math.cos(ang - k) * l1, a[1] + math.sin(ang - k) * l1)
    j = j1 if (j1[0] - j2[0]) * -geri > 0 else j2
    return (j[0], j[1], a[2])


def ayak(kalca, faz, adim, kaldir):
    """Where a foot is in a walk cycle: sweeping along the ground, lifted while it swings forward."""
    s = math.sin(faz)
    lift = max(0.0, math.cos(faz)) * kaldir if adim else 0.0
    return (kalca[0] + s * adim, lift, kalca[2])


def _uc(S, ust, uc, r, post, ayak_rampa, toynak):
    """Paws carry the foot colour all the way; a hoof is a short dark cap on a pastern in the coat colour."""
    if not toynak:
        S.append(G.koni(ust, uc, r, r * 0.95, ayak_rampa, yumusak=0.8, etiket="bacak"))
        return
    S.append(G.koni(ust, (uc[0], uc[1] + r * 1.6, uc[2]), r, r * 1.05, post, yumusak=0.8, etiket="bacak"))
    S.append(G.elips((uc[0] + 0.3, uc[1] + r * 0.4, uc[2]), (r * 1.25, r * 1.05, r * 1.1), ayak_rampa, yumusak=0.6, etiket="bacak", parilti=0.4))


def on_bacak(S, omuz, faz, adim, kaldir, ust, alt, r_ust, r_alt, r_ayak, post, ayak_rampa, bilek_boy=4.5, toynak=False):
    """Front leg: elbow points back, a short pastern, the foot ahead of the wrist."""
    ay = ayak(omuz, faz, adim, kaldir)
    bilek = (ay[0] - 0.6, ay[1] + bilek_boy, ay[2])
    dirsek = iki_kemik(omuz, bilek, ust, alt, geri=+1)
    S.append(G.koni(omuz, dirsek, r_ust, r_alt * 1.3, post, yumusak=r_ust * 0.75, etiket="bacak"))
    S.append(G.koni(dirsek, bilek, r_alt * 1.25, r_alt, post, yumusak=r_alt * 0.5, etiket="bacak"))
    uc = (ay[0] + (0.6 if toynak else 1.4), ay[1] + (0.9 if toynak else 1.1), ay[2])
    _uc(S, bilek, uc, r_ayak, post, ayak_rampa, toynak)


def arka_bacak(S, kalca, faz, adim, kaldir, ust, alt, r_but, r_alt, r_ayak, post, ayak_rampa, topuk_geri=4.5, topuk_boy=9.0, toynak=False):
    """Hind leg: broad thigh, stifle forward, hock backward, a long metatarsus."""
    ah = ayak(kalca, faz, adim, kaldir)
    topuk = (ah[0] - topuk_geri, ah[1] + topuk_boy, ah[2])
    diz = iki_kemik(kalca, topuk, ust, alt, geri=-1)
    S.append(G.koni(kalca, diz, r_but, r_alt * 1.4, post, yumusak=r_but * 0.65, kurk=0.3, etiket="bacak"))
    S.append(G.koni(diz, topuk, r_alt * 1.3, r_alt, post, yumusak=r_alt * 0.5, etiket="bacak"))
    uc = (ah[0] + (0.6 if toynak else 1.4), ah[1] + (0.9 if toynak else 1.1), ah[2])
    _uc(S, topuk, uc, r_ayak, post, ayak_rampa, toynak)


def uret8(META: dict, govde, o: dict) -> dict:
    """Every animation in META x the 8 directions, each frame from govde(t, anim, o)."""
    W, H = META["boyut"]
    out = {}
    for anim, am in META["animasyonlar"].items():
        out[anim] = {yon: [G.ciz(govde(i / am["kare"], anim, o), yon, W, H, tuple(META["ayak"])) for i in range(am["kare"])]
                     for yon in YONLER}
    return out


def tek(META: dict, govde, o: dict, yon="south-east", anim=None, t=0.25):
    anim = anim or next(iter(META["animasyonlar"]))
    return G.ciz(govde(t, anim, o), yon, META["boyut"][0], META["boyut"][1], tuple(META["ayak"]))
