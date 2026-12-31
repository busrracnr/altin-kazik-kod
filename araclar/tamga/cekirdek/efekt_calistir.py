# Runs an effect module to frames, makes contact sheets and GIFs, checks it, and exports sheet + Aseprite JSON + Godot SpriteFrames.
from __future__ import annotations

import json
import os
import time

import numpy as np
from PIL import Image

from .disari import ARKA, OYUN
from .efekt import Firca, Kare

ADIM = 1 / 120


def secenek(m, o: dict) -> dict:
    return {**m.META["secenekler"], **o}


def calistir(m, o: dict, t_ekle=0.0) -> tuple[list[np.ndarray], int]:
    M = m.META
    W, H = M["boyut"]
    ox, oy = M["koken"]
    fps = M.get("fps", 30)
    n = max(1, round(M["sure"] * fps) + (0 if M.get("dongu") else 1))
    o = secenek(m, o)
    sim = m.olustur(o) if hasattr(m, "olustur") else None
    t = 0.0
    kareler, disari = [], 0
    for i in range(n):
        hedef = i / fps + t_ekle
        if sim:
            while t < hedef - 1e-9:
                sim.guncelle(ADIM)
                t += ADIM
        k = Kare(W, H)
        f = Firca(k, ox, oy, bool(o.get("ayna", False)))
        if sim:
            sim.ciz(f)
        else:
            m.ciz(f, hedef % M["sure"] if M.get("dongu") else hedef, o)
        kareler.append(k.bitir())
        disari += k.disari
    return kareler, disari


def temas(kareler: list[np.ndarray], yol: str, sutun=8, zoom=3, adet=16) -> str:
    """Contact sheet of evenly spaced frames on a dark background."""
    sec = [kareler[round(i * (len(kareler) - 1) / max(1, min(adet, len(kareler)) - 1))] for i in range(min(adet, len(kareler)))]
    h, w = sec[0].shape[:2]
    sut = min(sutun, len(sec))
    sat = (len(sec) + sut - 1) // sut
    out = Image.new("RGBA", (w * sut + sut - 1, h * sat + sat - 1), (10, 10, 14, 255))
    for i, a in enumerate(sec):
        bg = Image.new("RGBA", (w, h), ARKA)
        bg.alpha_composite(Image.fromarray(a))
        out.paste(bg, ((i % sut) * (w + 1), (i // sut) * (h + 1)))
    out = out.resize((out.width * zoom, out.height * zoom), Image.NEAREST)
    os.makedirs(os.path.dirname(yol), exist_ok=True)
    out.save(yol)
    return yol


def gif(kareler, yol, fps, zoom=3) -> str:
    g = []
    for a in kareler:
        bg = Image.new("RGBA", (a.shape[1], a.shape[0]), ARKA)
        bg.alpha_composite(Image.fromarray(a))
        g.append(bg.convert("P", palette=Image.ADAPTIVE).resize((a.shape[1] * zoom, a.shape[0] * zoom), Image.NEAREST))
    g[0].save(yol, save_all=True, append_images=g[1:], duration=round(1000 / fps), loop=0)
    return yol


def kontrol(m, o: dict) -> list[str]:
    """Deterministic, stays on its canvas, one-shots end empty, loops wrap without a seam, and frames render fast."""
    M = m.META
    sorun = []
    t0 = time.time()
    a, disari = calistir(m, o)
    sure = (time.time() - t0) / len(a)
    b, _ = calistir(m, o)
    if any(not np.array_equal(x, y) for x, y in zip(a, b)):
        sorun.append("belirlenimci degil: iki calistirma farkli kare verdi (Math.random benzeri bir sey var)")
    if disari:
        sorun.append(f"tuval disina {disari} cizim tasti: boyut ya da koken buyutulmeli")
    if not M.get("dongu") and a[-1][..., 3].sum() > 0:
        sorun.append(f"tek seferlik efekt son karede bos degil ({int((a[-1][..., 3] > 0).sum())} piksel): sure uzatilmali ya da sonu solmali")
    if M.get("dongu") and not hasattr(m, "olustur"):
        son, _ = calistir(type("T", (), {"META": {**M, "sure": M["sure"], "dongu": True}, "ciz": m.ciz})(), o, t_ekle=M["sure"])
        if not np.array_equal(son[0], a[0]):
            fark = int((np.abs(son[0].astype(int) - a[0].astype(int)).sum(-1) > 24).sum())
            if fark:
                sorun.append(f"dongu dikisi: t=0 ile t=sure arasinda {fark} piksel farkli")
    if sure > 0.25:
        sorun.append(f"yavas: kare basi {sure:.2f} sn")
    return sorun


def aktar(m, o: dict, ad: str) -> str:
    M = m.META
    kareler, _ = calistir(m, o)
    d = os.path.join(OYUN, "assets", ad)
    os.makedirs(d, exist_ok=True)
    h, w = kareler[0].shape[:2]
    sut = min(8, len(kareler))
    sat = (len(kareler) + sut - 1) // sut
    sheet = Image.new("RGBA", (w * sut, h * sat), (0, 0, 0, 0))
    frames, rels = [], []
    for i, a in enumerate(kareler):
        im = Image.fromarray(a)
        rel = os.path.join("assets", ad, f"frame_{i:03d}.png")
        im.save(os.path.join(OYUN, rel))
        rels.append(rel)
        x, y = (i % sut) * w, (i // sut) * h
        sheet.paste(im, (x, y))
        frames.append({"filename": f"{ad} {i}", "frame": {"x": x, "y": y, "w": w, "h": h}, "duration": round(1000 / M.get("fps", 30))})
    sheet.save(os.path.join(d, f"{ad}.png"))
    meta = {"app": "tamga", "image": f"{ad}.png", "size": {"w": sheet.width, "h": sheet.height},
            "tamga": {"id": M["id"], "fps": M.get("fps", 30), "loop": bool(M.get("dongu")), "frameSize": [w, h],
                      "pivot": M["koken"], "columns": sut, "secenekler": secenek(m, o)}}
    with open(os.path.join(d, f"{ad}.json"), "w", encoding="utf-8") as fh:
        json.dump({"frames": frames, "meta": meta}, fh, ensure_ascii=False, indent=1)
    from .disari import tres
    with open(os.path.join(d, f"{ad}.tres"), "w", encoding="utf-8") as fh:
        fh.write(tres([(ad, "", rels, float(M.get("fps", 30)), bool(M.get("dongu")))]).replace(f'&"{ad.lower()}_"', f'&"{ad.lower()}"'))
    return d
