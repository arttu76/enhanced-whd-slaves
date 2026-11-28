#!/usr/bin/env python3
"""Generate src/sky_tab.i: the periscope sky and sea gradient for the slave.

The view is 168x92 pixels at screen x 8..175, y 28..119. Rows 0..60 are sky, rows 61..91
are sea. Each row gets two 12-bit colors (COLOR01, COLOR09) and a 4-pixel
dither pattern of pens 1 and 9 that mixes them. The row colors are those of the PC VGA
game (DAY.PAL and NIGHT.PAL entries 16..79, see targets()).

   gen_sky.py [--preview PNG]"""
import sys, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKY_ROWS, SEA_ROWS = 61, 31
W = (3.0, 5.9, 1.1)                 # channel weights of the color error
NOISE = 0.12                        # price of a high-contrast color pair
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

# PC VGA palette entries 16..79 (8-bit RGB) from DAY.PAL and NIGHT.PAL in DISK1.MLB.
PC_RAMP = {
    'day': (
        'bfdfeab5dae5b0dae5b0dae5afd5e0a5d0e0a0d0e0a0d0e09fcfdf9acfdf90cada90cada8fc5da8ac5da85c5d585c5d5'
        '80c0d57fc0d07abfd07abfd070bfcf6fbacf6abacf6abacf65baca60b5ca5fb5c55fb5c55ab0c555b0c550afc050afc0'
        '4fafc04aafbf45aabf45aabf40aabf3fa5ba3aa5ba3aa5ba35a0ba30a0b530a0b530a0b52fa0b02a9fb0259fb0259fb0'
        '209aaf1f9aaf1a9aaa1a9aaa1a9aaa1595a51095a51095a50f90a50f90a00a90a00a90a005909f058f9f008f9f008f9f'),
    'night': (
        '6a7a9565759060759060708f5f6f8f5a6f8f5a6a8a55658a5065855060854f60854f5f804a5a80455a8045557f40507f'
        '40507a3f4f7a3f4f7a3a4a753a457535457035407030406f303f6f2f3f6f2f3a6a2a3a6a2a35652a3565253065253060'
        '202f60202f5f1f2a5f1f2a5f1f255a1a255a1a2055152055151f55151f50151f50101a4f101a4f10154a0f154a0f154a'
        '0f10450f10450a0f400a0f400a0f400a0a3f050a3f050a3f050a3a05053a05053500053500053500003000003000002f'),
}

def pc_entry(kind, n):
    h = PC_RAMP[kind][(n - 16) * 6:(n - 16) * 6 + 6]
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

# PC VGA palette entries 96..143: the blue ramp of the contour imaging display.
# DAY.PAL and NIGHT.PAL have the same values.
PC_BLUE = ('00204a00254f002550002a55002f5a002f5f002f6000356500356a00356f003a70003f7500407a00407f'
           '004580004a80004a85004f8a00508f005590005595005f9a005f9f0060a00060a5006aaa006faf006fb0'
           '0075b5007aba007abf007fbf0080c00085c5008aca0090cf0090d00095d50095da00a0df00a0e000a5e5'
           '00afea00b0ef00b0f000b5f500bffa00c0ff')

def contour_targets():
    """Row colors of the contour imaging display (GAME.EXE 0xbf48, view type 0x10).
    The PC game draws 45 rows, entry 143 at the top and one entry less on each row. Its sea
    bed always covers the rows below. On the Amiga the water can reach the bottom of the
    view, so the ramp goes on to entry 96 and that color fills the other rows."""
    def e(n):
        h = PC_BLUE[(n - 96) * 6:(n - 96) * 6 + 6]
        return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
    return [(True, e(max(96, 143 - r))) for r in range(SKY_ROWS + SEA_ROWS)]

