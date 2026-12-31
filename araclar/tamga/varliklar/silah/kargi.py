# Kargı: a steppe spear icon laid on the diagonal; head shape, length, bindings and horsehair tassel all vary by option and seed.
from __future__ import annotations

from cekirdek.ciz2b import Tuval, rng
from varliklar.silah._ortak import Eksen, bitir

META = {
    "id": "silah/kargi",
    "ad": "Kargı",
    "aciklama": "Kargı ikonu: uç (yaprak, ucgen, catal, kanca), sap ve uç rengi, püskül, bağ sayısı, tohum.",
    "tur": "ikon",
    "secenekler": {"uc": "yaprak", "sap": "agac", "demir": "demir", "puskul": "kan", "bag": "altin", "boyut": 32, "tohum": 1},
}

UCLAR = {
    "yaprak": [(0.0, 0.0), (0.15, 1.0), (0.45, 1.7), (0.75, 1.1), (1.0, 0.0)],
    "ucgen": [(0.0, 0.0), (0.05, 1.9), (0.25, 1.6), (1.0, 0.0)],
    "catal": [(0.0, 0.0), (0.08, 2.6), (0.32, 2.9), (0.3, 1.0), (1.0, 0.0)],
    "kanca": [(0.0, 0.0), (0.2, 1.3), (0.55, 2.4), (0.5, 0.9), (1.0, 0.0)],
}


def uret(o: dict, _govde3b=None):
    S = o["boyut"]
    k = S / 32
    r = rng(o["tohum"], "kargi")
    t = Tuval(S, S)
    e = Eksen((3.5 * k, 28.5 * k), (28.5 * k, 3.5 * k))
    uc_boy = r.uniform(0.22, 0.3)
    sap_son = 1 - uc_boy
    w = 1.05 * k
    t.golgeli(t.maske_poligon(e.seri([(0.0, -w), (sap_son, -w), (sap_son, w), (0.0, w)])), o["sap"], sahip=1)
    uc = UCLAR[o["uc"]] if o["uc"] in UCLAR else UCLAR["yaprak"]
    gen = r.uniform(1.6, 2.1) * k
    sag = [(sap_son + u * uc_boy, v * gen) for u, v in uc]
    sol = [(sap_son + u * uc_boy, -v * gen) for u, v in reversed(uc)]
    t.golgeli(t.maske_poligon(e.seri(sag + sol)), o["demir"], sahip=2)
    # a bright fuller line down the blade, the hottest pixel at the point
    t.cizgi(*e.p(sap_son + 0.02), *e.p(1 - 0.06), (0xFF, 0xF4, 0xDC), sahip=2)
    soket = sap_son - 0.03
    t.golgeli(t.maske_poligon(e.seri([(soket - 0.04, -1.5 * k), (soket + 0.04, -1.5 * k), (soket + 0.04, 1.5 * k), (soket - 0.04, 1.5 * k)])), o["bag"], sahip=3)
    for i in range(r.randint(1, 3)):
        u = 0.18 + i * 0.13 + r.uniform(-0.02, 0.02)
        t.golgeli(t.maske_poligon(e.seri([(u - 0.02, -1.4 * k), (u + 0.02, -1.4 * k), (u + 0.02, 1.4 * k), (u - 0.02, 1.4 * k)])), o["bag"], sahip=4 + i)
    if o["puskul"] != "yok":
        tx, ty = e.p(soket - 0.06)
        poly = [(tx - 1 * k, ty), (tx + 1.5 * k, ty - 0.5 * k), (tx + 2.5 * k, ty + 5.5 * k), (tx + 0.5 * k, ty + 6.5 * k), (tx - 1.5 * k, ty + 4.5 * k)]
        t.golgeli(t.maske_poligon(poly), o["puskul"], sahip=9)
    return bitir(t, S)
