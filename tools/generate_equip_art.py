#!/usr/bin/env python3
"""Render the emblem of Titan Gathered Forever: Equip Assistant and its derived sizes.

Drawn procedurally with Pillow in the family of the other emblems, like Discovery's (tools/generate_discovery_art.py,
whose background and frame it reuses): a dark midnight blue field, the antique gold bevel frame with clipped corners and
one strong central subject, a steel breastplate with gold trim and a green arrow pointing up for a better piece of gear.
The output is deterministic for one Pillow version. It was the first draft: the published emblem in
artwork/v1/TitanGatheredForever_EquipAssistant/ is the owner's painted version, so this script writes to its procedural/
subfolder (master, 1024px logo, 400px avatar, 64px preview and Icon.tga) and never overwrites the painted files.
"""
import argparse
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
import generate_discovery_art as art  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
FOLDER = 'TitanGatheredForever_EquipAssistant'
blank, masked, polygon_mask, shadow, glow, gradient, frame, background, p, pts = (
    art.blank, art.masked, art.polygon_mask, art.shadow, art.glow, art.gradient, art.frame, art.background, art.p, art.pts)
CANVAS, UNIT = art.CANVAS, art.UNIT
GOLD_LIGHT, GOLD, GOLD_DARK, GOLD_SHADOW = art.GOLD_LIGHT, art.GOLD, art.GOLD_DARK, art.GOLD_SHADOW
STEEL_LIGHT, STEEL, STEEL_DARK = (214, 224, 240), (118, 134, 162), (34, 40, 58)
GREEN_LIGHT, GREEN, GREEN_DARK = (170, 255, 120), (60, 200, 60), (16, 92, 22)


def ellipse_mask(center, rx, ry):
    mask = Image.new('L', (CANVAS, CANVAS), 0)
    cx, cy = p(*center)
    ImageDraw.Draw(mask).ellipse([cx - rx * UNIT, cy - ry * UNIT, cx + rx * UNIT, cy + ry * UNIT], fill=255)
    return mask


def outline(mask, width, color, alpha=255):
    edge = ImageChops.subtract(mask, mask.filter(ImageFilter.MinFilter(2 * round(width * UNIT) + 1)))
    return masked(Image.new('RGBA', (CANVAS, CANVAS), color + (alpha,)), edge)


def scaled(layer, factor, center):
    """The layer enlarged by factor around center (design units), so the subject fills the frame like the others."""
    cx, cy = p(*center)
    half = CANVAS / factor / 2
    box = (round(cx - half), round(cy - half), round(cx + half), round(cy + half))
    return layer.crop(box).resize((CANVAS, CANVAS), Image.LANCZOS)


def dome(center, rx, ry, light, dark):
    """An ellipse shaded as a dome: light at the upper left, dark at the lower right."""
    mask = ellipse_mask(center, rx, ry)
    shade = art.radial((center[0] - rx * 0.35, center[1] - ry * 0.45), light, dark, max(rx, ry) * 1.6)
    return masked(shade, mask), mask


