#!/usr/bin/env python3
"""688 Attack Sub .MLB library: list, extract, build.
   mlb.py list LIB | mlb.py extract LIB DIR | mlb.py build LIST DIR OUT
   Layout: u16le count, u16le 6, then count * (u32le offset, u32le size, 13-byte name)."""
import struct, sys, os

def read(path):
    d = open(path, 'rb').read()
    n, x = struct.unpack_from('<HH', d, 0)
    out = []
    for i in range(n):
        off, size = struct.unpack_from('<II', d, 4 + i * 21)
        raw = d[12 + i * 21: 25 + i * 21]
        name = raw.split(b'\0')[0].decode('latin1')
        out.append((name, off, size, raw))
    return d, x, out

def build(entries, path, x=6):
    """entries: list of (name, bytes, rawname or None)."""
    n = len(entries)
    off = 4 + n * 21
    head = struct.pack('<HH', n, x); body = b''
    for name, data, raw in entries:
        if raw is None:
            raw = name.encode('latin1') + b'\0'
            raw = raw.ljust(13, b'\0')
        head += struct.pack('<II', off + len(body), len(data)) + raw
        body += data
    open(path, 'wb').write(head + body)

if __name__ == '__main__':
    cmd = sys.argv[1]
    d, x, ents = read(sys.argv[2])
    if cmd == 'list':
        for name, off, size, raw in ents:
            print(f'{name:14s} {off:7d} {size:6d}')
    elif cmd == 'extract':
        os.makedirs(sys.argv[3], exist_ok=True)
        for name, off, size, raw in ents:
            open(os.path.join(sys.argv[3], name), 'wb').write(d[off:off + size])
