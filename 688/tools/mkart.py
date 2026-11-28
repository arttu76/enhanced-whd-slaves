#!/usr/bin/env python3
"""Convert the PC VGA pictures of 688 Attack Sub to 32-color Amiga pictures for the slave.

   mkart.py DOSDIR OUTDIR [--preview DIR]

DOSDIR holds the files of the PC version (TITLE.PAK, TITLE.PAL, 688.PAK, 688.PAL, ALFA.PAK,
ALFA.PAL). OUTDIR is art/ for the build, or the data drawer of an installed game. The
tool writes:
   Title.p32       title picture, 32 colors
   LosAngeles.p32  688 control room: the 16 colors of the game plus 16 new colors
   Alfa.p32        Alfa control room: the same
A .p32 file is five 320x200 bitplanes (8000 bytes each), then 32 big-endian color words."""
import sys, os
import numpy as np
from PIL import Image

# The first 16 colors of the Amiga game (data hunk offset $157f8). Menus, dialogs and the
# pointer use them, so the control rooms keep them.
BASE16 = [0x000, 0x22a, 0x182, 0x6b9, 0x932, 0xb00, 0xa40, 0xaaa,
          0x555, 0x55d, 0x5d5, 0x5fd, 0xd76, 0xf44, 0xfc5, 0xfff]
# pens 0..15 of the PC VGA palettes (the EGA colors). The control rooms use them so the
# picture and the dialogs over it have the PC colors.
EGA16 = [0x000, 0x00a, 0x0a0, 0x0aa, 0xa00, 0xa0a, 0xa50, 0xaaa,
         0x555, 0x55f, 0x5f5, 0x5ff, 0xf55, 0xf5f, 0xff5, 0xfff]
WEIGHT = np.array([3.0, 5.9, 1.1]) ** 0.5      # luma-like channel weights for distances

def rgb12(c): return np.array([(c >> 8) & 15, (c >> 4) & 15, c & 15], float) * 17.0
def to12(v):
    q = np.clip(np.rint(np.asarray(v) / 17.0), 0, 15).astype(int)
    return (int(q[0]) << 8) | (int(q[1]) << 4) | int(q[2])

def load(dosdir, name):
    pak = np.frombuffer(open(os.path.join(dosdir, name + '.PAK'), 'rb').read(), np.uint8)
    pal = np.frombuffer(open(os.path.join(dosdir, name + '.PAL'), 'rb').read(), np.uint8).reshape(256, 3)
    assert pak.size == 64000, name + '.PAK must be 64000 bytes'
    return pal[pak].reshape(200, 320, 3).astype(float)

def choose_palette(img, fixed, n_free, iters=40):
    """k-means in 12-bit color space. `fixed` colors stay; n_free colors are fitted."""
    # cluster the colors as the Amiga can show them (12 bit), so a center can reach each one
    px = np.clip(np.rint(img.reshape(-1, 3) / 17.0), 0, 15) * 17.0
    cols, counts = np.unique(px, axis=0, return_counts=True)
    w = counts.astype(float)
    centers = [rgb12(c) for c in fixed]
    # start: farthest-point seeding from the fixed colors, weighted by pixel count
    def dist_to(cs):
        d = np.full(len(cols), 1e18)
        for c in cs:
            d = np.minimum(d, (((cols - c) * WEIGHT) ** 2).sum(1))
        return d
    free = []
    for _ in range(n_free):
        d = dist_to(centers + free) * np.sqrt(w)
        free.append(rgb12(to12(cols[int(np.argmax(d))])))
    for _ in range(iters):
        allc = np.array(centers + free)
        d = (((cols[:, None, :] - allc[None, :, :]) * WEIGHT) ** 2).sum(2)
        a = d.argmin(1)
        moved = False
        for k in range(n_free):
            m = a == len(centers) + k
            if m.any():
                c = rgb12(to12((cols[m] * w[m, None]).sum(0) / w[m].sum()))
            else:   # dead center: move it to the worst-served color
                c = rgb12(to12(cols[int(np.argmax(d.min(1) * np.sqrt(w)))]))
            if (c != free[k]).any(): moved = True
            free[k] = c
        # two centers on the same 12-bit color waste a pen: move one to the worst-served color
        seen = {to12(c) for c in centers}
        for k in range(n_free):
            if to12(free[k]) in seen:
                d = dist_to(centers + free) * np.sqrt(w)
                free[k] = rgb12(to12(cols[int(np.argmax(d))])); moved = True
            seen.add(to12(free[k]))
        if not moved: break
    return [to12(c) for c in centers + free]

def dither(img, palette, strength):
    """Serpentine Floyd-Steinberg to the palette. Returns pen indexes."""
    pal = np.array([rgb12(c) for c in palette])
    h, w, _ = img.shape
    buf = img.copy()
    out = np.zeros((h, w), np.uint8)
    for y in range(h):
        xs = range(w) if y % 2 == 0 else range(w - 1, -1, -1)
        dx = 1 if y % 2 == 0 else -1
        for x in xs:
            v = np.clip(buf[y, x], 0, 255)
            k = int(((((pal - v) * WEIGHT) ** 2).sum(1)).argmin())
            out[y, x] = k
            e = (v - pal[k]) * strength
            if 0 <= x + dx < w: buf[y, x + dx] += e * 7 / 16
            if y + 1 < h:
                if 0 <= x - dx < w: buf[y + 1, x - dx] += e * 3 / 16
                buf[y + 1, x] += e * 5 / 16
                if 0 <= x + dx < w: buf[y + 1, x + dx] += e * 1 / 16
    return out

def planar(pens, depth=5):
    h, w = pens.shape
    data = b''
    for p in range(depth):
        bits = ((pens >> p) & 1).astype(np.uint8)
        data += np.packbits(bits, axis=1).tobytes()
    return data

def write(path, pens, palette):
    body = planar(pens) + b''.join(int(c).to_bytes(2, 'big') for c in palette)
    assert len(body) == 40064
    open(path, 'wb').write(body)

def preview(pens, palette):
    pal = np.array([rgb12(c) for c in palette]).astype(np.uint8)
    return Image.fromarray(pal[pens], 'RGB')

def convert(dosdir, outdir, prevdir=None):
    os.makedirs(outdir, exist_ok=True)
    jobs = [('TITLE', 'Title.p32', [0x000], 31, 0.85),
            ('688', 'LosAngeles.p32', EGA16, 16, 0.6),
            ('ALFA', 'Alfa.p32', EGA16, 16, 0.6)]
    for src, dst, fixed, n_free, strength in jobs:
        img = load(dosdir, src)
        pal = choose_palette(img, fixed, n_free)
        pens = dither(img, pal, strength)
        write(os.path.join(outdir, dst), pens, pal)
        err = np.abs(np.array([rgb12(c) for c in pal])[pens] - img).mean()
        print(f'{dst}: {len(set(pens.flatten()))} pens used, mean error {err:.1f}/255')
        if prevdir:
            os.makedirs(prevdir, exist_ok=True)
            a = Image.fromarray(img.astype(np.uint8), 'RGB'); b = preview(pens, pal)
            s = Image.new('RGB', (640, 200)); s.paste(a, (0, 0)); s.paste(b, (320, 0))
            s.resize((1280, 400), Image.NEAREST).save(os.path.join(prevdir, dst + '.png'))

if __name__ == '__main__':
    a = sys.argv[1:]
    prev = None
    if '--preview' in a:
        i = a.index('--preview'); prev = a[i + 1]; del a[i:i + 2]
    if len(a) != 2:
        sys.exit(__doc__)
    convert(a[0], a[1], prev)
