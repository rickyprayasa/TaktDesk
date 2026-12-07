#!/usr/bin/env python3
"""Flat demo video (the Nov 2026 "Video Demo Flat ZYKL" look): warm paper background, an amber mono kicker and a
bold Inter headline that writes itself in word by word, a copper-rimmed phone that pushes in from the top, a soft
touch dot, and an end card with the Google Play badge.

usage: compose_flat.py <clip> [--still SECONDS ...] [--silent] [--src DIR] [--out FILE]
  Frames + touches.json come from film_capture/run_content.sh (same capture as compose.py).
  Audio: the app's own sounds on their frames (compose.mix_audio); --silent writes a silent track instead,
  like the reference videos.
"""
import math, os, subprocess, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

import compose as C

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = C.REPO
W, H, FPS = 1080, 1350, 30
BG_TOP, BG_BOTTOM = (240, 236, 230), (226, 222, 214)
INK = (14, 12, 10)
AMBER = (196, 108, 0)
FONT_HEAD = os.path.join(HERE, 'fonts/Inter-700.woff2')
FONT_MONO = '/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf'
FONT_MONO_R = '/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf'
FONT_SANS = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
BADGE = os.path.abspath(os.path.join(REPO, '../zykl.app/public/images/badges/googleplay-badge-01-getit.width-1440.png'))

# Phone at rest (canvas px): copper rim, black bezel, screen in the capture's aspect.
PH_W, PH_H, PH_TOP, PH_R = 504, 1003, 300, 64
SCR_W, SCR_H = 470, 979          # 0.48, the capture's aspect
SCR_X, SCR_Y = (PH_W - SCR_W) // 2, (PH_H - SCR_H) // 2
SMAX = 1.45                      # never closer than this
TOP_ZOOMED = 250                 # the phone's top edge at SMAX (it pushes in from the top, under the headline)

KICK_Y, HEAD_Y = 78, 130         # cap top of the kicker, top of the headline box
INTRO, HOLD_END, XFADE, CARD = 0.6, 0.6, 0.6, 3.2
MOVE, LEAD = 0.9, 0.3