def breastplate():
    """The cuirass: a steel chest with a neck opening, a center ridge, gold trim and two round pauldrons."""
    body = [(285, 300), (395, 250), (450, 262), (500, 345), (550, 262), (605, 250), (715, 300), (700, 440),
            (672, 640), (640, 750), (500, 800), (360, 750), (328, 640), (300, 440)]
    body_mask = polygon_mask(body)
    plate = masked(art.radial((410, 360), STEEL_LIGHT, STEEL_DARK, 440), body_mask)
    # the right half a shade darker: a raised center ridge
    right = polygon_mask([(500, 345), (550, 262), (605, 250), (715, 300), (700, 440), (672, 640), (640, 750), (500, 800)])
    plate = Image.alpha_composite(plate, masked(Image.new('RGBA', (CANVAS, CANVAS), (20, 26, 44, 70)),
                                                ImageChops.multiply(right, body_mask)))
    ridge = Image.new('L', (CANVAS, CANVAS), 0)
    ImageDraw.Draw(ridge).line(pts([(500, 352), (500, 790)]), fill=255, width=round(10 * UNIT))
    plate = Image.alpha_composite(plate, masked(Image.new('RGBA', (CANVAS, CANVAS), STEEL_LIGHT + (230,)),
                                                ridge.filter(ImageFilter.GaussianBlur(2 * UNIT))))
    # gold trim along the neck and the waist, then the steel outline
    trim = Image.new('L', (CANVAS, CANVAS), 0)
    td = ImageDraw.Draw(trim)
    td.line(pts([(395, 250), (450, 262), (500, 345), (550, 262), (605, 250)]), fill=255, width=round(46 * UNIT), joint='curve')
    td.line(pts([(360, 750), (500, 800), (640, 750)]), fill=255, width=round(34 * UNIT), joint='curve')
    td.line(pts([(328, 560), (500, 600), (672, 560)]), fill=255, width=round(16 * UNIT), joint='curve')
    plate = Image.alpha_composite(plate, masked(gradient(GOLD_LIGHT, GOLD_DARK, 60), ImageChops.multiply(trim, body_mask)))
    plate = Image.alpha_composite(plate, outline(body_mask, 7, (14, 16, 26)))
    # a polished glint on the upper left of the chest
    glint = polygon_mask([(360, 330), (430, 300), (455, 470), (390, 540)]).filter(ImageFilter.GaussianBlur(14 * UNIT))
    plate = Image.alpha_composite(plate, masked(Image.new('RGBA', (CANVAS, CANVAS), (255, 255, 255, 120)),
                                                ImageChops.multiply(glint, body_mask)))
    # pauldrons
    parts = blank()
    for center in ((275, 335), (725, 335)):
        pauldron, mask = dome(center, 105, 80, STEEL_LIGHT, STEEL_DARK)
        rim = ImageChops.subtract(mask, ellipse_mask(center, 80, 57))
        pauldron = Image.alpha_composite(pauldron, masked(gradient(GOLD_LIGHT, GOLD_DARK, 50), rim))
        pauldron = Image.alpha_composite(pauldron, outline(mask, 6, (14, 16, 26)))
        shine = ellipse_mask((center[0] - 28, center[1] - 26), 34, 15).filter(ImageFilter.GaussianBlur(5 * UNIT))
        pauldron = Image.alpha_composite(pauldron, masked(Image.new('RGBA', (CANVAS, CANVAS), (255, 255, 255, 210)), shine))
        parts = Image.alpha_composite(parts, pauldron)
    # rivets on the waist band
    rivets = blank()
    rd = ImageDraw.Draw(rivets)
    for x, y in ((395, 770), (450, 787), (550, 787), (605, 770)):
        cx, cy = p(x, y)
        rd.ellipse([cx - 12 * UNIT, cy - 12 * UNIT, cx + 12 * UNIT, cy + 12 * UNIT], fill=GOLD_SHADOW + (255,))
        rd.ellipse([cx - 8 * UNIT, cy - 8 * UNIT, cx + 8 * UNIT, cy + 8 * UNIT], fill=GOLD_LIGHT + (255,))
    whole = ImageChops.lighter(body_mask, ImageChops.lighter(ellipse_mask((275, 335), 105, 78), ellipse_mask((725, 335), 105, 78)))
    layer = Image.alpha_composite(shadow(whole, (14, 20), 20, 180), plate)
    layer = Image.alpha_composite(layer, parts)
    return Image.alpha_composite(layer, rivets)


def arrow():
    """A green arrow pointing up in the lower right: the better piece of gear."""
    shape = [(745, 470), (900, 640), (805, 640), (805, 880), (685, 880), (685, 640), (590, 640)]
    mask = polygon_mask(shape)
    body = masked(gradient(GREEN_LIGHT, GREEN_DARK, 80), mask)
    shine = polygon_mask([(745, 505), (840, 615), (765, 615), (765, 850), (725, 850), (725, 615), (650, 615)])
    body = Image.alpha_composite(body, masked(Image.new('RGBA', (CANVAS, CANVAS), (230, 255, 200, 70)),
                                              shine.filter(ImageFilter.GaussianBlur(5 * UNIT))))
    body = Image.alpha_composite(body, outline(mask, 11, (6, 34, 8)))
    halo = glow((745, 680), 230, (110, 255, 110), 120)
    return Image.alpha_composite(Image.alpha_composite(halo, shadow(mask, (10, 14), 14, 190)), body)


def render():
    rng = random.Random(2026)
    canvas = background(rng)
    canvas = Image.alpha_composite(canvas, glow((500, 520), 360, (80, 140, 255), 80))
    canvas = Image.alpha_composite(canvas, scaled(breastplate(), 1.22, (490, 520)))
    canvas = Image.alpha_composite(canvas, arrow())
    framed, _ = frame()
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
    parser.add_argument('--output', type=Path, default=ROOT / 'artwork/v1' / FOLDER / 'procedural')
    args = parser.parse_args()
    write(args.output)
    print(f'Wrote the emblem files to {args.output}')
