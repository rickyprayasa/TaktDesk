#!/usr/bin/env python3
"""The 1.1 UI teaser: cuts the best moments of the four preview captures into one clip that compose_flat.py renders
like any other (frames are hard links, so it costs no disk).

usage: make_teaser.py            -> ~/.cache/zykl-film/content/prev_teaser (frames + touches.json)
       compose_flat.py prev_teaser --out ...
Segments are capture seconds of film_capture/content_clips_test.dart 'content prev_*' (timings from --cues).
The app sounds come along: every sound event inside a segment stays on its frame, and a soundscape that was already
playing when a segment starts is restarted on its first frame and stopped on its last.
"""
import json, os, shutil

CACHE = os.path.expanduser('~/.cache/zykl-film/content')
OUT = os.path.join(CACHE, 'prev_teaser')
FPS = 30

# (clip, from s, to s, phone scale, kicker, headline)
SEGMENTS = [
    ('prev_dial', 0.0, 4.9, 1.3, 'VERSION 1.1', 'Look closer. It all moves.'),
    ('prev_dial', 10.5, 13.5, 1.45, 'CHRONO DIAL', 'Pull the crown. Wind it.'),
    ('prev_dispenser', 10.2, 12.6, 1.38, 'THERMAL DISPENSER', 'Double tap. Stamped DONE.'),
    ('prev_dispenser', 13.4, 15.5, 1.38, 'THERMAL DISPENSER', 'Tear it off the roll.'),
    ('prev_vinyl', 5.9, 8.4, 1.45, 'VINYL SOUNDSCAPES', 'Drop the needle.'),
    ('prev_desk', 8.9, 11.9, 1.0, 'FOCUS ANALYTICS', 'A year, one square a day.'),
    ('prev_desk', 19.6, 23.1, 1.12, 'MONASTIC LOCKDOWN', 'Want out? Hold for five.'),
    ('prev_desk', 23.7, 26.0, 1.3, 'DARK OR LIGHT', 'One switch. A new finish.'),
    ('prev_dial', 20.75, 24.6, 1.35, 'CHRONO DIAL', 'When it rings, rest.'),
]


def frames_of(seg):
    _, a, b, *_ = seg
    return round(a * FPS), round(b * FPS)  # capture frame indices [i0, i1) (0-based)


def clip_config():
    """chapters + shots for compose_flat.CLIPS (shots in teaser seconds)."""
    chapters, shots, t = {}, [], 0
    for k, seg in enumerate(SEGMENTS):
        i0, i1 = frames_of(seg)
        n = i1 - i0
        key = f'{k + 1:02d}'
        chapters[key] = (seg[4], seg[5])
        start = t / FPS
        shots.append((start + (0.3 if k else 0.0), (t + n) / FPS if k < len(SEGMENTS) - 1 else None, seg[3]))
        t += n
    return dict(chapters=chapters, shots=shots)


def main():
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    os.makedirs(OUT)
    touches, f = [], 0
    for k, seg in enumerate(SEGMENTS):
        clip = seg[0]
        src = os.path.join(CACHE, clip)
        meta = json.load(open(os.path.join(src, 'touches.json')))['touches']
        i0, i1 = frames_of(seg)
        i1 = min(i1, len(meta))
        # the soundscape playing at the cut, if any
        amb = None
        for t in meta[:i0]:
            for e in t.get('sfx', []):
                if e.startswith('ambient:'):
                    amb = None if e == 'ambient:stop' else e
        key = f'{k + 1:02d}'
        for i in range(i0, i1):
            f += 1
            os.link(os.path.join(src, f'{i + 1:04d}.png'), os.path.join(OUT, f'{f:04d}.png'))
            t = dict(meta[i])
            t['f'] = f
            t['ch'] = f'{key}|{seg[4]}|{seg[5]}'
            sfx = list(t.get('sfx', []))
            for e in sfx:
                if e.startswith('ambient:'):
                    amb = None if e == 'ambient:stop' else e
            if i == i0 and amb and amb not in sfx:
                sfx.insert(0, amb)
            if i == i1 - 1 and amb:
                sfx.append('ambient:stop')
            if sfx:
                t['sfx'] = sfx
            else:
                t.pop('sfx', None)
            touches.append(t)
    json.dump(dict(fps=FPS, frames=f, touches=touches), open(os.path.join(OUT, 'touches.json'), 'w'))
    print(f'prev_teaser: {f} frames ({f / FPS:.1f} s) ->', OUT)


if __name__ == '__main__':
    main()
