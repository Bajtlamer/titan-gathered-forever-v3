#!/usr/bin/env python3
"""Render the emblem of Titan Gathered Forever: Instances and its derived sizes.

Drawn procedurally with Pillow in the family of the other emblems (the background and the gold frame of
tools/generate_discovery_art.py): a dark midnight blue field, the antique gold bevel frame with clipped corners and one
central subject, a stone dungeon gate with a skull keystone, a raised iron portcullis and a violet portal glow inside.
The output is deterministic for one Pillow version. Writes master, 1024px logo, 400px avatar, 64px preview and Icon.tga
to artwork/v1/TitanGatheredForever_Instances/; tools/generate_brand_icons.py then copies Icon.tga into the module.
"""
import argparse
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
import generate_discovery_art as art  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
FOLDER = 'TitanGatheredForever_Instances'
CANVAS, UNIT = art.CANVAS, art.UNIT
blank, masked, polygon_mask, shadow, glow, gradient, radial, p, pts = (
    art.blank, art.masked, art.polygon_mask, art.shadow, art.glow, art.gradient, art.radial, art.p, art.pts)
STONE_LIGHT, STONE_DARK, MORTAR = (184, 176, 160), (78, 72, 66), (40, 36, 34)
IRON_LIGHT, IRON_DARK = (150, 150, 162), (44, 44, 54)
BONE_LIGHT, BONE_DARK = (246, 236, 208), (170, 150, 112)
PORTAL_IN, PORTAL_OUT = (200, 140, 255), (22, 10, 46)


def arch(cx, base, half, spring, steps=64):
    """A round-topped opening: straight sides from base up to spring, a half circle of radius half over them."""
    points = [(cx - half, base), (cx - half, spring)]
    for index in range(steps + 1):
        angle = math.pi + math.pi * index / steps
        points.append((cx + half * math.cos(angle), spring + half * math.sin(angle)))
    points += [(cx + half, spring), (cx + half, base)]
    return points


def stones(outer, inner):
    """The stone ring of the gate with its joints: wedge stones on the arch, courses on the pillars."""
    ring = ImageChops.subtract(polygon_mask(outer), polygon_mask(inner))
    layer = Image.alpha_composite(shadow(ring, (12, 16), 18, 200), masked(gradient(STONE_LIGHT, STONE_DARK, 70), ring))
    joints = Image.new('L', (CANVAS, CANVAS), 0)
    draw = ImageDraw.Draw(joints)
    width = round(5 * UNIT)
    for index in range(1, 9):
        angle = math.pi + math.pi * index / 9
        a = (500 + 165 * math.cos(angle), 540 + 165 * math.sin(angle))
        b = (500 + 290 * math.cos(angle), 540 + 290 * math.sin(angle))
        draw.line([p(*a), p(*b)], fill=255, width=width)
    for y in (610, 690, 770):
        for x0, x1 in ((210, 335), (665, 790)):
            draw.line([p(x0, y), p(x1, y)], fill=255, width=width)
    for x, y0, y1 in ((272, 540, 610), (272, 690, 770), (728, 540, 610), (728, 690, 770),
                      (250, 610, 690), (300, 770, 845), (750, 610, 690), (700, 770, 845)):
        draw.line([p(x, y0), p(x, y1)], fill=255, width=width)
    joints = ImageChops.multiply(joints, ring)
    return Image.alpha_composite(layer, masked(Image.new('RGBA', (CANVAS, CANVAS), MORTAR + (230,)), joints))


def portcullis(inner):
    """Iron bars raised into the top of the opening, the lower part open onto the portal."""
    bars = Image.new('L', (CANVAS, CANVAS), 0)
    draw = ImageDraw.Draw(bars)
    for x in range(365, 650, 45):
        draw.rectangle([p(x - 7, 250), p(x + 7, 560)], fill=255)
        draw.polygon(pts([(x - 12, 560), (x + 12, 560), (x, 600)]), fill=255)
    for y in (430, 510):
        draw.rectangle([p(330, y - 8), p(670, y + 8)], fill=255)
    bars = ImageChops.multiply(bars, polygon_mask(inner))
    return Image.alpha_composite(shadow(bars, (6, 10), 8, 170), masked(gradient(IRON_LIGHT, IRON_DARK, 20), bars))


