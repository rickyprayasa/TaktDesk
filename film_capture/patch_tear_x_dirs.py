"""Runs patch_tear_x over whole frame folders (content clips, the film's screen captures), in place.

Before a frame is rewritten, the small area around each box is saved to <backup>/<folder>/<frame>_<y>_<x>.png, so
the change can be undone without keeping full copies of thousands of frames.

usage: /home/tuneeca/Clippers/.venv/bin/python -I film_capture/patch_tear_x_dirs.py <backup dir> <frame dir> [...]
"""
import json
import os
import sys
import time

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import patch_tear_x as p  # noqa: E402


def main():
    backup, dirs = sys.argv[1], sys.argv[2:]
    for d in dirs:
        d = d.rstrip('/')
        name = os.path.basename(d)
        frames = sorted(f for f in os.listdir(d) if f.endswith('.png'))
        bdir = os.path.join(backup, name)
        t0, n_frames, n_boxes, log = time.time(), 0, 0, {}
        for f in frames:
            path = os.path.join(d, f)
            im = Image.open(path)
            boxes = p.tofu_boxes(np.asarray(im.convert('RGB')).astype(np.float32).mean(axis=2))
            if not boxes:
                continue
            os.makedirs(bdir, exist_ok=True)
            for y, x, h, w in boxes:
                m = 2 * h
                im.crop((x - m, y - m, x + w + m, y + h + m)).save(os.path.join(bdir, f'{f[:-4]}_{y}_{x}.png'))
            p.patch(path)
            log[f] = boxes
            n_frames += 1
            n_boxes += len(boxes)
        if log:
            with open(os.path.join(bdir, 'boxes.json'), 'w') as fh:
                json.dump(log, fh)
        print(f'{name}: {n_frames}/{len(frames)} frames patched, {n_boxes} boxes, {time.time() - t0:.0f} s', flush=True)


if __name__ == '__main__':
    main()