CLIPS = {
    # 1.1 feature clips, captured 2026-12-04 from the 1.1 UI (content_clips_test.dart, run_content.sh); seconds are
    # capture time (compose.py --cues). The phone pushes in from the top, so a zoom shows the upper part: keys low on
    # the screen (presets, the lockdown lever, the record drawer, the desk plate) get mild zooms or none.
    # dial: presets 0-4.4, crown pull + wind 4.4-11.9, start 11.9.
    'feat_dial': dict(
        chapters={'01': ('CHRONO DIAL', 'Daily, Deep or Quick. One tap.'),
                  '02': ('CHRONO DIAL', 'Or pull the crown and wind it.'),
                  '03': ('CHRONO DIAL', 'Press the crown. It starts.')},
        shots=[(0.5, 4.2, 1.2), (4.6, 11.6, 1.45), (12.2, None, 1.3)]),
    # dispenser: typing 0.6-10.4 (three tasks), stamp 11.0, tear 12.9, next task 14.9.
    'feat_dispenser': dict(
        chapters={'01': ('THERMAL DISPENSER', 'Print a task. Five per slip.'),
                  '02': ('THERMAL DISPENSER', 'Double tap. DONE, in red ink.'),
                  '03': ('THERMAL DISPENSER', 'Tear it off. Filed away.'),
                  '04': ('THERMAL DISPENSER', 'The next task moves up.')},
        shots=[(11.0, 14.8, 1.38), (15.0, None, 1.15)]),  # typing stays whole: the input sheet sits at the bottom
    # vinyl: drawer + Kyoto + needle 0.7-7.2, Harmonics + Debussy 7.2-11.0, spinning 11.0.
    'feat_vinyl': dict(
        chapters={'01': ('VINYL SOUNDSCAPES', 'Atmospheres: rain, a stream.'),
                  '02': ('VINYL SOUNDSCAPES', 'Harmonics: piano, Debussy.'),
                  '03': ('VINYL SOUNDSCAPES', 'The platter really spins.')},
        shots=[(11.0, None, 1.4)]),
    # lockdown: start 0-3.0, lock 3.0, hold the lever 5.4-11.5, released 11.5.
    'feat_lockdown': dict(
        chapters={'01': ('MONASTIC LOCKDOWN', 'Start a session.'),
                  '02': ('MONASTIC LOCKDOWN', 'Lock in. Calls go quiet.'),
                  '03': ('MONASTIC LOCKDOWN', 'Want out? Hold for 5 seconds.'),
                  '04': ('MONASTIC LOCKDOWN', 'Long enough to mean it.')},
        shots=[(0.3, 2.8, 1.3), (3.0, 5.2, 1.12), (11.6, None, 1.3)]),
    # analytics: plate 0-3.2, dialog 3.2, day / week / month 4.9+.
    'feat_analytics': dict(
        chapters={'01': ('FOCUS ANALYTICS', 'Tap the plate. Today at a glance.'),
                  '02': ('FOCUS ANALYTICS', 'Every session, on your phone.'),
                  '03': ('FOCUS ANALYTICS', 'Day, week, month. Your streak.')},
        shots=[(4.9, None, 1.22)]),
    # editions: Bauhaus 2.8, Brass 9.6, Walnut 11.6, Indigo 13.6, Walnut tour 15.6, light Bauhaus tour 21.8.
    'feat_editions': dict(
        chapters={'01': ('HARDWARE EDITIONS', 'Twelve editions. Four are free.'),
                  '02': ('HARDWARE EDITIONS', 'Bauhaus Heritage, 1925.'),
                  '03': ('HARDWARE EDITIONS', 'Raw Brass & Patina, 1954.'),
                  '04': ('HARDWARE EDITIONS', 'Mid-Century Walnut, 1958.'),
                  '05': ('HARDWARE EDITIONS', 'Indigo Astronomical, 1974.'),
                  '06': ('HARDWARE EDITIONS', 'The whole instrument changes.'),
                  '07': ('HARDWARE EDITIONS', 'Light or dark.')},
        shots=[(2.8, 15.4, 1.35)]),
    # 1.1 previews (2026-12-05, content prev_*): many interactions per instrument, to show the UI's motion.
    # dial: boot 0-5.6, cassette keys 5.6-9.4, crown (focus 40, break 8, long 20) 9.4-17.8, start 17.8,
    # jump to the last 2 s 20.7 (bell 22.9), break 24.7.
    'prev_dial': dict(
        chapters={'01': ('CHRONO DIAL', 'It wakes up like an instrument.'),
                  '02': ('CHRONO DIAL', 'Cassette keys pick a rhythm.'),
                  '03': ('CHRONO DIAL', 'Pull the crown. Wind each stage.'),
                  '04': ('CHRONO DIAL', 'Push it back in. It starts.'),
                  '05': ('CHRONO DIAL', '40 minutes later, the bell.'),
                  '06': ('CHRONO DIAL', 'Press again for the break.')},
        shots=[(0.4, 5.0, 1.3), (5.9, 9.2, 1.2), (9.7, 17.6, 1.45), (18.1, None, 1.35)]),
    # dispenser: typing 0.6-10.1 (three tasks), stamps 10.6 / 11.9, tears 13.9 / 15.7, archive out 16.8, in 19.1.
    'prev_dispenser': dict(
        chapters={'01': ('THERMAL DISPENSER', 'Type a task. It prints.'),
                  '02': ('THERMAL DISPENSER', 'Double tap. Stamped DONE.'),
                  '03': ('THERMAL DISPENSER', 'Tear it off the roll.'),
                  '04': ('THERMAL DISPENSER', 'Every slip goes in the archive.'),
                  '05': ('THERMAL DISPENSER', 'One task left. Keep going.')},
        shots=[(10.2, 16.0, 1.38), (16.4, 19.9, 1.22), (20.1, None, 1.12)]),
    # vinyl: paging to Campfire Embers 0.7-5.5, needle 7.0, level wheel 8.4-9.8, Harmonics + Debussy 11.0-15.4,
    # arm lifted 15.9, dropped again 19.4.
    'prev_vinyl': dict(
        chapters={'01': ('VINYL SOUNDSCAPES', 'Flip through the records.'),
                  '02': ('VINYL SOUNDSCAPES', 'Drop the needle.'),
                  '03': ('VINYL SOUNDSCAPES', 'Roll the record level.'),
                  '04': ('VINYL SOUNDSCAPES', 'Harmonics: piano, cello, Debussy.'),
                  '05': ('VINYL SOUNDSCAPES', 'Lift the arm. It spins down.'),
                  '06': ('VINYL SOUNDSCAPES', 'And back down. 33⅓ RPM.')},
        shots=[(0.8, 5.3, 1.12), (5.6, 10.8, 1.45), (11.0, 15.2, 1.12), (15.5, None, 1.42)]),
    # desk: plate tap 1.0 (the slip prints), analytics 3.3 (DAY 5.1, MONTH 7.3, YEAR 9.5), start 13.2, lock 15.8,
    # unlatch held 17.6-22.9, DARK pill 24.2.
    'prev_desk': dict(
        chapters={'01': ('FOCUS ANALYTICS', 'Tap the plate. Today prints.'),
                  '02': ('FOCUS ANALYTICS', 'Day, month, year. On your phone.'),
                  '03': ('MONASTIC LOCKDOWN', 'Lock in. Calls go quiet.'),
                  '04': ('MONASTIC LOCKDOWN', 'Want out? Hold for 5 seconds.'),
                  '05': ('DARK OR LIGHT', 'One switch. A new finish.')},
        shots=[(1.2, 3.0, 1.2), (13.3, 22.8, 1.12), (23.3, None, 1.3)]),
    # Capture 2026-11-30 (content feat_hardware); seconds are capture time (compose.py --cues).
    'feat_hardware': dict(
        chapters={
            '01': ('HARDWARE KEYS', 'Press a key. It stays down.'),
            '02': ('VINYL', 'The level sits above your thumb.'),
            '03': ('HARDWARE KEYS', 'Cassette keys pick a rhythm.'),
            '04': ('SERVICE HATCH', 'Every control is hardware.'),
            '05': ('SERVICE HATCH', 'Switches that throw.'),
            '06': ('SERVICE HATCH', 'Roll the volume wheel.'),
            '07': ('SERVICE HATCH', 'Tick every minute, or every 5.'),
            '08': ('ALARM CHIMES', 'A pilot lamp marks your bell.'),
            '09': ('HARDWARE EDITIONS', 'Cut from every edition.'),
            '10': ('HARDWARE EDITIONS', 'Same keys. A new finish.'),
            '11': ('MONASTIC LOCKDOWN', 'Lock in. The key stays down.'),
        },
        # capture 2026-11-30 19:00 (1389 frames): keys 0.8-2.4, vinyl wheel 3.7-7.2, cassette 8.8-11.3,
        # switches/wheel/minute tick 15.6-24.2, chimes 25.7-27.9, Bauhaus 30.8, Walnut 37.3, lockdown 41.8.
        shots=[(0.6, 3.4, 1.22), (3.7, 7.2, 1.45), (8.6, 12.4, 1.36), (15.5, 24.2, 1.45), (25.3, 29.8, 1.45),
               (41.2, None, 1.3)],
    ),
}


