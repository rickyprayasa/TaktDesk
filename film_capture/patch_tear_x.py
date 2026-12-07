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
from PIL import Image, ImageDraw, ImageFont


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
    x_from = 0  # whole width: the telemetry slip's 📊 sits on the left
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
    # third pass, relative to the paper around it: the light theme's slip paper (~218) and paper dimmed by a sheet's
    # scrim (~106, ink ~65) never pass the fixed thresholds above
    for box in relative_boxes(sub):
        if not any(abs(box[0] - b[0]) < 4 and abs(box[1] - b[1]) < 4 for b in out):
            out.append(box)
    return [(y, x + x_from, h, w) for y, x, h, w in out]


def _box_mean(a, r):
    k = 2 * r + 1
    p = np.pad(a, r, mode='edge')
    i = np.zeros((p.shape[0] + 1, p.shape[1] + 1), np.float64)
    i[1:, 1:] = p.cumsum(0).cumsum(1)
    return (i[k:, k:] - i[:-k, k:] - i[k:, :-k] + i[:-k, :-k]) / (k * k)


def _runs(m, axis, maxlen):
    """Length of the run of True starting at each pixel, going right (axis 1) or down (axis 0), up to maxlen."""
    run = m.astype(np.int16)
    acc = m.copy()
    for k in range(1, maxlen):
        nxt = np.zeros_like(acc)
        if axis == 1:
            nxt[:, :-k] = acc[:, :-k] & m[:, k:]
        else:
            nxt[:-k] = acc[:-k] & m[k:]
        acc = nxt
        if not acc.any():
            break
        run += acc
    return run


