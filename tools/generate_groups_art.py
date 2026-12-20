#!/usr/bin/env python3
"""Render the original procedural draft of the Titan Gathered Forever: Groups emblem.

Drawn procedurally with Pillow in the family of the other emblems (the background and the gold frame of
tools/generate_discovery_art.py): a dark midnight blue field, the antique gold bevel frame with clipped corners and one
central subject, three companions shoulder to shoulder in front of a warm campfire glow, the middle one a little taller.
The output is deterministic for one Pillow version. Writes master, 1024px logo, 400px avatar, 64px preview and Icon.tga
to artwork/v1/TitanGatheredForever_Groups/procedural/; --install also copies the set to artwork/v1/TitanGatheredForever_Groups/
and Icon.tga to the module's Artwork/AddonIcon.tga. A draft: the owner may replace it with set-style artwork.
"""
import argparse
import random
import shutil
import struct
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import generate_discovery_art as art  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
FOLDER = 'TitanGatheredForever_Groups'
CANVAS, UNIT = art.CANVAS, art.UNIT
masked, polygon_mask, shadow, glow, gradient, p = (
    art.masked, art.polygon_mask, art.shadow, art.glow, art.gradient, art.p)
FIGURES = (  # centre x, head centre y, scale, light and dark cloak colours
    (330, 470, 0.86, (112, 132, 196), (34, 42, 84)),
    (670, 470, 0.86, (112, 132, 196), (34, 42, 84)),
    (500, 430, 1.0, (214, 182, 104), (104, 76, 30)),
)
SKIN_LIGHT, SKIN_DARK = (236, 206, 170), (150, 110, 80)


def figure(cx, cy, scale, light, dark):
    """A head and rounded shoulders: the bust of one companion, lit from the fire below."""
    body = Image.new('L', (CANVAS, CANVAS), 0)
    draw = ImageDraw.Draw(body)
    w, h = 150 * scale, 260 * scale
    draw.rounded_rectangle([p(cx - w, cy + 70 * scale), p(cx + w, cy + 70 * scale + h)], radius=round(110 * scale * UNIT), fill=255)
    cloak = Image.alpha_composite(shadow(body, (10, 12), 14, 190), masked(gradient(light, dark, 80), body))
    head = Image.new('L', (CANVAS, CANVAS), 0)
    ImageDraw.Draw(head).ellipse([p(cx - 72 * scale, cy - 80 * scale), p(cx + 72 * scale, cy + 70 * scale)], fill=255)
    face = Image.alpha_composite(shadow(head, (8, 10), 10, 170), masked(gradient(SKIN_LIGHT, SKIN_DARK, 70), head))
    return Image.alpha_composite(cloak, face)


def render():
    rng = random.Random(2026)
    canvas = art.background(rng)
    canvas = Image.alpha_composite(canvas, glow((500, 860), 420, (255, 150, 60), 120))
    canvas = Image.alpha_composite(canvas, glow((500, 880), 180, (255, 210, 120), 170))
    for cx, cy, scale, light, dark in FIGURES:
        canvas = Image.alpha_composite(canvas, figure(cx, cy, scale, light, dark))
    ground = polygon_mask([(150, 840), (850, 840), (880, 900), (120, 900)])
    canvas = Image.alpha_composite(canvas, masked(gradient((70, 50, 40), (30, 22, 20), 90), ground))
    framed, _ = art.frame()
    return Image.alpha_composite(canvas, framed).convert('RGBA')


def save_tga(image, path):
    """Uncompressed 32-bit TGA, top-left origin, no footer: the format of the other module icons (Pillow adds a footer)."""
    width, height = image.size
    header = struct.pack('<BBBHHBHHHHBB', 0, 0, 2, 0, 0, 0, 0, 0, width, height, 32, 0x28)
    r, g, b, a = image.convert('RGBA').split()
    path.write_bytes(header + Image.merge('RGBA', (b, g, r, a)).tobytes())


def write(output):
    master = render().resize((2048, 2048), Image.LANCZOS)
    output.mkdir(parents=True, exist_ok=True)
    master.save(output / 'master.png', optimize=True)
    master.resize((1024, 1024), Image.LANCZOS).save(output / 'logo-1024.png', optimize=True)
    master.resize((400, 400), Image.LANCZOS).save(output / 'avatar-400.png', optimize=True)
    small = master.resize((64, 64), Image.LANCZOS)
    small.save(output / 'icon-64.png', optimize=True)
    save_tga(small, output / 'Icon.tga')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, default=ROOT / 'artwork/v1' / FOLDER / 'procedural')
    parser.add_argument('--install', action='store_true', help='copy Icon.tga to the module as Artwork/AddonIcon.tga')
    args = parser.parse_args()
    write(args.output)
    if args.install:
        # The approved set sits in artwork/v1/<folder>/; tools/generate_brand_icons.py derives the game icon from it.
        approved = ROOT / 'artwork/v1' / FOLDER
        for name in ('master.png', 'logo-1024.png', 'avatar-400.png', 'icon-64.png', 'Icon.tga'):
            shutil.copyfile(args.output / name, approved / name)
        target = ROOT / FOLDER / 'Artwork' / 'AddonIcon.tga'
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(args.output / 'Icon.tga', target)
        print(f'Installed {approved} and {target}')
    print(f'Wrote the emblem files to {args.output}')