import make_teaser  # noqa: E402  (the 1.1 teaser: cut from the prev_* captures)
CLIPS['prev_teaser'] = make_teaser.clip_config()


def font(path, size):
    return ImageFont.truetype(path, size)


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * t * (t * (t * 6 - 15) + 10)


def background():
    bg = Image.new('RGB', (W, H))
    d = ImageDraw.Draw(bg)
    for y in range(H):
        k = max(0.0, (y - H * 0.45) / (H * 0.55)) ** 1.6
        d.line([(0, y), (W, y)], fill=tuple(round(a + (b - a) * k) for a, b in zip(BG_TOP, BG_BOTTOM)))
    # a faint vignette at the sides
    vig = Image.new('L', (W, H), 0)
    ImageDraw.Draw(vig).ellipse((-W * 0.35, -H * 0.2, W * 1.35, H * 1.1), fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(120))
    dark = Image.new('RGB', (W, H), (232, 228, 221))
    return Image.composite(bg, dark, vig)


class Phone:
    """Copper-rimmed phone built once at SMAX; scaled down per frame."""

    def __init__(self):
        s = SMAX
        self.w, self.h = round(PH_W * s), round(PH_H * s)
        pad = round(40 * s)
        self.pad = pad
        body = Image.new('RGBA', (self.w + 2 * pad, self.h + 2 * pad), (0, 0, 0, 0))
        d = ImageDraw.Draw(body)
        x0, y0, x1, y1 = pad, pad, pad + self.w, pad + self.h
        R = round(PH_R * s)
        # side keys (right edge)
        for a, b in ((200, 270), (310, 430)):
            d.rounded_rectangle((x1 - 3 * s, y0 + a * s, x1 + 4 * s, y0 + b * s), 3 * s, fill=(196, 112, 60))
        # copper rim: lit top-left, darker bottom-right
        rim = Image.new('RGBA', body.size, (0, 0, 0, 0))
        g = Image.linear_gradient('L').rotate(-35, expand=False).resize(body.size)
        lit = Image.new('RGBA', body.size, (232, 152, 96, 255))
        shade = Image.new('RGBA', body.size, (176, 92, 46, 255))
        rim = Image.composite(shade, lit, g)
        m = Image.new('L', body.size, 0)
        ImageDraw.Draw(m).rounded_rectangle((x0, y0, x1, y1), R, fill=255)
        body.paste(rim, (0, 0), m)
        d.rounded_rectangle((x0 + 2 * s, y0 + 2 * s, x1 - 2 * s, y1 - 2 * s), R - 2 * s, outline=(240, 178, 128),
                            width=max(1, round(0.8 * s)))
        d.rounded_rectangle((x0 + 5 * s, y0 + 5 * s, x1 - 5 * s, y1 - 5 * s), R - 5 * s, fill=(8, 8, 9))
        self.body = body
        # screen
        self.sx, self.sy = pad + round(SCR_X * s), pad + round(SCR_Y * s)
        self.sw, self.sh = round(SCR_W * s), round(SCR_H * s)
        self.mask = Image.new('L', (self.sw, self.sh), 0)
        ImageDraw.Draw(self.mask).rounded_rectangle((0, 0, self.sw - 1, self.sh - 1), round(52 * s), fill=255)
        # punch-hole camera, drawn over the app like the reference
        self.cam = (self.sx + self.sw / 2, self.sy + 33 * s, 8 * s)
        # soft shadow under the phone
        sh = Image.new('L', body.size, 0)
        ImageDraw.Draw(sh).rounded_rectangle((x0 + 10 * s, y0 + 26 * s, x1 - 10 * s, y1 + 14 * s), R, fill=110)
        self.shadow = sh.filter(ImageFilter.GaussianBlur(26 * s))
        self._cache = (None, None)

    def at_smax(self, frame_path, touch):
        key = (frame_path, touch)
        if self._cache[0] == key:
            return self._cache[1]
        img = Image.new('RGBA', self.body.size, (0, 0, 0, 0))
        img.paste((40, 36, 32, 255), (0, 0), self.shadow)
        img.alpha_composite(self.body)
        scr = Image.open(frame_path).convert('RGB').resize((self.sw, self.sh), Image.LANCZOS)
        d = ImageDraw.Draw(scr)
        cx, cy, r = self.cam
        cx, cy = cx - self.sx, cy - self.sy
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(2, 2, 3))
        if touch:
            u, v, a = touch
            tx, ty = u * self.sw, v * self.sh
            ring = Image.new('RGBA', scr.size, (0, 0, 0, 0))
            rd = ImageDraw.Draw(ring)
            rr = 22 * SMAX
            rd.ellipse((tx - rr, ty - rr + 3, tx + rr, ty + rr + 3), fill=(0, 0, 0, round(60 * a)))
            ring = ring.filter(ImageFilter.GaussianBlur(4))
            rd = ImageDraw.Draw(ring)
            rd.ellipse((tx - rr, ty - rr, tx + rr, ty + rr), fill=(255, 255, 255, round(150 * a)),
                       outline=(255, 255, 255, round(220 * a)), width=2)
            scr = scr.convert('RGBA')
            scr.alpha_composite(ring)
            scr = scr.convert('RGB')
        img.paste(scr, (self.sx, self.sy), self.mask)
        self._cache = (key, img)
        return img

    def place(self, canvas, frame_path, scale, top, touch=None, alpha=1.0):
        """Draws the phone at [scale] with its body's top edge at [top] (canvas px), centred horizontally."""
        img = self.at_smax(frame_path, touch)
        k = scale / SMAX
        size = (round(img.size[0] * k), round(img.size[1] * k))
        img = img.resize(size, Image.LANCZOS) if k != 1 else img
        x = round(W / 2 - size[0] / 2)
        y = round(top - self.pad * k)
        if alpha < 1:
            img = img.copy()
            img.putalpha(img.getchannel('A').point(lambda p: round(p * alpha)))
        canvas.alpha_composite(img, (x, y)) if 0 <= x and 0 <= y else _paste_clipped(canvas, img, x, y)


