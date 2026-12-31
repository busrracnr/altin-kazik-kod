# Color ramps (dark to light) built from the colors the prototype's own sprites use, plus the few off-palette tones marked.
from __future__ import annotations

RGB = tuple


def hx(s: str) -> RGB:
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16))


def rampa(*hexes: str) -> list[RGB]:
    return [hx(h) for h in hexes]


CIZGI = hx("#1e1315")
PARLAK = hx("#fff4dc")  # off-palette: highlights must out-shine the hero's lightest tone

RAMPALAR: dict[str, list[RGB]] = {
    "altin": rampa("#543025", "#7a4d2a", "#a67843", "#dab163", "#f3d8ab"),
    "agac": rampa("#2a1f1a", "#3f372f", "#663d28", "#846249", "#b59368"),
    "demir": rampa("#252223", "#3a3536", "#4e4949", "#7d7b7b", "#a4a7a6", "#cac2be"),
    "kan": rampa("#2e1416", "#4c2723", "#6e3c39", "#8c4544", "#c06a5e", "#db8678"),
    "yesil": rampa("#0e1f19", "#213b26", "#2c4a2e", "#4b5f3f", "#5e7354", "#839168"),
    "boz": rampa("#1c1420", "#33262a", "#4f3b33", "#6e5440", "#93704e", "#b59368", "#dcc39a"),
    "kurt": rampa("#151320", "#272433", "#3e3a48", "#5a5560", "#7d776f", "#a49b8b", "#cfc4ad"),
    "ten": rampa("#4c2723", "#92584a", "#c06a5e", "#eda187", "#f3d8ab"),
    "kara": rampa("#08060c", "#140e1c", "#221830", "#33213a", "#452c4a", "#6a4a78", "#9a7aa8"),
    "ak": rampa("#3e3a48", "#6e6876", "#9c97a0", "#c4bcb4", "#e6dccf", "#f3e6c8", "#fff4dc"),
    "kece": rampa("#3a0f0c", "#5c1712", "#8c4544", "#c06a5e"),
    # off-palette: the prototype has no cool tones at all, and frost needs them
    "buz": rampa("#1c2a44", "#3b5a7a", "#6f9cc4", "#b8dcf0", "#eef8ff"),
    "goz": rampa("#3a0a0a", "#a01824", "#ff5a50", "#ffd0a0"),
    "goz_koyu": rampa("#140e1c", "#2a1f1a", "#5a4030", "#7a5a40"),
    "ak_post": rampa("#5e5866", "#878190", "#aea7ae", "#cfc7c0", "#e8dfd2", "#f7efe2", "#fff8ec"),
    "kuzgun": rampa("#0c0a10", "#18141c", "#262028", "#363038", "#4c4450", "#6a5e66", "#8c7c80"),
    "ruh": rampa("#26303c", "#3e4c5a", "#5e707c", "#8a9ea8", "#b4c8cc", "#dceaea", "#f4fcfa"),
    "bos": rampa("#050407", "#0c0a10", "#141018"),
    "boynuz": rampa("#3f372f", "#846249", "#b59368", "#dcc39a", "#f3e6c8", "#fff4dc"),
}


def ton(rampa_adi: str, v: float) -> RGB:
    """Hard ramp step for a 0..1 light value; pixel art wants steps, not gradients."""
    r = RAMPALAR[rampa_adi]
    return r[max(0, min(len(r) - 1, int(v * len(r))))]
