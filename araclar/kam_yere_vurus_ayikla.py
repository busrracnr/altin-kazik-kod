"""Mızrağı yere vurma sayfasını (assets/sprites/kam/kargi_yere_vurus.png) iki şeride ayırır.

Sayfa 1344x756: üst satır Kadın Kam, alt satır Erkek Kam, 8'er poz. Pozlar sabit ızgarada
olmadığından kesim sınırları ve iki ayağın ortası elle ölçüldü. Her poz, ayak ortası hücrenin
ortasında ve ayak çizgisi sabit yükseklikte olacak şekilde yazılır (gövde kaymaz).
Pikseller yeniden örneklenmez.

Çıktı: assets/sprites/kam/kam_yere_vurus_{kadin,erkek}.png (8 kare, 220x344, ayak 110,330)
Kullanım (proje kökünde): python araclar/kam_yere_vurus_ayikla.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

KAM = Path(__file__).resolve().parent.parent / "assets" / "sprites" / "kam"
HUCRE = (220, 344)
AYAK = (110, 330)
SATIRLAR = {
    # ad: (y0, y1, kesim x'leri, ayak ortaları, darbe karelerinin ayak çizgisi)
    "kadin": (0, 386, [0, 164, 335, 506, 672, 845, 1010, 1173, 1344],
              [84, 258, 415, 580, 765, 921, 1095, 1273], 355),
    "erkek": (386, 756, [0, 165, 333, 503, 671, 842, 1011, 1174, 1344],
              [90, 264, 419, 583, 760, 915, 1093, 1272], 733),
}
DARBE = (4, 5)  # zemin efektli kareler: alt sınır ayak değil, toz


def main() -> None:
    sayfa = np.array(Image.open(KAM / "kargi_yere_vurus.png").convert("RGBA"))
    for ad, (y0, y1, kesim, orta, cizgi) in SATIRLAR.items():
        serit = Image.new("RGBA", (HUCRE[0] * 8, HUCRE[1]))
        for i in range(8):
            poz = sayfa[y0:y1, kesim[i]:kesim[i + 1]]
            dolu = np.where((poz[:, :, 3] > 128).sum(axis=1) >= 3)[0]
            ayak = cizgi if i in DARBE else y0 + int(dolu.max())
            hucre = Image.new("RGBA", HUCRE)
            hucre.paste(Image.fromarray(poz), (AYAK[0] - (orta[i] - kesim[i]), AYAK[1] - (ayak - y0)))
            serit.paste(hucre, (i * HUCRE[0], 0))
        serit.save(KAM / f"kam_yere_vurus_{ad}.png", optimize=True)
        print(ad, serit.size)


if __name__ == "__main__":
    main()
