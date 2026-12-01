"""Regenerates every GemWorld logo asset from one geometry.

The mark (eight faceted petals around a cut core) was traced from the
512 px master logo (docs/brand/gemworld-logo-master.png) and snapped to its
eightfold (D4) symmetry. Coordinates are in that master's pixel grid,
relative to its centre (256, 256); the mark spans +-184.35 on both axes.

Outputs: Android launcher / splash / notification icons, iOS app icon and
launch image, web icons, Play Store listing art, SVG masters and the Dart
path data used by GemWorldMark.

Run from the gemworld/ folder:  python tool/brand/generate_brand_assets.py
Needs: pillow, numpy, opencv-python.
"""

from __future__ import annotations

import json
import math
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]

INK = (17, 17, 17)  # #111111
PAPER = (247, 245, 240)  # #F7F5F0
INK_HEX = '#111111'
PAPER_HEX = '#F7F5F0'

# --- Geometry -------------------------------------------------------------
# One representative of each symmetry orbit; the rest come from D4.
EXTENT = 184.35  # axis tip distance from centre
BOUND = 145.66 * math.sqrt(2)  # diagonal tip distance (bounding circle)

_OUTER_OCTANT = [  # top tip -> diagonal tip, top-left octant
    (0.0, -184.35),
    (-55.44, -92.19),
    (-60.25, -96.09),
    (-145.66, -145.66),
]
_PETAL = [  # top petal window
    (0.0, -163.8),
    (-43.06, -92.36),
    (-13.65, -40.93),
    (13.65, -40.93),
    (43.06, -92.36),
]
_KITE = [  # top-left diagonal window
    (-116.75, -116.75),
    (-86.31, -64.31),
    (-30.37, -30.37),
    (-64.31, -86.31),
]
_RING = [(-16.55, -31.31), (16.55, -31.31)]  # octagonal window, one side
_CORE = [(-19.78, -25.12), (19.78, -25.12)]  # solid core, one side


def _d4():
    out = []
    for c, s in ((1, 0), (0, 1), (-1, 0), (0, -1)):
        r = np.array([[c, -s], [s, c]], float)
        out += [r, r @ np.array([[-1, 0], [0, 1]], float)]
    return out


def _angle_sorted(pts):
    c = np.mean(pts, 0)
    return sorted(pts, key=lambda p: math.atan2(p[1] - c[1], p[0] - c[0]))


def _unique(pts, tol=0.01):
    out = []
    for p in pts:
        if all(np.hypot(*(p - q)) > tol for q in out):
            out.append(p)
    return out


def _symmetric(seed):
    pts = _unique([g @ np.array(p) for g in _d4() for p in seed])
    return [_angle_sorted(pts)]


def _orbit(window):
    w = np.array(window, float)
    polys, centres = [], []
    for g in _d4():
        q = [g @ p for p in w]
        c = np.mean(q, 0)
        if any(np.hypot(*(c - k)) < 1 for k in centres):
            continue
        centres.append(c)
        polys.append(_angle_sorted(q))
    return polys


# Even-odd: outer (filled), windows (cut), core (filled again).
OUTER = _symmetric(_OUTER_OCTANT)
WINDOWS = _orbit(_PETAL) + _orbit(_KITE) + _symmetric(_RING)
CORE = _symmetric(_CORE)
ALL_POLYS = OUTER + WINDOWS + CORE


# --- Rendering ------------------------------------------------------------
def mark_mask(size: int, scale: float, centre=None, ss: int = 8) -> np.ndarray:
    """Coverage 0..1 of the mark; [scale] = px per master unit."""
    cx, cy = centre if centre else (size / 2, size / 2)
    big = np.zeros((size * ss, size * ss), np.uint8)

    def fill(polys, v):
        for poly in polys:
            q = np.array([((x * scale + cx) * ss, (y * scale + cy) * ss)
                          for x, y in poly])
            cv2.fillPoly(big, [np.round(q).astype(np.int32)], v)

    fill(OUTER, 255)
    fill(WINDOWS, 0)
    fill(CORE, 255)
    small = cv2.resize(big.astype(np.float32), (size, size),
                       interpolation=cv2.INTER_AREA)
    return small / 255.0


def compose(size, bg, fg, scale, alpha_bg=True, centre=None):
    cov = mark_mask(size, scale, centre)[..., None]
    if bg is None:
        rgba = np.zeros((size, size, 4), np.float32)
        rgba[..., :3] = fg
        rgba[..., 3] = cov[..., 0] * 255
        return Image.fromarray(rgba.round().astype(np.uint8), 'RGBA')
    rgb = np.array(bg, np.float32) * (1 - cov) + np.array(fg, np.float32) * cov
    img = Image.fromarray(rgb.round().astype(np.uint8), 'RGB')
    return img.convert('RGBA') if alpha_bg else img