def _paste_clipped(canvas, img, x, y):
    canvas.paste(img, (x, y), img)


def phone_top(scale):
    """The phone pushes in from the top: at rest its top is PH_TOP, at SMAX it is TOP_ZOOMED."""
    return PH_TOP + (TOP_ZOOMED - PH_TOP) * (scale - 1) / (SMAX - 1)


def zoom_track(shots, n_frames):
    """Capture frame -> phone scale. Each shot holds its scale from LEAD before its start to its end; every change
    of target eases over MOVE from wherever the camera is, so back-to-back shots glide straight into each other."""
    def target(t):
        for a, b, sc in shots:
            if a - LEAD <= t and (b is None or t < b):
                return sc
        return 1.0
    out, cur, anim, last = [], 1.0, None, 1.0
    for f in range(n_frames):
        tgt = target(f / FPS)
        if tgt != last:
            anim, last = (f, cur, tgt), tgt
        if anim:
            f0, s0, s1 = anim
            cur = s0 + (s1 - s0) * smooth((f - f0) / (MOVE * FPS))
        out.append(cur)
    return out


class Headline:
    """Kicker + headline per chapter; the old line fades out, the new one writes itself in word by word."""

    def __init__(self):
        self.fk = font(FONT_MONO, 24)
        self.fh = font(FONT_HEAD, 50)
        self._words = {}
        # Inter-700.woff2 is a subset: a glyph it lacks (⅓ in "33⅓ RPM") drew Inter's "NO GLYPH" box into the
        # 1.1 vinyl preview. Such characters come from DejaVu Sans Bold instead.
        self.fh_fallback = font(FONT_SANS.replace('DejaVuSans.ttf', 'DejaVuSans-Bold.ttf'), 50)
        self._missing = self._mask('\U0010FFFD')
        self._has = {}

    def _mask(self, c):
        m = self.fh.getmask(c)
        return m.size, bytes(m)

    def font_for(self, c):
        if c not in self._has:
            self._has[c] = c.isspace() or self._mask(c) != self._missing
        return self.fh if self._has[c] else self.fh_fallback

    def kicker_img(self, text):
        text = text.upper()
        track = 3.7
        d = ImageDraw.Draw(Image.new('L', (1, 1)))
        w = sum(d.textlength(c, font=self.fk) for c in text) + track * (len(text) - 1)
        img = Image.new('RGBA', (round(w) + 4, 40), (0, 0, 0, 0))
        dd = ImageDraw.Draw(img)
        x = 2
        for c in text:
            dd.text((x, 0), c, font=self.fk, fill=AMBER + (255,))
            x += dd.textlength(c, font=self.fk) + track
        return img

    def layout(self, text):
        """Word images at their final centred x positions."""
        if text in self._words:
            return self._words[text]
        d = ImageDraw.Draw(Image.new('L', (1, 1)))
        words = text.split(' ')
        track = -1.1
        space = d.textlength(' ', font=self.fh) + track
        widths = [sum(d.textlength(c, font=self.font_for(c)) for c in w) + track * (len(w) - 1) for w in words]
        total = sum(widths) + space * (len(words) - 1)
        x = W / 2 - total / 2
        out = []
        base = 6 + self.fh.getmetrics()[0]  # Inter's baseline in the word image
        for w, ww in zip(words, widths):
            img = Image.new('L', (round(ww) + 24, 90), 0)
            dd = ImageDraw.Draw(img)
            cx = 12
            for c in w:
                f = self.font_for(c)
                if f is self.fh:
                    dd.text((cx, 6), c, font=f, fill=255)
                else:  # a fallback glyph, on Inter's baseline
                    dd.text((cx, base), c, font=f, fill=255, anchor='ls')
                cx += dd.textlength(c, font=f) + track
            out.append((round(x) - 12, img))
            x += ww + space
        self._words[text] = out
        return out

    def draw(self, canvas, kicker, kicker_a, text, words_t, out_a=None):
        """words_t: seconds since this headline started writing in (None = fully shown).
        out_a: 0..1 fade-out progress of this headline (None = not fading)."""
        if kicker and kicker_a > 0:
            k = self.kicker_img(kicker)
            if kicker_a < 1:
                k.putalpha(k.getchannel('A').point(lambda p: round(p * kicker_a)))
            canvas.alpha_composite(k, (round(W / 2 - k.size[0] / 2), KICK_Y - 4))
        if not text:
            return
        for i, (x, mask) in enumerate(self.layout(text)):
            if out_a is not None:
                a = 1 - smooth(out_a)
                col = tuple(round(c + (170 - c) * smooth(out_a)) for c in INK)
                blur = 0
            elif words_t is None:
                a, col, blur = 1.0, INK, 0
            else:
                p = smooth((words_t - i * 0.08) / 0.34)
                if p <= 0:
                    continue
                a = p
                col = tuple(round(150 + (c - 150) * p) for c in INK)
                blur = round((1 - p) * 7 * 2) / 2
            m = mask.filter(ImageFilter.GaussianBlur(blur)) if blur > 0 else mask
            layer = Image.new('RGBA', m.size, col + (255,))
            layer.putalpha(m.point(lambda v: round(v * a)))
            canvas.alpha_composite(layer, (x, HEAD_Y - 6))