def targets(kind):
    """Row colors as the PC game draws them (GAME.EXE 0xbf48, view type 0x20).
    Sky: entry 79 at the top, one entry less on each row. Sea: entry 62 on the first row,
    one entry more on each second row. The sea uses the sky ramp, not entries 96..143."""
    sky = [pc_entry(kind, 79 - r) for r in range(SKY_ROWS)]
    sea = [pc_entry(kind, 62 + r // 2) for r in range(SEA_ROWS)]
    return [(False, c) for c in sky] + [(True, c) for c in sea]

def rows(kind, dither=True):
    """Per row: (COLOR01, COLOR09, pixels of 16 that get pen 9, target rgb8).
    For kind 'contour' the second pen is pen 5."""
    res = []
    for is_sea, t in (contour_targets() if kind == 'contour' else targets(kind)):
        v = [c / 17.0 for c in t]
        if not dither:
            q = [min(15, int(x + 0.5)) for x in v]
            res.append((q, q, 0 if is_sea else 16, t)); continue
        # Search the two colors and the mix. Each channel of a color is the 12-bit value
        # below or above the target. The cost is the error of the mix plus a small price
        # for the contrast of the pair, which shows as dither noise.
        lo = [min(15, int(x)) for x in v]
        hi = [min(15, l + 1) for l in lo]
        corners = [[(hi if (k >> i) & 1 else lo)[i] for i in range(3)] for k in range(8)]
        best = None
        for a in corners:
            for b in corners:
                for mix in range(0, 9):                    # pixels of 16 that get b
                    if (a == b) != (mix == 0): continue
                    m = [x + (y - x) * mix / 16 for x, y in zip(a, b)]
                    err = sum(wt * (x - y) ** 2 for wt, x, y in zip(W, m, v))
                    contrast = sum(wt * (y - x) ** 2 for wt, x, y in zip(W, a, b))
                    cost = err + NOISE * contrast * mix / 16
                    if best is None or cost < best[0] - 1e-9: best = (cost, a, b, mix)
        _, a, b, mix = best
        if is_sea: res.append((a, b, mix, t))              # pen 1 = a, pen 9 = b
        else:      res.append((b, a, 16 - mix, t))         # pen 9 = a, pen 1 = b
    return res

def w12(c): return (c[0] << 8) | (c[1] << 4) | c[2]

def pattern(row, level, pen='09'):
    return ''.join(pen if BAYER[row & 3][x] < level else '01' for x in range(4))

def emit():
    out = ['; Generated by tools/gen_sky.py. Do not edit.',
           '; Per view row: dc.w COLOR01,COLOR09 ; dc.l four pens (dither pattern of pens 1 and 9)']
    for kind in ('day', 'night'):
        for dither in (True,):
            out.append(f'sky_{kind}_{"dither" if dither else "solid"}:')
            for i, (lo, hi, level, t) in enumerate(rows(kind, dither)):
                out.append(f'\tdc.w\t${w12(lo):03x},${w12(hi):03x}\n\tdc.l\t${pattern(i, level)}')
    out.append('; Contour imaging display. Per view row: dc.w COLOR01,COLOR05 ; dc.l four pens (1 and 5)')
    out.append('ct_dither:')
    for i, (lo, hi, level, t) in enumerate(rows('contour')):
        out.append(f'\tdc.w\t${w12(lo):03x},${w12(hi):03x}\n\tdc.l\t${pattern(i, level, "05")}')
    open(os.path.join(ROOT, 'src/sky_tab.i'), 'w').write('\n'.join(out) + '\n')

def preview(path):
    from PIL import Image
    W = 168
    im = Image.new('RGB', (W * 6 + 50, 92), (170, 170, 170))
    x0 = 0
    for kind in ('day', 'night', 'contour'):
        for dither in (True, False):
            for y, (lo, hi, level, t) in enumerate(rows(kind, dither)):
                for x in range(W):
                    c = hi if BAYER[y & 3][x & 3] < level else lo
                    im.putpixel((x0 + x, y), tuple(v * 17 for v in c))
            x0 += W + 10
    im.resize((im.width * 3, im.height * 3), Image.NEAREST).save(path)

if __name__ == '__main__':
    emit()
    if '--preview' in sys.argv:
        preview(sys.argv[sys.argv.index('--preview') + 1])