def rounded_square(size, radius_frac, fill):
    s = 8
    img = Image.new('L', (size * s, size * s), 0)
    ImageDraw.Draw(img).rounded_rectangle(
        (0, 0, size * s - 1, size * s - 1), radius=int(size * s * radius_frac),
        fill=255)
    a = np.asarray(img.resize((size, size), Image.LANCZOS)).astype(np.float32)
    out = np.zeros((size, size, 4), np.float32)
    out[..., :3] = fill
    out[..., 3] = a
    return out


def save(img: Image.Image, rel: str):
    p = ROOT / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    img.save(p, optimize=True)
    print('wrote', rel)


def write(rel: str, text: str):
    p = ROOT / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text, encoding='utf-8', newline='\n')
    print('wrote', rel)


# --- Path strings ---------------------------------------------------------
def path_data(scale: float, ox: float, oy: float, prec=3) -> str:
    def f(v):
        return f'{v:.{prec}f}'.rstrip('0').rstrip('.')

    parts = []
    for poly in ALL_POLYS:
        pts = [(x * scale + ox, y * scale + oy) for x, y in poly]
        parts.append('M' + 'L'.join(f'{f(x)},{f(y)}' for x, y in pts) + 'Z')
    return ''.join(parts)


def vector_drawable(dp: float, mark_radius_dp: float, color: str,
                    comment: str) -> str:
    """Android VectorDrawable, mark centred, bounding circle = radius."""
    s = mark_radius_dp / BOUND
    d = path_data(s, dp / 2, dp / 2)
    return f'''<?xml version="1.0" encoding="utf-8"?>
<!-- {comment}
     Generated by tool/brand/generate_brand_assets.py - do not edit. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="{dp:g}dp"
    android:height="{dp:g}dp"
    android:viewportWidth="{dp:g}"
    android:viewportHeight="{dp:g}">
    <path
        android:fillColor="{color}"
        android:fillType="evenOdd"
        android:pathData="{d}" />
</vector>
'''


def svg(size, bg, fg, scale):
    d = path_data(scale, size / 2, size / 2)
    rect = f'<rect width="{size}" height="{size}" fill="{bg}"/>' if bg else ''
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {size} '
            f'{size}" width="{size}" height="{size}">{rect}<path fill="{fg}" '
            f'fill-rule="evenodd" d="{d}"/></svg>\n')


def dart_data() -> str:
    """Polygons normalised so the mark spans -1..1 on both axes."""
    def poly(p):
        pts = ', '.join(f'{x / EXTENT:.5f}, {y / EXTENT:.5f}' for x, y in p)
        return f'    [{pts}],'

    body = '\n'.join(poly(p) for p in ALL_POLYS)
    return f'''// Generated by tool/brand/generate_brand_assets.py - do not edit.

/// GemWorld mark as flat (x, y) polygons, centred on the origin with the
/// petal tips at +-1. Fill with [PathFillType.evenOdd]: outline, windows
/// (cut out) and the core (filled again).
const List<List<double>> gemWorldMarkPolygons = [
{body}
];

/// Distance of the diagonal petal tips from the centre (axis tips are 1).
const double gemWorldMarkBoundRadius = {BOUND / EXTENT:.5f};
'''


# --- Targets --------------------------------------------------------------
def android():
    res = 'android/app/src/main/res'
    # Adaptive foreground: 108dp canvas, launcher masks see the inner 72dp,
    # safe zone is a 66dp circle. Keep the petal tips inside 31dp.
    write(f'{res}/drawable/ic_launcher_foreground.xml', vector_drawable(
        108, 31, INK_HEX, 'Adaptive launcher foreground + themed-icon '
        'monochrome: GemWorld mark inside the 66dp safe zone.'))
    # Android 12+ system splash: 288dp icon, must fit a 192dp circle.
    write(f'{res}/drawable/splash_icon.xml', vector_drawable(
        288, 84, '@color/splash_mark', 'Android 12+ splash icon '
        '(windowSplashScreenAnimatedIcon), inside the 192dp circle.'))
    # Pre-12 splash (layer-list in launch_background.xml).
    write(f'{res}/drawable/launch_mark.xml', vector_drawable(
        132, 66, '@color/splash_mark', 'Android 7-11 launch splash mark.'))
    # Status-bar icon: white silhouette on 24dp, 1dp padding.
    write(f'{res}/drawable/ic_stat_notification.xml', vector_drawable(
        24, 11 * BOUND / EXTENT, '#FFFFFFFF', 'Notification small icon '
        '(white silhouette; the system tints it).'))
    # Legacy launcher (API 24-25): rounded paper tile with the mark.
    for folder, px in (('mdpi', 48), ('hdpi', 72), ('xhdpi', 96),
                       ('xxhdpi', 144), ('xxxhdpi', 192)):
        tile = rounded_square(px, 0.22, PAPER)
        inset = px * 0.04
        tile_img = Image.fromarray(tile.round().astype(np.uint8), 'RGBA')
        mark = compose(px, None, INK, scale=(px * 0.36) / BOUND)
        base = Image.new('RGBA', (px, px), (0, 0, 0, 0))
        t = tile_img.resize((int(px - 2 * inset),) * 2, Image.LANCZOS)
        base.alpha_composite(t, (int(inset), int(inset)))
        base.alpha_composite(mark)
        save(base, f'{res}/mipmap-{folder}/ic_launcher.png')