def chapter_timeline(touches, chapters):
    """Capture frame -> chapter key, plus change frames."""
    keys = []
    for t in touches:
        ch = (t.get('ch') or '').split('|')[0]
        keys.append(ch if ch in chapters else (keys[-1] if keys else None))
    return keys


def end_card(phone, last_frame):
    img = background().convert('RGBA')
    d = ImageDraw.Draw(img)
    f_logo = font(FONT_HEAD, 76)
    word, track = 'ZYKL', 34
    w = sum(d.textlength(c, font=f_logo) for c in word) + track * (len(word) - 1)
    x = W / 2 - w / 2
    for c in word:
        d.text((x, 66), c, font=f_logo, fill=INK + (255,))
        x += d.textlength(c, font=f_logo) + track
    f_tag = font(FONT_HEAD, 42)
    a, b = 'Quiet Time. ', 'Physical Intent.'
    wa, wb = d.textlength(a, font=f_tag), d.textlength(b, font=f_tag)
    x = W / 2 - (wa + wb) / 2
    d.text((x, 165), a, font=f_tag, fill=INK + (255,))
    d.text((x + wa, 165), b, font=f_tag, fill=(214, 120, 18, 255))
    small = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    phone.place(small, last_frame, 0.6, 252)
    img.alpha_composite(small)
    url_y = 1102
    if os.path.exists(BADGE):
        badge = Image.open(BADGE).convert('RGBA')
        badge = badge.crop(badge.getchannel('A').getbbox())  # the PNG carries transparent margins
        bw = 345
        badge = badge.resize((bw, round(badge.size[1] * bw / badge.size[0])), Image.LANCZOS)
        img.alpha_composite(badge, (round(W / 2 - bw / 2), 940))
        url_y = 940 + badge.size[1] + 62
    f_url = font(FONT_MONO_R, 32)
    d.text((W / 2, url_y), 'zykl.app', font=f_url, fill=(52, 52, 52, 255), anchor='mm')
    f_tm = font(FONT_SANS, 15)
    d.text((W / 2, 1300), 'Google Play and the Google Play logo are trademarks of Google LLC.', font=f_tm,
           fill=(112, 110, 106, 255), anchor='mm')
    return img


