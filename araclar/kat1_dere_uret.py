"""Kat 1 dereleri: scripts/kat1/dere.gd içindeki SEKILLER'den piksel görselleri üretir.

Çıktı: assets/kat1/dere_<ad>.png (591x329'luk 4 kare yan yana, arka planla aynı piksel ölçüsü)
Kullanım (proje kökünde): python araclar/kat1_dere_uret.py
"""
import re
from pathlib import Path

import numpy as np
from PIL import Image

KOK = Path(__file__).resolve().parent.parent
EN, BOY, KARE = 591, 329, 4
GECIT_R = 11
SU = [(22, 46, 56), (30, 62, 72), (40, 80, 88)]
PARLAK, KIYI, KIYI_ACIK = (104, 160, 164), (34, 33, 27), (92, 86, 66)
TAS, TAS_ACIK, TAS_KOYU = (112, 104, 82), (142, 132, 104), (62, 57, 46)


def noktalar(metin: str) -> np.ndarray:
    return np.array([[float(a), float(b)] for a, b in re.findall(r"Vector2\(([\d.]+), ([\d.]+)\)", metin)])


def uret(ad: str, yari: int, yol: np.ndarray, gecit: np.ndarray) -> None:
    rng = np.random.default_rng(sum(map(ord, ad)))
    yy, xx = np.mgrid[0:BOY, 0:EN]
    p = np.stack([xx, yy], -1).astype(float)
    uzak, boyunca, gecen = np.full((BOY, EN), 1e9), np.zeros((BOY, EN)), 0.0
    for a, b in zip(yol, yol[1:]):
        ab = b - a
        t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
        d = np.linalg.norm(p - (a + t[..., None] * ab), axis=-1)
        uzun = np.linalg.norm(ab)
        boyunca = np.where(d < uzak, gecen + t * uzun, boyunca)
        uzak = np.minimum(uzak, d)
        gecen += uzun
    # Kıyı düz çizgi olmasın.
    kenar = yari + 1.2 * np.sin(boyunca * 0.21) + 0.8 * np.sin(boyunca * 0.53 + 1.7)
    sayfa = np.zeros((BOY, EN * KARE, 4), np.uint8)
    benek = rng.random((BOY, EN))
    for k in range(KARE):
        kare = np.zeros((BOY, EN, 4), np.uint8)
        kiyi = (uzak <= kenar + 2) & (uzak > kenar)
        kare[kiyi] = (*KIYI, 235)
        kare[kiyi & (benek > 0.72)] = (*KIYI_ACIK, 235)
        su = uzak <= kenar
        ton = np.clip(((1 - uzak / np.maximum(kenar, 1)) * 3 + benek * 0.7).astype(int), 0, 2)
        for i, r in enumerate(SU):
            kare[su & (ton == i)] = (*r, 225)
        # Akıntı çizgileri: dere boyunca kayar.
        serit = np.floor(uzak / 2.0)
        faz = (boyunca - k * 14 / KARE + serit * 5.3) % 14
        kare[su & (uzak < kenar - 1.5) & (faz < 3.2) & (serit % 2 == 0)] = (*PARLAK, 235)
        # Taş geçit: suyun üstünde yassı basamaklar.
        for g in gecit:
            for i, (dx, dy) in enumerate([(-7, -5), (1, -7), (-3, 0), (6, 0), (-7, 6), (2, 7)]):
                e = ((xx - g[0] - dx) / 4.2) ** 2 + ((yy - g[1] - dy) / 2.6) ** 2
                kare[((xx - g[0] - dx) / 4.2) ** 2 + ((yy - g[1] - dy - 1) / 2.6) ** 2 <= 1] = (*TAS_KOYU, 255)
                kare[e <= 1] = (*TAS, 255)
                kare[(e <= 0.6) & (yy < g[1] + dy)] = (*TAS_ACIK, 255)
        # Uçlar duvarın dibinde kaybolur (dağınık noktalarla, yarı saydam piksel olmadan).
        uc = np.minimum(boyunca, gecen - boyunca)
        kare[(uc < 16) & (benek > (uc - 1) / 15)] = 0
        sayfa[:, k * EN:(k + 1) * EN] = kare
    Image.fromarray(sayfa).save(KOK / "assets" / "kat1" / f"dere_{ad}.png", optimize=True)
    print(ad, "tamam")


def main() -> None:
    metin = (KOK / "scripts" / "kat1" / "dere.gd").read_text(encoding="utf-8")
    for ad, yari, yol, gecit in re.findall(r'"(\w+)": \{"yari": (\d+), "noktalar": \[(.*?)\], "gecit": \[(.*?)\]\}', metin):
        uret(ad, int(yari), noktalar(yol), noktalar(gecit))


if __name__ == "__main__":
    main()