def ios():
    d = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    meta = json.loads((ROOT / d / 'Contents.json').read_text())
    for im in meta['images']:
        pt = float(im['size'].split('x')[0])
        px = round(pt * int(im['scale'][0]))
        # iOS masks the corners itself and rejects alpha.
        img = compose(px, PAPER, INK, (px * 0.33) / BOUND, alpha_bg=False)
        save(img, f'{d}/{im["filename"]}')
    li = 'ios/Runner/Assets.xcassets/LaunchImage.imageset'
    for name, k in (('LaunchImage.png', 1), ('LaunchImage@2x.png', 2),
                    ('LaunchImage@3x.png', 3)):
        px = 120 * k
        save(compose(px, None, INK, (px / 2) / BOUND), f'{li}/{name}')


def web():
    save(compose(32, None, INK, 15.5 / BOUND), 'web/favicon.png')
    for px in (192, 512):
        tile = Image.fromarray(
            rounded_square(px, 0.22, PAPER).round().astype(np.uint8), 'RGBA')
        tile.alpha_composite(compose(px, None, INK, (px * 0.36) / BOUND))
        save(tile, f'web/icons/Icon-{px}.png')
        # Maskable: full bleed, content inside the 80% safe circle.
        save(compose(px, PAPER, INK, (px * 0.33) / BOUND, alpha_bg=False),
             f'web/icons/Icon-maskable-{px}.png')


def play_store():
    out = 'docs/release/play_store'
    # 512x512 32-bit PNG, full square: Play rounds corners and adds shadow.
    save(compose(512, PAPER, INK, (512 * 0.34) / BOUND), f'{out}/icon-512.png')
    # Feature graphic 1024x500, 24-bit (no alpha).
    w, h = 1024, 500
    img = Image.new('RGB', (w, h), INK)
    draw = ImageDraw.Draw(img)
    fonts = ROOT / 'assets/fonts'
    title = ImageFont.truetype(str(fonts / 'Manrope-SemiBold.ttf'), 58)
    sub = ImageFont.truetype(str(fonts / 'Manrope-Regular.ttf'), 22)
    title_text, title_track = 'GEMWORLD', 12
    sub_text, sub_track = 'Diamonds · Gemstones · Jewellery · Watches', 1

    def width(text, font, tracking):
        return sum(draw.textlength(c, font=font) for c in text) + \
            tracking * (len(text) - 1)

    def spaced(text, font, x, y, tracking, fill):
        for ch in text:
            draw.text((x, y), ch, font=font, fill=fill)
            x += draw.textlength(ch, font=font) + tracking

    scale = (h * 0.27) / BOUND
    mark_w = 2 * EXTENT * scale
    gap = 60
    text_w = max(width(title_text, title, title_track),
                 width(sub_text, sub, sub_track))
    left = (w - (mark_w + gap + text_w)) / 2
    cov = mark_mask(h, scale)[..., None]
    tile = (np.array(INK, np.float32) * (1 - cov)
            + np.array(PAPER, np.float32) * cov)
    img.paste(Image.fromarray(tile.round().astype(np.uint8)),
              (round(left + mark_w / 2 - h / 2), 0))
    tx = left + mark_w + gap
    spaced(title_text, title, tx, h / 2 - 62, title_track, PAPER)
    spaced(sub_text, sub, tx + 2, h / 2 + 22, sub_track, (190, 186, 178))
    save(img, f'{out}/feature-graphic-1024x500.png')


def masters():
    out = 'docs/brand'
    s = 1.0
    write(f'{out}/gemworld-mark.svg', svg(512, None, INK_HEX, s))
    write(f'{out}/gemworld-mark-white.svg', svg(512, None, '#FFFFFF', s))
    write(f'{out}/gemworld-app-icon.svg', svg(512, PAPER_HEX, INK_HEX, s))
    save(compose(1024, PAPER, INK, 2.0, alpha_bg=False),
         f'{out}/gemworld-logo-1024.png')
    write('lib/core/brand/gemworld_mark_data.dart', dart_data())


if __name__ == '__main__':
    android()
    ios()
    web()
    play_store()
    masters()
