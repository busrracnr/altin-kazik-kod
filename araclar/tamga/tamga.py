# tamga CLI: liste (list generators), ciz (render + contact sheet + GIF), aktar (export to the Godot prototype).
from __future__ import annotations

import argparse
import importlib
import json
import os
import sys
import time

from PIL import Image

KOK = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, KOK)
from cekirdek import disari, govde3b  # noqa: E402

VARLIK = os.path.join(KOK, "varliklar")
KAYIT = os.path.join(KOK, "kayitlar")


def bul() -> dict:
    out = {}
    for kat in sorted(os.listdir(VARLIK)):
        d = os.path.join(VARLIK, kat)
        if not os.path.isdir(d):
            continue
        for f in sorted(os.listdir(d)):
            if f.endswith(".py") and not f.startswith("_"):
                out[f"{kat}/{f[:-3]}"] = f"varliklar.{kat}.{f[:-3]}"
    return out


def yukle(vid: str):
    mods = bul()
    if vid not in mods:
        sys.exit(f"yok: {vid}; olanlar: {', '.join(mods)}")
    return importlib.import_module(mods[vid])


def secenekler(m, ciftler: list[str]) -> dict:
    o = dict(m.META["secenekler"])
    for c in ciftler:
        k, _, v = c.partition("=")
        if k not in o:
            sys.exit(f"bilinmeyen secenek {k}; olanlar: {', '.join(o)}")
        o[k] = type(o[k])(v) if not isinstance(o[k], bool) else v.lower() in ("1", "true", "evet")
    return o


def uret(m, o) -> dict | Image.Image:
    sonuc = m.uret(o, govde3b)
    if m.META["tur"] == "karakter":
        return {a: {d: [Image.fromarray(x) if not isinstance(x, Image.Image) else x for x in fr] for d, fr in dirs.items()} for a, dirs in sonuc.items()}
    return sonuc


def cmd_liste(a):
    for vid, mod in bul().items():
        m = importlib.import_module(mod)
        print(f"{vid:24} {m.META['tur']:9} {m.META['aciklama']}")
        print(f"{'':24} secenekler: {json.dumps(m.META['secenekler'], ensure_ascii=False)}")


def cmd_ciz(a):
    m = yukle(a.id)
    o = secenekler(m, a.s)
    t0 = time.time()
    r = uret(m, o)
    tag = "_".join([a.id.replace("/", "_")] + [c.replace("=", "-") for c in a.s])
    os.makedirs(KAYIT, exist_ok=True)
    if isinstance(r, dict):
        yol = disari.onizleme(r, os.path.join(KAYIT, tag + ".png"), a.kare, a.zoom)
        anim = next(iter(r))
        g = disari.gif(r[anim]["south-east"], os.path.join(KAYIT, tag + ".gif"), m.META["animasyonlar"][anim]["fps"], 2)
        print(f"{yol}\n{g}  ({time.time() - t0:.1f} sn)")
    else:
        big = r.resize((r.width * a.zoom, r.height * a.zoom), Image.NEAREST)
        bg = Image.new("RGBA", big.size, disari.ARKA)
        bg.alpha_composite(big)
        yol = os.path.join(KAYIT, tag + ".png")
        bg.save(yol)
        print(yol)


def cmd_aktar(a):
    m = yukle(a.id)
    if not a.ad.replace("_", "").isalnum():
        sys.exit("--ad yalnizca harf, rakam ve _ icerebilir")
    o = secenekler(m, a.s)
    r = uret(m, o)
    meta = dict(m.META, secenekler=o)
    if isinstance(r, dict):
        print(disari.karakter_aktar(a.ad, r, meta))
    else:
        d = os.path.join(disari.OYUN, "assets", a.ad)
        os.makedirs(d, exist_ok=True)
        r.save(os.path.join(d, f"{a.ad}.png"))
        print(os.path.join(d, f"{a.ad}.png"))


def main():
    p = argparse.ArgumentParser(prog="tamga")
    sp = p.add_subparsers(dest="k", required=True)
    sp.add_parser("liste").set_defaults(f=cmd_liste)
    for ad, f in (("ciz", cmd_ciz), ("aktar", cmd_aktar)):
        s = sp.add_parser(ad)
        s.add_argument("id")
        s.add_argument("s", nargs="*", help="secenek=deger")
        s.set_defaults(f=f)
    sp.choices["ciz"].add_argument("--kare", type=int, default=8)
    sp.choices["ciz"].add_argument("--zoom", type=int, default=1)
    sp.choices["aktar"].add_argument("--ad", required=True)
    a = p.parse_args()
    a.f(a)


if __name__ == "__main__":
    main()
