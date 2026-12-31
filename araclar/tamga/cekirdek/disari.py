# Writes generated frames out: the prototype's Animations/<anim>/<dir>/frame_000.png layout, a Godot 4 SpriteFrames, sheets and previews.
from __future__ import annotations

import json
import os

from PIL import Image


def _oyun_bul() -> str:
    """tamga lives in the game repo (araclar/tamga); walk up to the folder that holds project.godot."""
    d = os.path.dirname(os.path.realpath(__file__))
    while d != os.path.dirname(d):
        if os.path.exists(os.path.join(d, "project.godot")):
            return d
        d = os.path.dirname(d)
    return os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "altin-kazik-prototip"))


OYUN = _oyun_bul()
SIRA = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
ARKA = (24, 22, 36, 255)


def tres(anims: list[tuple[str, str, list[str], float, bool]]) -> str:
    ext, body, i = [], [], 0
    for anim, d, paths, fps, loop in anims:
        refs = []
        for p in paths:
            i += 1
            ext.append(f'[ext_resource type="Texture2D" path="res://{p}" id="{i}"]')
            refs.append(f'{{"duration": 1.0, "texture": ExtResource("{i}")}}')
        body.append(f'{{\n"frames": [{", ".join(refs)}],\n"loop": {"true" if loop else "false"},\n'
                    f'"name": &"{anim.lower()}_{d.replace("-", "_")}",\n"speed": {fps}\n}}')
    return f'[gd_resource type="SpriteFrames" load_steps={i + 1} format=3]\n\n' + "\n".join(ext) + "\n\n[resource]\nanimations = [" + ", ".join(body) + "]\n"


def karakter_aktar(ad: str, kareler: dict, meta: dict) -> str:
    """kareler: {anim: {dir: [Image]}}; meta['animasyonlar'][anim] = {'fps', 'dongu'}."""
    spec = []
    for anim, dirs in kareler.items():
        am = meta["animasyonlar"][anim]
        for d in SIRA:
            if d not in dirs:
                continue
            rels = []
            for i, im in enumerate(dirs[d]):
                rel = os.path.join("assets", ad, "Animations", anim, d, f"frame_{i:03d}.png")
                os.makedirs(os.path.dirname(os.path.join(OYUN, rel)), exist_ok=True)
                im.save(os.path.join(OYUN, rel))
                rels.append(rel)
            spec.append((anim, d, rels, float(am["fps"]), bool(am["dongu"])))
    hedef = os.path.join(OYUN, "assets", ad)
    with open(os.path.join(hedef, f"{ad}.tres"), "w", encoding="utf-8") as fh:
        fh.write(tres(spec))
    with open(os.path.join(hedef, "tamga.json"), "w", encoding="utf-8") as fh:
        json.dump({"uretici": meta["id"], "secenekler": meta.get("secenekler", {})}, fh, ensure_ascii=False, indent=1)
    return hedef


def onizleme(kareler: dict, yol: str, kare_sayisi=8, olcek=1) -> str:
    """Contact sheet: one row per (animation, direction), up to kare_sayisi evenly spaced frames."""
    satirlar = [(a, d, fr) for a, dirs in kareler.items() for d in SIRA if d in dirs for fr in [dirs[d]]]
    w, h = satirlar[0][2][0].size
    kol = min(kare_sayisi, max(len(f) for _, _, f in satirlar))
    sheet = Image.new("RGBA", (w * kol, h * len(satirlar)), ARKA)
    for r, (_, _, fr) in enumerate(satirlar):
        step = max(1, len(fr) / kol)
        for c in range(min(kol, len(fr))):
            sheet.alpha_composite(fr[int(c * step)], (c * w, r * h))
    if olcek != 1:
        sheet = sheet.resize((sheet.width * olcek, sheet.height * olcek), Image.NEAREST)
    os.makedirs(os.path.dirname(yol), exist_ok=True)
    sheet.save(yol)
    return yol


def gif(fr: list[Image.Image], yol: str, fps: float, olcek=2) -> str:
    g = [Image.alpha_composite(Image.new("RGBA", f.size, ARKA), f).convert("P", palette=Image.ADAPTIVE).resize((f.width * olcek, f.height * olcek), Image.NEAREST) for f in fr]
    g[0].save(yol, save_all=True, append_images=g[1:], duration=int(1000 / fps), loop=0)
    return yol
