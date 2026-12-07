"""Draws the ✕ of the slips' 'TEAR ✕' label into film_capture stills, in place.

Why: `flutter test` runs with test fonts and no per-glyph font fallback. The label's family ('monospace' = Noto Sans
Mono in loadFilmFonts) has no U+2715, so every capture shows an empty box ("tofu") where a phone shows ✕ from
Android's symbol fonts. A fallback family does not help (tried 2026-12-07: no fallback in tests) and fontTools is not
installed, so the box is found and replaced here: the paper is filled back in and a ✕ is drawn in the label's ink.

usage: /home/tuneeca/Clippers/.venv/bin/python -I film_capture/patch_tear_x.py <still.png> [...]
Prints the boxes it replaced; a still without slips is left untouched. Run it after run_stills.sh on any still that
shows the dispenser (tasks, archive, tester list, the tablet desk).
"""
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageDraw


def components(mask):
    h, w = mask.shape
    seen = np.zeros_like(mask)
    for y0, x0 in zip(*np.nonzero(mask)):
        if seen[y0, x0]:
            continue
        q, pts = deque([(y0, x0)]), []
        seen[y0, x0] = True
        while q:
            y, x = q.popleft()
            pts.append((y, x))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    yy, xx = y + dy, x + dx
                    if 0 <= yy < h and 0 <= xx < w and mask[yy, xx] and not seen[yy, xx]:
                        seen[yy, xx] = True
                        q.append((yy, xx))
        yield np.array(pts)


def tofu_boxes(lum):
    """Hollow upright rectangles of grey ink on the cream paper: the tofu, never a letter (the A and R of TEAR
    have holes too, but their outline is far from a rectangle's 2 (w + h) pixels)."""
    x_from = lum.shape[1] // 2  # the label sits at the slip's right end
    sub = lum[:, x_from:]
    # paper within 4 px (any direction): keeps the search on the slips, and fast
    paper = sub > 226
    near = paper.copy()
    for d in range(1, 5):
        near[d:] |= paper[:-d]
        near[:-d] |= paper[d:]
        near[:, d:] |= paper[:, :-d]
        near[:, :-d] |= paper[:, d:]
    out = []
    # two passes: crisp phone stills (ink < 190) and the fainter, smaller boxes of the 10" tablet stills (< 212)
    for limit in (190, 212):
        for box in _boxes(sub, (sub < limit) & (sub > 60) & near):
            if not any(abs(box[0] - b[0]) < 4 and abs(box[1] - b[1]) < 4 for b in out):
                out.append(box)
    return [(y, x + x_from, h, w) for y, x, h, w in out]


def _boxes(sub, mask):
    out = []
    for c in components(mask):
        (y0, x0), (y1, x1) = c.min(0), c.max(0)
        h, w = y1 - y0 + 1, x1 - x0 + 1
        if not (9 <= h <= 60 and 4 <= w <= 40 and 1.5 <= h / w <= 2.6):
            continue
        outline = 2 * (h + w)
        if not (0.7 * outline <= len(c) <= 1.6 * outline):
            continue
        # straight sides and square corners (a 0 or an O on a light plate is round); "ink" = darker than halfway
        # between the outline's darkest pixel and the paper, so thin small boxes (tablet stills) count too
        patch = sub[y0:y1 + 1, x0:x1 + 1]
        box = patch < (patch.min() + 230) / 2 + 12
        sides = [box[:, :2].any(axis=1).mean(), box[:, -2:].any(axis=1).mean(),
                 box[:2, :].any(axis=0).mean(), box[-2:, :].any(axis=0).mean()]
        corners = [box[0, 0] or box[1, 1], box[0, -1] or box[1, -2], box[-1, 0] or box[-2, 1],
                   box[-1, -1] or box[-2, -2]]
        if min(sides) < 0.9 or not all(corners):
            continue
        inner = sub[y0 + 3:y1 - 2, x0 + 3:x1 - 2]
        if inner.size and inner.min() > 200 and sub[max(0, y0 - 4), (x0 + x1) // 2] > 200:
            out.append((int(y0), int(x0), int(h), int(w)))
    return out


def patch(path):
    im = Image.open(path)
    mode = im.mode
    rgb = np.asarray(im.convert('RGB')).astype(np.float32)
    lum = rgb.mean(axis=2)
    boxes = tofu_boxes(lum)
    for y0, x0, h, w in boxes:
        s = h / 23.0  # 23 px tall at FILM_PR=4
        # ink: the darkest pixels of the TEAR letters just left of the box
        band = rgb[y0:y0 + h, max(0, x0 - int(80 * s)):x0 - 2].reshape(-1, 3)
        ink = band[np.argsort(band.mean(axis=1))[:max(4, len(band) // 40)]].mean(axis=0)
        # paper back in: per row, a blend of the paper just left and just right of the box
        m = max(2, int(round(2 * s)))
        ya, yb, xa, xb = y0 - m, y0 + h + m, x0 - m, x0 + w + m
        left = rgb[ya:yb, xa - 3:xa].mean(axis=1)
        right = rgb[ya:yb, xb:xb + 3].mean(axis=1)
        t = np.linspace(0, 1, xb - xa)[None, :, None]
        rgb[ya:yb, xa:xb] = left[:, None, :] * (1 - t) + right[:, None, :] * t
        # the ✕: two strokes, centred on the box (= the caps' middle), drawn 4x and scaled down for clean edges
        k, half, width = 4, 7.5 * s, 2.7 * s
        cy, cx = y0 + (h - 1) / 2, x0 + (w - 1) / 2
        size = (xb - xa, yb - ya)
        mask = Image.new('L', (size[0] * k, size[1] * k), 0)
        d = ImageDraw.Draw(mask)
        ox, oy = (cx - xa + 0.5) * k, (cy - ya + 0.5) * k
        for sx in (-1, 1):
            d.line([(ox - half * k, oy - sx * half * k), (ox + half * k, oy + sx * half * k)], fill=255,
                   width=max(1, int(round(width * k))))
        a = np.asarray(mask.resize(size, Image.LANCZOS)).astype(np.float32)[:, :, None] / 255
        rgb[ya:yb, xa:xb] = rgb[ya:yb, xa:xb] * (1 - a) + ink[None, None, :] * a
    if boxes:
        out = Image.fromarray(np.clip(rgb + 0.5, 0, 255).astype(np.uint8), 'RGB')
        if mode == 'RGBA':
            out.putalpha(im.getchannel('A'))
        out.save(path)  # in place: hard links to this still see the fix too
    return boxes


if __name__ == '__main__':
    for p in sys.argv[1:]:
        b = patch(p)
        print(f'{p}: {len(b)} box(es) replaced', b)
