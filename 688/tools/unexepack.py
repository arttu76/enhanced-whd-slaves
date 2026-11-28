#!/usr/bin/python3
"""Unpack a Microsoft EXEPACK'd DOS executable into a flat load image.
   unexepack.py EXE OUT.img   also writes OUT.rel (relocation addresses, text) and prints the real entry.
   Segment values in the image are relative to load segment 0."""
import struct, sys
d = open(sys.argv[1], 'rb').read()
h = struct.unpack('<14H', d[:28])
size = (h[2] - 1) * 512 + h[1] if h[1] else h[2] * 512
img = d[h[4] * 16:size]
cs = h[11] * 16
rip, rcs, mem, esize, rsp, rss, dlen, sig = struct.unpack_from('<8H', img, cs)
assert sig == 0x4252, hex(sig)
out = bytearray(dlen * 16)
out[:cs] = img[:cs]
s = cs
while img[s - 1] == 0xff: s -= 1
dst = dlen * 16
while True:
    cmd = img[s - 1]; n = struct.unpack_from('<H', img, s - 3)[0]; s -= 3
    if cmd & 0xfe == 0xb0:
        s -= 1; out[dst - n:dst] = bytes([img[s]]) * n; dst -= n
    elif cmd & 0xfe == 0xb2:
        out[dst - n:dst] = img[s - n:s]; s -= n; dst -= n
    else:
        raise SystemExit(f'bad command {cmd:02x} at {s:x}')
    if cmd & 1: break
p = img.find(b'Packed file is corrupt', cs) + 22
rel = []
for seg in range(16):
    n = struct.unpack_from('<H', img, p)[0]; p += 2
    for i in range(n):
        rel.append(seg * 0x10000 + struct.unpack_from('<H', img, p)[0]); p += 2
open(sys.argv[2], 'wb').write(out)
open(sys.argv[2].rsplit('.', 1)[0] + '.rel', 'w').write('\n'.join(f'{a:05x}' for a in rel) + '\n')
print(f'entry {rcs:04x}:{rip:04x} ss:sp {rss:04x}:{rsp:04x} size {len(out):#x} relocs {len(rel)} src left {s:#x} dst left {dst:#x}')
