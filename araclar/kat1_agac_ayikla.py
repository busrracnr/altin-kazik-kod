"""Kat 1 engel ağaçları: agaclarson.png'deki sıradan kayın, çam ve söğüdü tek tek keser.

Gövdenin dibinde yalnızca küçük bir yosunlu tümsek bırakılır. Pikseller yeniden örneklenmez;
oyunda 0.5 ölçekle çizilir. Çıktı: assets/kat1/agac_{kayin,cam,sogut}.png (gövde dibi alt-orta)
Kullanım (proje kökünde): python araclar/kat1_agac_ayikla.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

KOK = Path(__file__).resolve().parent.parent
# ad: (x0, x1, y0, gövde x, alt dalların sağ sınırı)
AGACLAR = {"kayin": (18, 168, 145, 112, 150), "cam": (708, 888, 128, 785, 888), "sogut": (302, 446, 188, 370, 446)}
ZEMIN_Y, MERKEZ_Y, RX, RY = 380, 402, 44, 16


def main() -> None:
    sayfa = np.array(Image.open(KOK / "agaclarson.png").convert("RGBA"))
    for ad, (x0, x1, y0, govde, sag) in AGACLAR.items():
        p = sayfa.copy()
        yy, xx = np.mgrid[0:p.shape[0], 0:p.shape[1]]
        elips = ((xx - govde) / RX) ** 2 + ((yy - MERKEZ_Y) / RY) ** 2 <= 1.0
        p[(yy >= ZEMIN_Y) & ~elips] = 0
        p[(yy > 270) & (xx > sag)] = 0
        # Dipteki komşu çalılar: gövdeden uzak alt pikseller.
        p[(yy > 340) & (np.abs(xx - govde) > RX)] = 0
        yari = max(govde - x0, x1 - govde)
        hucre = Image.fromarray(p).crop((govde - yari, y0, govde + yari, MERKEZ_Y + RY))
        hucre.save(KOK / "assets" / "kat1" / f"agac_{ad}.png", optimize=True)
        print(ad, hucre.size)


if __name__ == "__main__":
    main()
