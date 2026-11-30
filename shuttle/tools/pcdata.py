#!/usr/bin/env python3
"""Take the Earth model and the ground maps of the DOS version of Shuttle for the slave.

    shuttle/tools/pcdata.py

Reads originals/RESOURCE/_INDEX and the archive files beside it (from the DOS version of
the game). Writes the packed data of three resources to pc/, and pc/pc.i with their
lengths. The slave includes these files. The data stays packed: the Amiga game unpacks it
with its own routines, which are the same as in the DOS version.
"""
import os, struct, sys
from pathlib import Path

GAME = Path(__file__).resolve().parents[1]
SRC = GAME / 'originals' / 'RESOURCE'
OUT = GAME / 'pc'
# (type, name in the DOS index, label in the slave)
WANT = [('plan', os.environ.get('EARTH', 'earth1'), 'EARTH'), ('mppr', 'ksc', 'KSC'), ('mppr', 'vand', 'VAND')]


def find(directory, name):
    for p in directory.iterdir():
        if p.name.lower() == name.lower():
            return p
    sys.exit(f'pcdata: no {name} in {directory}. Copy the directory RESOURCE of the DOS version to shuttle/originals/.')


def main():
    if not SRC.is_dir():
        sys.exit(f'pcdata: no {SRC}. Copy the directory RESOURCE of the DOS version to shuttle/originals/.')
    index = find(SRC, '_INDEX').read_bytes()
    if index[:4] != b'Indx':
        sys.exit('pcdata: _INDEX is not an index file of the game')
    table, = struct.unpack('<I', index[8:12])
    archives, = struct.unpack('<H', index[12:14])
    names = [index[16 + 80 * i:96 + 80 * i].split(b'\0')[0].decode() for i in range(archives)]
    count, = struct.unpack('<H', index[table:table + 2])
    entries = {}
    for i in range(count):
        e = index[table + 4 + 26 * i:table + 30 + 26 * i]
        archive, packing, offset, packed, unpacked = struct.unpack('<BBIII', e[12:26])
        entries[(e[:4].decode('latin1'), e[4:12].decode('latin1').rstrip())] = (archive, packing, offset, packed, unpacked)
    OUT.mkdir(exist_ok=True)
    lines = ['; made by tools/pcdata.py from the DOS version of the game']
    for typ, name, label in WANT:
        if (typ, name) not in entries:
            sys.exit(f'pcdata: the index has no {typ} {name}')
        archive, packing, offset, packed, unpacked = entries[(typ, name)]
        if max(packed, unpacked) > 0xffff:
            sys.exit(f'pcdata: {typ} {name} is too long for the Amiga index')
        data = find(SRC, names[archive - 1]).read_bytes()[offset:offset + packed]
        if len(data) != packed:
            sys.exit(f'pcdata: {names[archive - 1]} is too short')
        (OUT / f"{label.lower()}.bin").write_bytes(data)
        lines += [f'PC_{label}_PACKING\t= {packing}', f'PC_{label}_PACKED\t= {packed}', f'PC_{label}_UNPACKED\t= {unpacked}']
        print(f"pc/{label.lower()}.bin ({typ} {name}): {packed} bytes, {unpacked} unpacked, packing {packing}")
    (OUT / 'pc.i').write_text('\n'.join(lines) + '\n')


if __name__ == '__main__':
    main()