def relative_boxes(lum, hmin=9, hmax=40):
    """Hollow upright rectangles whose ink is darker than the paper around it, at any paper brightness."""
    mean = _box_mean(lum, 7)
    ink = (lum < mean - 9) & (mean > 80) & (lum > 25)
    d = ink.copy()  # 1 px of slack for the anti-aliased outline
    d[1:] |= ink[:-1]; d[:-1] |= ink[1:]; d[:, 1:] |= ink[:, :-1]; d[:, :-1] |= ink[:, 1:]
    hr, vr = _runs(d, 1, hmax), _runs(d, 0, hmax + 2)
    top_left = d.copy()
    top_left[1:] &= ~d[:-1]
    top_left[:, 1:] &= ~d[:, :-1]
    out = []
    for y, x in np.argwhere(top_left & (hr >= 5) & (vr >= hmin)):
        w, h = int(hr[y, x]), int(vr[y, x])
        if not (1.4 <= h / w <= 2.8) or y + h + 4 > lum.shape[0] or x + w + 4 > lum.shape[1] or y < 4 or x < 4:
            continue
        if d[y:y + h, x + w - 1].mean() < 0.85 or d[y + h - 1, x:x + w].mean() < 0.85:
            continue  # no right or bottom side
        inner = ink[y + 3:y + h - 3, x + 3:x + w - 3]
        if inner.size == 0 or inner.any():
            continue  # not hollow
        ring = ink[y - 4:y + h + 4, x - 4:x + w + 4].copy()
        ring[3:-3, 3:-3] = False
        if ring.sum() > 2:
            continue  # other ink touching it: part of a letter or a frame, not a lone box
        px = lum[y:y + h, x:x + w]
        paper = np.median(lum[y + 3:y + h - 3, x + 3:x + w - 3])
        if paper - px.min() < 15 or abs(paper - np.median(lum[y - 4:y - 1, x:x + w])) > 12:
            continue
        ys, xs = np.nonzero(ink[y:y + h, x:x + w])
        y0, x0 = y + ys.min(), x + xs.min()
        hh, ww = ys.max() - ys.min() + 1, xs.max() - xs.min() + 1
        b = ink[y0:y0 + hh, x0:x0 + ww]
        # square corners and straight sides (an O or a 0 on the spec plate is round at the corners)
        corners = [b[0, 0] or b[1, 1], b[0, -1] or b[1, -2], b[-1, 0] or b[-2, 1], b[-1, -1] or b[-2, -2]]
        sides = [b[:, :2].any(axis=1).mean(), b[:, -2:].any(axis=1).mean(),
                 b[:2].any(axis=0).mean(), b[-2:].any(axis=0).mean()]
        # a hairline outline: the box's sides are 1-2 px; a 0 or O has ~3 px strokes (6+ ink px across a middle row)
        thin = b[hh // 4:hh - hh // 4].sum(axis=1).mean() <= 4.5 and b[:, ww // 4:ww - ww // 4].sum(axis=0).mean() <= 4.5
        # straight edges: the outermost row/column on each side is ink almost end to end (an O's curve is not)
        # sharp corners, the exact pixel (an O's ink mask rounds them off); the sides are checked over 2 px above,
        # so a fading box whose outline spills one faint column still counts
        straight = bool(b[0, 0] and b[0, -1] and b[-1, 0] and b[-1, -1])
        if hmin <= hh <= hmax and 1.5 <= hh / ww <= 2.6 and all(corners) and min(sides) >= 0.9 and thin and straight:
            out.append((int(y0), int(x0), int(hh), int(ww)))
    return out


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
        # paper all round: a ring 2-4 px outside the box must be bright too. A light key's face (~205) between the
        # strokes of a bright engraved letter looked like a box (the L of "25/5 DAILY", feat_hardware 1133).
        Y0, Y1, X0, X1 = max(0, y0 - 4), y1 + 5, max(0, x0 - 4), x1 + 5
        ring = sub[Y0:Y1, X0:X1].copy()
        ring[max(0, y0 - 1 - Y0):y1 + 2 - Y0, max(0, x0 - 1 - X0):x1 + 2 - X0] = 255
        if ring.size and np.percentile(ring, 5) < 212:
            continue
        if inner.size and inner.min() > 200 and sub[max(0, y0 - 4), (x0 + x1) // 2] > 200:
            out.append((int(y0), int(x0), int(h), int(w)))
    return out


EMOJI_FONT = '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf'  # Android's own emoji
ARROW_FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'


def glyphs_for(rgb, boxes):
    """Which character each box stands for. Grey ink: the ✕ of 'TEAR ✕' and of the telemetry slip's '[ CLOSE ✕ ]'.
    Amber ink: the telemetry slip's '[ 📊 VIEW FOCUS ANALYTICS & CHARTS ➔ ]', the left box 📊, the right one ➔.
    (🔒 and ✓ never show in captures: they run with Studio PRO unlocked.)"""
    amber = []
    for y0, x0, h, w in boxes:
        px = rgb[y0:y0 + h, x0:x0 + w]
        lum = px.mean(axis=2)
        ink = px[lum < (lum.min() + np.median(lum)) / 2]  # the outline, at any paper brightness
        amber.append(bool(len(ink)) and float((ink.max(axis=1) - ink.min(axis=1)).mean()) > 40)
    out = []
    for (y0, x0, h, w), am in zip(boxes, amber):
        # two boxes on one line can only be the telemetry slip's '[ 📊 ... ➔ ]', whatever the colour (while the slip
        # fades in, its amber is too washed out to tell from grey)
        row = [b[1] for b in boxes if abs(b[0] - y0) <= 3]
        if len(row) > 1:
            out.append('📊' if x0 == min(row) else '➔')
            continue
        # alone on its line (its partner faded out of reach): 📊 has only the '[' before it, ➔ and ✕ follow a word
        # (CHARTS, TEAR, CLOSE)
        lum = rgb[y0:y0 + h, max(0, x0 - 6 * h):max(0, x0 - h)].mean(axis=2)
        word = lum.size and (lum < np.median(lum) - 20).sum() > 0.35 * h * h
        out.append('➔' if am and word else ('✕' if word else '📊'))
    return out


def _emoji(char, height):
    f = ImageFont.truetype(EMOJI_FONT, 109)  # the bitmap emoji font only renders at 109 px
    im = Image.new('RGBA', (160, 160), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((8, 8), char, font=f, embedded_color=True)
    im = im.crop(im.getbbox())
    return im.resize((max(1, round(im.width * height / im.height)), max(1, round(height))), Image.LANCZOS)


def patch(path, boxes=None, chars=None, opacity=None):
    """Replaces the boxes found in the still (or the given boxes, with the given characters) in place.
    opacity: per box, for a label caught mid-fade (the colour emoji is drawn that faint; ✕/➔ take the faded ink)."""
    im = Image.open(path)
    mode = im.mode
    rgb = np.asarray(im.convert('RGB')).astype(np.float32)
    lum = rgb.mean(axis=2)
    if boxes is None:
        boxes = tofu_boxes(lum)
        chars = glyphs_for(rgb, boxes)
    for i, ((y0, x0, h, w), char) in enumerate(zip(boxes, chars)):
        s = h / 23.0  # 23 px tall at FILM_PR=4
        # ink: the darkest pixels of the label's letters just left of the box
        band = rgb[y0:y0 + h, max(0, x0 - int(80 * s)):x0 - 2].reshape(-1, 3)
        ink = band[np.argsort(band.mean(axis=1))[:max(4, len(band) // 40)]].mean(axis=0)
        # paper back in: per row, a blend of the paper just left and just right of the box
        m = max(2, int(round(2 * s)))
        ya, yb, xa, xb = y0 - m, y0 + h + m, x0 - m, x0 + w + m
        left = rgb[ya:yb, xa - 3:xa].mean(axis=1)
        right = rgb[ya:yb, xb:xb + 3].mean(axis=1)
        t = np.linspace(0, 1, xb - xa)[None, :, None]
        rgb[ya:yb, xa:xb] = left[:, None, :] * (1 - t) + right[:, None, :] * t
        cy, cx = y0 + (h - 1) / 2, x0 + (w - 1) / 2
        if char == '📊':
            # the colour emoji, about the height of the caps plus a little, centred on the box
            e = _emoji(char, 1.2 * h)
            ex, ey = round(cx - e.width / 2), round(cy - e.height / 2)
            a = np.asarray(e.getchannel('A')).astype(np.float32)[:, :, None] / 255
            if opacity is not None:
                a = a * opacity[i]
            c = np.asarray(e.convert('RGB')).astype(np.float32)
            rgb[ey:ey + e.height, ex:ex + e.width] = rgb[ey:ey + e.height, ex:ex + e.width] * (1 - a) + c * a
            continue
        # ✕ and ➔ in the label's ink, drawn 4x and scaled down for clean edges
        k = 4
        pad = round(h)  # room for a glyph wider than the box (the arrow)
        size = (xb - xa + 2 * pad, yb - ya)
        mask = Image.new('L', (size[0] * k, size[1] * k), 0)
        d = ImageDraw.Draw(mask)
        ox, oy = (cx - xa + pad + 0.5) * k, (cy - ya + 0.5) * k
        if char == '✕':  # two strokes, centred on the box (= the caps' middle)
            half, width = 7.5 * s, 2.7 * s
            for sx in (-1, 1):
                d.line([(ox - half * k, oy - sx * half * k), (ox + half * k, oy + sx * half * k)], fill=255,
                       width=max(1, int(round(width * k))))
        else:  # ➔ from DejaVu Sans Bold at the label's size (the box is ~0.72 em tall)
            f = ImageFont.truetype(ARROW_FONT, max(4, round(h / 0.72 * 0.85 * k)))
            d.text((ox, oy), char, font=f, fill=255, anchor='mm')
        a = np.asarray(mask.resize(size, Image.LANCZOS)).astype(np.float32)[:, :, None] / 255
        x1, x2 = xa - pad, xb + pad
        rgb[ya:yb, x1:x2] = rgb[ya:yb, x1:x2] * (1 - a) + ink[None, None, :] * a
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