def main():
    args = sys.argv[1:]
    clip = args[0]
    cfg = CLIPS[clip]
    src = os.path.expanduser(f'~/.cache/zykl-film/content/{clip}')
    out = os.path.abspath(os.path.join(REPO, '../zykl.app/promo/Video Demo Flat ZYKL',
                                       f'ZYKL_Demo_{clip.split("_")[-1].capitalize()}_4x5.mp4'))
    stills, silent = [], False
    i = 1
    while i < len(args):
        if args[i] == '--src':
            src = os.path.expanduser(args[i + 1]); i += 2
        elif args[i] == '--out':
            out = args[i + 1]; i += 2
        elif args[i] == '--silent':
            silent = True; i += 1
        elif args[i] == '--still':
            i += 1
            while i < len(args) and not args[i].startswith('--'):
                stills.append(float(args[i])); i += 1
        else:
            sys.exit(f'unknown arg {args[i]}')
    touches = C.load_meta(src)
    n = len(touches)
    fp = lambda idx: os.path.join(src, f'{min(n, idx + 1):04d}.png')
    chapters = cfg['chapters']
    ch_of = chapter_timeline(touches, chapters)
    scales = zoom_track(cfg['shots'], n)
    bg = background().convert('RGBA')
    phone = Phone()
    head = Headline()
    n_intro, n_hold, n_x, n_card = (round(x * FPS) for x in (INTRO, HOLD_END, XFADE, CARD))
    total = n_intro + n + n_hold + n_x + n_card
    card = end_card(phone, fp(n - 1))
    # chapter start frames (capture index)
    starts = {}
    for idx, ch in enumerate(ch_of):
        if ch and ch not in starts:
            starts[ch] = idx
    order = sorted(starts, key=lambda c: starts[c])

    # touch dot: fraction coords while the finger is down, faded over 3 frames
    down = [(t.get('down') and 'x' in t) for t in touches]

    def touch_at(idx):
        if idx < 0 or idx >= n:
            return None
        k = None
        for j in range(idx, max(-1, idx - 4), -1):
            if down[j]:
                k = j
                break
        if k is None:
            return None
        a = 1.0 if down[idx] else max(0.0, 1 - (idx - k) / 3)
        t = touches[k]
        return (round(float(t['x']), 3), round(float(t['y']), 3), round(a, 2))

    def frame(k):
        canvas = bg.copy()
        gt = k / FPS
        if k >= n_intro + n + n_hold:
            p = (k - (n_intro + n + n_hold)) / max(1, n_x)
            if p >= 1:
                return card.convert('RGB')
            last = render(n - 1, canvas, gt).convert('RGBA')
            return Image.blend(last, card, smooth(p)).convert('RGB')
        idx = min(n - 1, max(0, k - n_intro))
        return render(idx, canvas, gt)

    def render(idx, canvas, gt):
        s = scales[idx]
        alpha = smooth(gt / 0.5) if gt < 0.5 else 1.0
        phone.place(canvas, fp(idx), s, phone_top(s), touch_at(idx), alpha)
        ch = ch_of[idx] or order[0]
        kick, text = chapters[ch]
        pos = order.index(ch)
        if pos == 0:
            words_t = gt - 0.25
            kick_a = smooth(gt / 0.3)
        else:
            t_in = (idx - starts[ch]) / FPS
            prev = chapters[order[pos - 1]]
            if t_in < 0.22:
                # the previous line fades out; a new section crossfades its kicker
                same = prev[0] == kick
                # a new kicker replaces the old one in turn (out, then in), never on top of it
                head.draw(canvas, 'ZYKL · ' + prev[0], 1.0 if same else 1 - smooth(t_in / 0.11), prev[1], None,
                          out_a=t_in / 0.22)
                if not same:
                    head.draw(canvas, 'ZYKL · ' + kick, smooth((t_in - 0.11) / 0.11), None, None)
                return canvas.convert('RGB')
            words_t = t_in - 0.18
            kick_a = 1.0
        done = words_t > 0.08 * len(text.split()) + 0.4
        head.draw(canvas, 'ZYKL · ' + kick, kick_a, text, None if done else words_t)
        return canvas.convert('RGB')

    if stills:
        os.makedirs(os.path.dirname(out) or '.', exist_ok=True)
        for sec in stills:
            p = f'{os.path.splitext(out)[0]}_still_{sec:05.2f}.png'
            frame(min(total - 1, int(sec * FPS))).save(p)
            print(p)
        return
    os.makedirs(os.path.dirname(out), exist_ok=True)
    dur = total / FPS
    wav = os.path.splitext(out)[0] + '.wav'
    if silent:
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'lavfi', '-i', 'anullsrc=r=48000:cl=stereo',
                        '-t', f'{dur:.3f}', wav], check=True)
    else:
        C.mix_audio(touches, dur, wav, shift=INTRO, sting=(n_intro + n + n_hold) / FPS + 0.35)
    tmp = os.path.splitext(out)[0] + '.video.mp4'
    ff = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}',
                           '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-preset', 'slow', '-crf', '18',
                           '-pix_fmt', 'yuv420p', '-movflags', '+faststart', tmp], stdin=subprocess.PIPE)
    for k in range(total):
        ff.stdin.write(frame(k).convert('RGB').tobytes())
        if k % 150 == 0:
            print(f'{k}/{total}', flush=True)
    ff.stdin.close()
    ff.wait()
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', tmp, '-i', wav, '-c:v', 'copy', '-c:a', 'aac', '-b:a', '192k',
                    '-shortest', '-movflags', '+faststart', out], check=True)
    os.remove(tmp)
    os.remove(wav)
    print('DONE', out, f'{dur:.2f}s')


if __name__ == '__main__':
    main()
