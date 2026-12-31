"""Kam vuruş sayfalarını karelerine ayırır ve temiz şeritler üretir.

Kaynak: assets/sprites/kam/karakter_{sag,sol}_vurus.png (1344x756, 2 satır × 8 poz;
üst satır Kadın Kam, alt satır Erkek Kam). Pozlar sabit 168 px ızgaraya oturmuyor:
kargılar ve vuruş izleri komşu hücreye taşıyor, bir çift poz birbirine değiyor.
Düz dikdörtgenle kesilince kargı ucu kırpılır, komşunun ucu kareye girer.

Yöntem:
  1. Satır bandında görünen pikselleri bağlı bileşenlere ayır (8 komşuluk).
  2. Ayak bölgesindeki pikselleri 8 kümeye ayır (1B k-ortalama, hücre ortalarından başlar):
     her küme bir pozun tohumu.
  3. Tohumlardan, yalnızca dolu pikseller üzerinden eşzamanlı yayılım (havza): birbirine
     değen iki poz kendi gövdelerinden ayrılır.
  4. Tohumsuz küçük parçalar (vuruş izi, kıvılcım) en yakın etiketli piksele bağlanır.
  5. Her poz, ayak ortası tuvalin ortasında ve ayak çizgisi sabit yükseklikte olacak şekilde
     eşit hücreli yeni bir şeride yazılır.

Çıktı: assets/sprites/kam/kam_vurus_{kadin,erkek}_{sag,sol}.png (8 kare yatay şerit)
Sonra Godot: scripts/araclar/kam_kareleri_uret.gd (.tres üretir).

Kullanım (proje kökünde): python araclar/kam_vurus_ayikla.py
Gerekenler: numpy, scipy, Pillow
"""
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

KOK = Path(__file__).resolve().parent.parent
KAM = KOK / "assets" / "sprites" / "kam"
POZ = 8
AYAK_BOLGESI = 30      # ayak çizgisinin üstünde tohum alınan satır sayısı
GUCLU_ALFA = 40        # iskelet (tohum, havza, ayak çizgisi) yalnız bu pikseller üzerinden


def bantlar(alfa: np.ndarray) -> list[tuple[int, int]]:
    """İki satırın y aralığı: dolu satır şeritleri, aradaki boşluğun ortasından bölünür."""
    dolu = alfa.max(axis=1) > GUCLU_ALFA
    seritler, bas = [], None
    for y, d in enumerate(dolu):
        if d and bas is None:
            bas = y
        elif not d and bas is not None:
            seritler.append((bas, y))
            bas = None
    if bas is not None:
        seritler.append((bas, len(dolu)))
    while len(seritler) > 2:   # en dar boşluktan birleştir
        k = min(range(len(seritler) - 1), key=lambda i: seritler[i + 1][0] - seritler[i][1])
        seritler[k:k + 2] = [(seritler[k][0], seritler[k + 1][1])]
    orta = (seritler[0][1] + seritler[1][0]) // 2
    return [(0, orta), (orta, alfa.shape[0])]