def skull(cx, cy):
    head = Image.new('L', (CANVAS, CANVAS), 0)
    draw = ImageDraw.Draw(head)
    draw.ellipse([p(cx - 66, cy - 62), p(cx + 66, cy + 52)], fill=255)
    draw.rounded_rectangle([p(cx - 40, cy + 20), p(cx + 40, cy + 78)], radius=round(12 * UNIT), fill=255)
    layer = Image.alpha_composite(shadow(head, (8, 10), 10, 190), masked(gradient(BONE_LIGHT, BONE_DARK, 80), head))
    holes = Image.new('L', (CANVAS, CANVAS), 0)
    hd = ImageDraw.Draw(holes)
    hd.ellipse([p(cx - 44, cy - 16), p(cx - 10, cy + 20)], fill=255)
    hd.ellipse([p(cx + 10, cy - 16), p(cx + 44, cy + 20)], fill=255)
    hd.polygon(pts([(cx, cy + 22), (cx - 10, cy + 42), (cx + 10, cy + 42)]), fill=255)
    for x in (cx - 24, cx - 8, cx + 8, cx + 24):
        hd.line([p(x, cy + 52), p(x, cy + 76)], fill=255, width=round(4 * UNIT))
    layer = Image.alpha_composite(layer, masked(Image.new('RGBA', (CANVAS, CANVAS), (36, 20, 30, 255)), holes))
    eyes = Image.alpha_composite(glow((cx - 27, cy + 2), 16, (190, 110, 255), 200), glow((cx + 27, cy + 2), 16, (190, 110, 255), 200))
    return Image.alpha_composite(layer, eyes)


def render():
    rng = random.Random(2026)
    canvas = art.background(rng)
    canvas = Image.alpha_composite(canvas, glow((500, 560), 360, (140, 80, 255), 90))
    outer = arch(500, 845, 290, 540)
    inner = arch(500, 845, 165, 560)
    portal = masked(radial((500, 640), PORTAL_IN, PORTAL_OUT, 300), polygon_mask(inner))
    canvas = Image.alpha_composite(canvas, portal)
    canvas = Image.alpha_composite(canvas, glow((500, 700), 150, (210, 160, 255), 120))
    canvas = Image.alpha_composite(canvas, portcullis(inner))
    canvas = Image.alpha_composite(canvas, stones(outer, inner))
    step = polygon_mask([(185, 845), (815, 845), (840, 885), (160, 885)])
    canvas = Image.alpha_composite(canvas, Image.alpha_composite(shadow(step, (8, 10), 10, 180),
                                                                 masked(gradient(STONE_LIGHT, STONE_DARK, 90), step)))
    canvas = Image.alpha_composite(canvas, skull(500, 262))
    framed, _ = art.frame()
    return Image.alpha_composite(canvas, framed).convert('RGBA')


def write(output):
    master = render().resize((2048, 2048), Image.LANCZOS)
    output.mkdir(parents=True, exist_ok=True)
    master.save(output / 'master.png', optimize=True)
    master.resize((1024, 1024), Image.LANCZOS).save(output / 'logo-1024.png', optimize=True)
    master.resize((400, 400), Image.LANCZOS).save(output / 'avatar-400.png', optimize=True)
    small = master.resize((64, 64), Image.LANCZOS)
    small.save(output / 'icon-64.png', optimize=True)
    small.save(output / 'Icon.tga')   # uncompressed 32-bit, like the other icons


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, default=ROOT / 'artwork/v1' / FOLDER)
    args = parser.parse_args()
    write(args.output)
    print(f'Wrote the emblem files to {args.output}')
