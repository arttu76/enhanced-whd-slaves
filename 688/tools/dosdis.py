#!/usr/bin/python3
"""Disassemble a DOS MZ executable (16-bit) linearly.
   dosdis.py EXE OUT.dis   writes OUT.dis and OUT.img (load image, relocated to segment 0)."""
import struct, sys
from capstone import Cs, CS_ARCH_X86, CS_MODE_16

def load(path, base=0):
    d = open(path, 'rb').read()
    h = struct.unpack('<14H', d[:28])
    size = (h[2] - 1) * 512 + h[1] if h[1] else h[2] * 512
    hdr = h[4] * 16
    img = bytearray(d[hdr:size])
    rel = []
    for i in range(h[3]):
        o, s = struct.unpack_from('<HH', d, h[12] + i * 4)
        a = s * 16 + o
        v = struct.unpack_from('<H', img, a)[0]
        struct.pack_into('<H', img, a, (v + base) & 0xffff)
        rel.append(a)
    return img, dict(cs=h[11], ip=h[10], ss=h[7], sp=h[8], rel=rel)

if __name__ == '__main__':
    if sys.argv[1].endswith('.img'):          # flat image from unexepack.py
        img, info = open(sys.argv[1], 'rb').read(), dict(cs=0, ip=0, ss=0, rel=[])
    else:
        img, info = load(sys.argv[1])
        open(sys.argv[2].rsplit('.', 1)[0] + '.img', 'wb').write(img)
    md = Cs(CS_ARCH_X86, CS_MODE_16)
    out = open(sys.argv[2], 'w')
    out.write(f'; entry {info["cs"]:04x}:{info["ip"]:04x} ss {info["ss"]:04x} relocs {len(info["rel"])}\n')
    end = int(sys.argv[3], 0) if len(sys.argv) > 3 else len(img)
    a = 0
    while a < end:
        n = 0
        for ins in md.disasm(bytes(img[a:a + 4096]), a):
            if ins.address + ins.size > a + 4080: break
            out.write(f'{ins.address:05x}  {ins.bytes.hex():16s} {ins.mnemonic} {ins.op_str}\n')
            n = ins.address + ins.size
        if n == 0 or n <= a:
            out.write(f'{a:05x}  {img[a]:02x}               db\n'); n = a + 1
        a = n
