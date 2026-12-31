"""Kat 1 dereleri (SCRUM-32): dere.gd içindeki SEKILLER'i PixelLab su dokusu ve taşlarıyla çizer.

Çıktı: assets/kat1/yeni/dere_<ad>.png (1182x658'lik 4 kare yan yana, 1:1)
Kullanım (proje kökünde): python araclar/kat1_dere_yeni_uret.py
"""
import re
from pathlib import Path

import numpy as np
from PIL import Image

from kat1_dere_uret import noktalar

KOK = Path(__file__).resolve().parent.parent
PARCA = KOK / "araclar" / "dere_parcalari"
EN, BOY, KARE = 1182, 658, 4


def tas(yol: Path) -> Image.Image:
    im = Image.open(yol).convert("RGBA")
    return im.crop(im.getbbox())


def uret(ad: str, yari: int, yol: np.ndarray, gecit: np.ndarray) -> None:
    rng = np.random.default_rng(sum(map(ord, ad)))
    su = np.array(Image.open(PARCA / "su.png").convert("RGB"))
    kiyi = [tas(p) for p in sorted(PARCA.glob("kiyi_*.png"))]
    basamak = [tas(p) for p in sorted(PARCA.glob("gecit_*.png"))]
    yy, xx = np.mgrid[0:BOY, 0:EN]
    p = np.stack([xx, yy], -1).astype(float)
    uzak = np.full((BOY, EN), 1e9)
    boyunca = np.zeros((BOY, EN))
    gecen = 0.0
    for a, b in zip(yol, yol[1:]):
        ab = b - a
        t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
        d = np.linalg.norm(p - (a + t[..., None] * ab), axis=-1)
        boyunca = np.where(d < uzak, gecen + t * np.linalg.norm(ab), boyunca)
        uzak = np.minimum(uzak, d)
        gecen += np.linalg.norm(ab)
    kenar = yari + 2.0 * np.sin(boyunca * 0.1) + 1.5 * np.sin(boyunca * 0.26 + 1.7)
    # Taşların yeri bütün karelerde aynı: kıyı boyunca iki sıra, geçitlerde basamaklar.
    taslar = []
    for a, b in zip(yol, yol[1:]):
        uzun = np.linalg.norm(b - a)
        dik = np.array([-(b - a)[1], (b - a)[0]]) / uzun
        for s in np.arange(6, uzun, 19):
            for yon in (-1, 1):
                if rng.random() < 0.72:
                    m = a + (b - a) * (s + rng.uniform(-5, 5)) / uzun + dik * yon * (yari + 4 + rng.uniform(-1, 3))
                    if all(np.linalg.norm(m - g) > 26 for g in gecit):
                        taslar.append((m, kiyi[rng.integers(len(kiyi))]))
    for g in gecit:
        for i, (dx, dy) in enumerate([(-15, -10), (13, -8), (-13, 6), (14, 9), (0, -1)]):
            taslar.append((g + (dx, dy), basamak[i % len(basamak)]))
    taslar.sort(key=lambda t: t[0][1])
    sayfa = Image.new("RGBA", (EN * KARE, BOY))
    for k in range(KARE):
        kare = np.zeros((BOY, EN, 4), np.uint8)
        kayma = k * 64 // KARE
        doku = su[(yy - kayma // 2) % 64, (xx + kayma) % 64]
        ic = uzak <= kenar
        kare[ic] = np.dstack([doku, np.full((BOY, EN), 255)])[ic]
        kare[ic & (uzak > kenar - 3), :3] = kare[ic & (uzak > kenar - 3), :3] // 2
        kare[(uzak > kenar) & (uzak <= kenar + 2)] = (30, 29, 24, 255)
        im = Image.fromarray(kare)
        for m, t in taslar:
            im.alpha_composite(t, (int(m[0] - t.width / 2), int(m[1] - t.height / 2)))
        sayfa.paste(im, (k * EN, 0))
    sayfa.save(KOK / "assets" / "kat1" / "yeni" / f"dere_{ad}.png", optimize=True)
    print(ad, "tamam")


if __name__ == "__main__":
    metin = (KOK / "scripts" / "kat1" / "dere.gd").read_text(encoding="utf-8")
    for ad, yari, yol, gecit in re.findall(r'"(\w+)": \{"yari": (\d+), "noktalar": \[(.*?)\], "gecit": \[(.*?)\]\}', metin):
        uret(ad, int(yari) * 2, noktalar(yol) * 2, noktalar(gecit) * 2)
