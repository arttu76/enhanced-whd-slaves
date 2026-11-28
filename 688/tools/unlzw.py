#!/usr/bin/python3
"""Decode a .LZW file of the PC 688 Attack Sub. unlzw.py IN OUT
   Header: u16le number of codes, u16le unpacked size, then the first byte as it is.
   After that: LZW codes, low bit first, 9 to 12 bits, no clear code. The first free
   code is 256. When the table is full (4096 codes), `reset` selects what happens."""
import struct, sys

def decode(d, reset=True):
    n, size = struct.unpack_from('<HH', d, 0)
    data = d[5:]
    out = bytearray(d[4:5]); prev = bytes(d[4:5])
    table = {}; nxt = 256; width = 9; pos = 0
    while len(out) < size and pos + width <= len(data) * 8:
        v = int.from_bytes(data[pos >> 3:(pos >> 3) + 3], 'little')
        c = (v >> (pos & 7)) & ((1 << width) - 1); pos += width
        if c < 256: e = bytes([c])
        elif c in table: e = table[c]
        elif c == nxt: e = prev + prev[:1]
        else: raise ValueError(f'bad code {c} at byte {len(out)} (next {nxt}, width {width})')
        out += e
        if nxt < 4096:
            table[nxt] = prev + e[:1]; nxt += 1
            if nxt >= (1 << width) and width < 12: width += 1
        if nxt == 4096 and reset:
            table = {}; nxt = 256; width = 9
        prev = e
    return bytes(out[:size])

if __name__ == '__main__':
    o = decode(open(sys.argv[1], 'rb').read())
    open(sys.argv[2], 'wb').write(o); print(len(o))