def pozlari_ayir(rgba: np.ndarray) -> list[np.ndarray]:
    """Bir satır bandını 8 poza ayırır; her biri bandla aynı boyutta RGBA dizisi."""
    alfa = rgba[:, :, 3]
    maske = alfa > GUCLU_ALFA     # iskelet: soluk hale/tek tük pikseller ayak çizgisini bozmasın
    tum = alfa > 0
    ys = np.where(maske.any(axis=1))[0]
    ayak_y = ys.max()
    genislik = rgba.shape[1]
    hucre = genislik / POZ

    # 2. Ayak bölgesi pikselleri → 8 küme (1B k-ortalama).
    yy, xx = np.where(maske[ayak_y - AYAK_BOLGESI:ayak_y + 1])
    yy = yy + ayak_y - AYAK_BOLGESI
    merkez = np.array([(i + 0.5) * hucre for i in range(POZ)])
    for _ in range(20):
        atama = np.argmin(np.abs(xx[:, None] - merkez[None, :]), axis=1)
        for i in range(POZ):
            if np.any(atama == i):
                merkez[i] = xx[atama == i].mean()
    atama = np.argmin(np.abs(xx[:, None] - merkez[None, :]), axis=1)

    # 3. Havza yayılımı (çok kaynaklı BFS, yalnız dolu pikseller).
    etiket = np.full(maske.shape, -1, dtype=np.int16)
    kuyruk = deque()
    for y, x, e in zip(yy, xx, atama):
        etiket[y, x] = e
        kuyruk.append((y, x))
    h, w = maske.shape
    komsu = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]
    while kuyruk:
        y, x = kuyruk.popleft()
        e = etiket[y, x]
        for dy, dx in komsu:
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and maske[ny, nx] and etiket[ny, nx] < 0:
                etiket[ny, nx] = e
                kuyruk.append((ny, nx))

    # 4. Tohumsuz parçalar (iz, kıvılcım, soluk hale): her bileşen bütün olarak en yakın
    #    etiketli piksele bağlanır.
    bilesen, sayi = ndimage.label(tum & (etiket < 0), structure=np.ones((3, 3)))
    if sayi:
        _, (iy, ix) = ndimage.distance_transform_edt(etiket < 0, return_indices=True)
        for b in range(1, sayi + 1):
            py, px = np.where(bilesen == b)
            yakin = etiket[iy[py, px], ix[py, px]]
            secilen = np.bincount(yakin[yakin >= 0], minlength=POZ).argmax()
            etiket[py, px] = secilen

    pozlar = []
    for i in range(POZ):
        p = np.zeros_like(rgba)
        p[etiket == i] = rgba[etiket == i]
        pozlar.append(p)
    return pozlar, merkez, ayak_y


def main() -> None:
    sonuclar = {}
    for yon in ("sag", "sol"):
        rgba = np.array(Image.open(KAM / f"karakter_{yon}_vurus.png").convert("RGBA"))
        for satir, (y0, y1) in enumerate(bantlar(rgba[:, :, 3])):
            cins = "kadin" if satir == 0 else "erkek"
            pozlar, merkez, ayak_y = pozlari_ayir(rgba[y0:y1])
            sonuclar[(cins, yon)] = (pozlar, merkez, ayak_y)

    # 5. Tüm şeritler için ortak hücre: ayak ortası hücre ortasında, ayak çizgisi sabit.
    sol_pay = sag_pay = ust_pay = alt_pay = 0
    for pozlar, merkez, ayak_y in sonuclar.values():
        for p, mx in zip(pozlar, merkez):
            ys, xs = np.where(p[:, :, 3] > 0)
            if len(xs) == 0:
                continue
            sol_pay = max(sol_pay, int(np.ceil(mx - xs.min())))
            sag_pay = max(sag_pay, int(np.ceil(xs.max() + 1 - mx)))
            ust_pay = max(ust_pay, int(ayak_y - ys.min()))
            alt_pay = max(alt_pay, int(ys.max() + 1 - ayak_y))
    yari = max(sol_pay, sag_pay) + 2
    hucre_g = 2 * yari
    hucre_y = ust_pay + alt_pay + 2
    for (cins, yon), (pozlar, merkez, ayak_y) in sonuclar.items():
        serit = np.zeros((hucre_y, hucre_g * POZ, 4), dtype=np.uint8)
        for i, (p, mx) in enumerate(zip(pozlar, merkez)):
            ys, xs = np.where(p[:, :, 3] > 0)
            hx = i * hucre_g + yari - int(round(mx))     # kaynak x → şerit x kayması
            hy = ust_pay - int(ayak_y)                   # kaynak y → şerit y kayması
            serit[ys + hy, xs + hx] = p[ys, xs]
        yol = KAM / f"kam_vurus_{cins}_{yon}.png"
        Image.fromarray(serit, "RGBA").save(yol, optimize=True)
        print(f"{yol.name}: {POZ} kare × {hucre_g}x{hucre_y} · ayak ({yari}, {ust_pay}) · "
              f"merkezler {[int(m) for m in merkez]}")


if __name__ == "__main__":
    main()
