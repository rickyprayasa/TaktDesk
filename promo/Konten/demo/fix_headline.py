"""Redraws one chapter's headline in an already composed compose_flat.py video, when the capture frames are gone.

Made for the 1.1 vinyl preview (2026-12-07): its last headline "And back down. 33⅓ RPM." showed Inter's "NO GLYPH"
box for ⅓ (Inter-700.woff2 is a subset). compose_flat.Headline now takes such glyphs from DejaVu Sans Bold; this
script repaints only the headline rows (HEAD_Y - 6 .. + 90) of the frames that show that chapter's headline, with the
same write-in timing as compose_flat.main, then re-encodes the picture (libx264 slow CRF 18, as composed) and copies
the audio untouched. The kicker, the phone and every other frame stay as they were.

usage: /home/tuneeca/Clippers/.venv/bin/python -I fix_headline.py <video.mp4> <clip> <chapter> [out.mp4]
       (out defaults to rewriting the video in place, so hard links to it see the fix)
"""
import os
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import compose_flat as F  # noqa: E402

W, H, FPS = F.W, F.H, F.FPS
Y0, Y1 = F.HEAD_Y - 6, F.HEAD_Y - 6 + 90


def frames(path, crop=None):
    vf = ['-vf', f'crop={W}:{Y1 - Y0}:0:{Y0}'] if crop else []
    h = (Y1 - Y0) if crop else H
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-i', path, *vf, '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'],
                         stdout=subprocess.PIPE)
    size = W * h * 3
    while True:
        b = p.stdout.read(size)
        if len(b) < size:
            break
        yield np.frombuffer(b, np.uint8).reshape(h, W, 3)
    p.wait()


def band(head, text, words_t, bg):
    c = bg.copy()
    if text:
        head.draw(c, None, 0, text, words_t)
    return np.asarray(c.convert('RGB'))[Y0:Y1].astype(np.float32)


def main():
    src, clip, ch = sys.argv[1:4]
    out = sys.argv[4] if len(sys.argv) > 4 else src
    text = F.CLIPS[clip]['chapters'][ch][1]
    n_intro, n_hold, n_x, n_card = (round(x * FPS) for x in (F.INTRO, F.HOLD_END, F.XFADE, F.CARD))
    bands = np.stack(list(frames(src, crop=True)))  # uint8, ~230 MB for 26 s
    total = len(bands)
    n = total - n_intro - n_hold - n_x - n_card
    blend0 = n_intro + n + n_hold  # first frame of the crossfade into the end card
    bg = F.background().convert('RGBA')
    fixed = F.Headline()
    old = F.Headline()
    old.font_for = lambda c: old.fh  # the headline as it was composed (Inter only), to find where it starts
    done_t = 0.08 * len(text.split()) + 0.4

    # the chapter's first output frame s: its words write in from s + 0.18 s; match a few write-in frames
    probe = [9, 12, 16, 24]
    refs = {j: band(old, text, j / FPS - 0.18, bg) for j in probe}
    best = None
    for s in range(n_intro, blend0 - max(probe)):
        err = sum(np.abs(bands[s + j].astype(np.float32) - refs[j]).mean() for j in probe)
        if best is None or err < best[0]:
            best = (err, s)
    err, s = best
    print(f'{clip} {ch}: "{text}" starts at frame {s} ({s / FPS:.2f} s), match error {err:.2f}; {total} frames')
    if err > 12:
        sys.exit('no confident match; nothing written')

    full = band(fixed, text, None, bg)
    card = bands[-1].astype(np.float32)

    def new_band(k):
        if k >= blend0:
            p = (k - blend0) / max(1, n_x)
            return None if p >= 1 else full * (1 - F.smooth(p)) + card * F.smooth(p)
        t_in = (min(k, n_intro + n - 1) - s) / FPS
        if t_in < 0.22:
            return None  # the previous headline is still fading out
        words_t = t_in - 0.18
        return full if words_t > done_t else band(fixed, text, words_t, bg)

    tmp = out + '.fix.video.mp4'
    enc = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}',
                            '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-preset', 'slow', '-crf', '18',
                            '-pix_fmt', 'yuv420p', '-movflags', '+faststart', tmp], stdin=subprocess.PIPE)
    changed = 0
    for k, fr in enumerate(frames(src)):
        nb = new_band(k) if k >= s else None
        if nb is not None:
            fr = fr.copy()
            fr[Y0:Y1] = np.clip(nb + 0.5, 0, 255).astype(np.uint8)
            changed += 1
        enc.stdin.write(fr.tobytes())
    enc.stdin.close()
    enc.wait()
    tmp2 = out + '.fix.mp4'
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', tmp, '-i', src, '-map', '0:v', '-map', '1:a', '-c', 'copy',
                    '-movflags', '+faststart', tmp2], check=True)
    os.remove(tmp)
    if out == src:
        shutil.copyfile(tmp2, src)  # in place: keeps the inode, so hard links follow
        os.remove(tmp2)
    else:
        os.replace(tmp2, out)
    print(f'{changed} frames repainted -> {out}')


if __name__ == '__main__':
    main()
