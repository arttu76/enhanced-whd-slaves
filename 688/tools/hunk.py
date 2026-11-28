#!/usr/bin/env python3
"""Load an AmigaDOS hunk executable into a flat image.
   hunk.py EXE OUT.bin [BASE]   hunks are placed one after another from BASE (default 0),
   each aligned to 4, relocations applied. Prints the hunk table."""
import struct, sys

def load(path, base=0):
    d = open(path, 'rb').read()
    p = 0
    def L():
        nonlocal p
        v = struct.unpack_from('>I', d, p)[0]; p += 4; return v
    assert L() == 0x3F3
    assert L() == 0
    n = L(); first = L(); last = L()
    sizes = [L() for _ in range(n)]
    hunks = []
    addr = base
    for s in sizes:
        sz = (s & 0x3FFFFFFF) * 4
        hunks.append({'addr': addr, 'size': sz, 'data': bytearray(sz), 'relocs': [], 'type': None, 'mem': s >> 30})
        addr += sz
    i = 0
    while p < len(d) and i < n:
        t = L() & 0x3FFFFFFF
        h = hunks[i]
        if t in (0x3E9, 0x3EA):
            ln = L() * 4
            h['data'][:ln] = d[p:p+ln]; p += ln
            h['type'] = 'CODE' if t == 0x3E9 else 'DATA'; h['filelen'] = ln
        elif t == 0x3EB:
            h['type'] = 'BSS'; L(); h['filelen'] = 0
        elif t == 0x3EC:
            while True:
                c = L()
                if c == 0: break
                tgt = L()
                for _ in range(c):
                    h['relocs'].append((L(), tgt))
        elif t == 0x3F0:
            while True:
                c = L()
                if c == 0: break
                p += c * 4 + 4
        elif t == 0x3F1:
            p += L() * 4
        elif t == 0x3F2:
            i += 1
        else:
            raise SystemExit(f'unknown hunk {t:x} at {p-4:x}')
    for h in hunks:
        for off, tgt in h['relocs']:
            v = struct.unpack_from('>I', h['data'], off)[0]
            struct.pack_into('>I', h['data'], off, (v + hunks[tgt]['addr']) & 0xFFFFFFFF)
    return hunks

if __name__ == '__main__':
    base = int(sys.argv[3], 0) if len(sys.argv) > 3 else 0
    hunks = load(sys.argv[1], base)
    img = bytearray()
    for i, h in enumerate(hunks):
        print(f"hunk {i} {h['type']} addr {h['addr']:06x} size {h['size']:06x} file {h.get('filelen',0):06x} relocs {len(h['relocs'])} mem {h['mem']}")
        img += h['data']
    open(sys.argv[2], 'wb').write(img)
