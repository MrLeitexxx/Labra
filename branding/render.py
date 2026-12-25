"""Draws the icon and makes every size of it: python branding/render.py
Needs Pillow (pip install pillow)."""
from math import cos, pi, sin
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).parent
APP = HERE.parent / 'app'
RES = APP / 'android/app/src/main/res'
DENSITIES = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}

INDIGO, THREAD, NEEDLE = '#2F2A63', '#FFB454', '#F3F1FF'
SHARP = 8  # Drawn this much larger, and then reduced for smooth edges.


def round_line(draw, points, width, color):
    draw.line(points, fill=color, width=round(width), joint='curve')
    for x, y in points:
        r = width / 2
        draw.ellipse((x - r, y - r, x + r, y + r), fill=color)


def cross(image, center, size, thread=THREAD, needle=NEEDLE):
    """A cross stitch, [size] wide: one leg is done, and the needle is the other."""
    draw = ImageDraw.Draw(image)
    half = size / 2

    def at(x, y):
        return center + x * half, center + y * half

    round_line(draw, [at(-.8, -.8), at(.8, .8)], size * .17, thread)

    # Along the needle from its point, and across it.
    def on_needle(along, across):
        start, length, side = -1, 2, across / 2 ** .5
        return at(start + along * length + side, -start - along * length + side)

    widths = [(0, 0), (.3, .05), (.6, .085), (.88, .11)]
    widths += [(.9 + .1 * sin(t * pi / 16), .11 * cos(t * pi / 16)) for t in range(9)]
    draw.polygon([on_needle(a, w) for a, w in widths] +
                 [on_needle(a, -w) for a, w in reversed(widths)], fill=needle)

    # The thread runs from the end of the finished leg through the eye.
    (x1, y1), (x2, y2) = on_needle(.89, 0), at(.8, .8)
    steps = [i / 32 for i in range(33)]
    round_line(draw, [(x1 + (x2 - x1) * t + size * .17 * sin(t * pi), y1 + (y2 - y1) * t)
                      for t in steps], size * .055, thread)


def icon(size, share, background=None, **colors):
    """[background] is None, 'square' or 'round'. The cross is [share] wide."""
    big = size * SHARP
    image = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    if background == 'square':
        draw.rectangle((0, 0, big, big), fill=INDIGO)
    elif background == 'round':
        edge = big * .03
        draw.rounded_rectangle((edge, edge, big - edge, big - edge), big * .21, fill=INDIGO)
    cross(image, big / 2, big * share, **colors)
    return image.resize((size, size), Image.LANCZOS)


def save(image, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path)


save(icon(512, .66, 'square').convert('RGB'), HERE / 'store/icon-512.png')
save(icon(256, .66, 'round'), APP / 'assets/icon.png')
for name, scale in DENSITIES.items():
    folder = RES / f'mipmap-{name}'
    save(icon(int(48 * scale), .66, 'round'), folder / 'ic_launcher.png')
    # Android cuts these to any shape, and always shows the middle 61%.
    save(icon(int(108 * scale), .42), folder / 'ic_launcher_foreground.png')
    save(icon(int(108 * scale), .42, thread='white', needle='white'),
         folder / 'ic_launcher_monochrome.png')

sizes = [16, 20, 24, 32, 40, 48, 64, 128, 256]
images = [icon(size, .74 if size < 40 else .66, 'round') for size in sizes]
images[-1].save(APP / 'windows/runner/resources/app_icon.ico', sizes=[(s, s) for s in sizes],
                append_images=images[:-1])
