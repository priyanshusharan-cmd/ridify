#!/usr/bin/env python3
"""Generate light-mode copies (<name>-light.svg) of the README and manual SVGs.

The dark SVGs are the source of truth. This script keeps every shape, animation
and line of text identical and only swaps the palette: neutrals are inverted
onto a light background and the accent colours are deepened so they keep their
contrast on white. Re-run it after editing any dark SVG:

    python3 scripts/make-light-svgs.py
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DIRS = [ROOT / "assets" / "readme", ROOT / "assets" / "manual"]

PALETTE = {
    # backgrounds and surfaces
    "000000": "FFFFFF",
    "050505": "FAFAFA",
    "0A0A0A": "F7F7F7",
    "0E0E0E": "F5F5F5",
    "101010": "F2F2F2",
    "111111": "F2F2F2",
    "121212": "F1F1F1",
    "161616": "ECECEC",
    "1A1A1A": "F4F4F4",
    "1B1B1B": "F4F4F4",
    "1E1E1E": "FFFFFF",
    "232323": "F1F1F1",
    "2A2A2A": "EBEBEB",
    "2C2C2C": "E2E2E2",
    "3A3A3A": "D4D4D4",
    "5A5A5A": "BDBDBD",
    # mid greys and text
    "616161": "9A9A9A",
    "757575": "8C8C8C",
    "8A8A8A": "6E6E6E",
    "9E9E9E": "5F5F5F",
    "E0E0E0": "2B2B2B",
    "EDEDED": "1F1F1F",
    "FFFFFF": "111111",
    # accents, deepened for contrast on white
    "4ADE80": "16A34A",
    "2196F3": "1976D2",
    "F44336": "E53935",
    "FFC107": "D48A00",
    "F5C542": "C08A10",
    "FFF6D6": "F5C542",
}

COLOR = re.compile(r"#([0-9a-fA-F]{6}|[0-9a-fA-F]{3})\b")

# Pieces that must stay as they are in the dark version.
PROTECT = [
    # phone hardware and screens in the showcase: the screenshots are dark
    re.compile(r'<rect[^>]*fill="#2A2A2A"/>.*?fill="#1A1A1A"/>', re.S),
    re.compile(r'<linearGradient id="glare".*?</linearGradient>', re.S),
    # gold trophy body in the award card
    re.compile(r'<linearGradient id="gold" .*?</linearGradient>', re.S),
    # dark shadows (showcase phones, banner car)
    re.compile(r'<radialGradient id="shadow">.*?</radialGradient>', re.S),
    re.compile(r'<ellipse[^>]*fill="#000" opacity="[^"]*"/>'),
    # white dot inside the red map pin in the banner
    re.compile(r'<circle cx="1166" cy="64" r="6" fill="#fff"/>'),
    # car headlight beam (recoloured to warm light below)
    re.compile(r'<linearGradient id="beam" .*?</linearGradient>', re.S),
]

# Shadows stay dark on the light background, just softer.
TWEAKS = [
    ('<stop offset="0" stop-color="#000" stop-opacity=".6"/>',
     '<stop offset="0" stop-color="#000" stop-opacity=".22"/>'),
    ('fill="#000" opacity=".55"', 'fill="#000" opacity=".14"'),
]


def expand(hex_):
    return "".join(c * 2 for c in hex_) if len(hex_) == 3 else hex_


def recolor(match):
    key = expand(match.group(1)).upper()
    return "#" + PALETTE.get(key, key)


def to_light(svg):
    kept = []

    def hold(m):
        kept.append(m.group(0))
        return f"\x00{len(kept) - 1}\x00"

    for pat in PROTECT:
        svg = pat.sub(hold, svg)
    # never touch embedded image data
    svg = re.sub(r'data:image/[^"\')]+', hold, svg)
    svg = COLOR.sub(recolor, svg)
    svg = re.sub(r"\x00(\d+)\x00", lambda m: kept[int(m.group(1))], svg)
    for old, new in TWEAKS:
        svg = svg.replace(old, new)
    # a white headlight beam vanishes on a light road; make it warm amber
    svg = re.sub(
        r'<linearGradient id="beam" .*?</linearGradient>',
        lambda m: m.group(0).replace("#FFFFFF", "#F5A400"),
        svg,
        flags=re.S,
    )
    # the white car pictures become black cars, like the rest of the palette
    svg = re.sub(
        r'(<image href="data:image/[^"]+" x="[^"]+" y="[^"]+" width="[^"]+" height="[^"]+")/>',
        r'\1 style="filter:invert(1)"/>',
        svg,
    )
    return svg


def main():
    for d in DIRS:
        for src in sorted(d.glob("*.svg")):
            if src.stem.endswith("-light"):
                continue
            out = src.with_name(f"{src.stem}-light.svg")
            out.write_text(to_light(src.read_text()))
            print(f"{src.relative_to(ROOT)} -> {out.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
