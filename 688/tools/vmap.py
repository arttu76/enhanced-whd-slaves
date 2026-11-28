#!/usr/bin/env python3
"""Map hunk offsets of the 141368-byte executable to the 141312-byte executable.
   vmap.py EXE_V2 EXE_SPS93 [offset ...]   prints the hunk tables and the aligned blocks,
   then the mapped offsets (hex, flat as in src/gfx688.s). It also writes the blocks to
   work/re/vmap.json (work/ is the ignored directory for unpacked inputs)."""
import sys, os, difflib, struct, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hunk

def words(h):
    d = bytearray(h['data'])
    for r in h['relocs']:
        off = r if isinstance(r, int) else r[0]
        d[off:off + 4] = b'\xff\xff\xff\xfe'
    return [bytes(d[i:i + 2]) for i in range(0, len(d), 2)]

a = hunk.load(sys.argv[1]); b = hunk.load(sys.argv[2])
for n, hs in (('v2', a), ('sps93', b)):
    print(n, [(h['type'], hex(h['addr']), hex(h['size']), len(h['relocs'])) for h in hs])
maps = []
for ha, hb in zip(a, b):
    if ha['type'] != 'CODE':
        # Data: the content match is not reliable (a long tail of zeros), and the shift
        # is not the same everywhere (-56 at both ends of the data hunk, -58 in a part of
        # the middle). The fallback block below is only right for a part of the hunk:
        # a data offset is mapped through the code that references it (see dataref).
        assert ha['size'] == hb['size']
        maps.append((ha['addr'], hb['addr'], ha['size']))
        print(ha['type'], f"fallback: same hunk offsets, delta {hb['addr'] - ha['addr']:+d}")
        continue
    sm = difflib.SequenceMatcher(None, words(ha), words(hb), autojunk=False)
    blocks = [(ha['addr'] + 2 * x, hb['addr'] + 2 * y, 2 * n) for x, y, n in sm.get_matching_blocks() if n]
    maps += blocks
    print(ha['type'], 'blocks:', len(blocks))
    for x, y, n in blocks:
        if n >= 64: print(f'  {x:#7x} -> {y:#7x} len {n:#x} delta {y - x:+d}')
RE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../work/re')
os.makedirs(RE, exist_ok=True)
json.dump({'data0': b[1]['addr'], 'blocks': maps}, open(os.path.join(RE, 'vmap.json'), 'w'))
def flat(hs):
    out = bytearray()
    for h in hs: out += h['data']
    return bytes(out)
FA, FB = flat(a), flat(b)
def code_map(o):
    hit = [(x, y, n) for x, y, n in maps if x <= o < x + n and x < a[0]['size']]
    return hit[0][1] + o - hit[0][0] if hit else None
def dataref(o):
    """Values that the second version has where the first one references data offset o."""
    vals = {}
    for off, tgt in a[0]['relocs']:
        if struct.unpack_from('>I', FA, off)[0] == o:
            y = code_map(off)
            if y is not None:
                v = struct.unpack_from('>I', FB, y)[0]; vals[v] = vals.get(v, 0) + 1
    return vals
for o in sys.argv[3:]:
    o = int(o, 16)
    if o >= a[0]['size']:
        v = dataref(o)
        print(f'{o:#x} ->', ', '.join(f'{k:#x} ({c} references)' for k, c in v.items()) or 'no code reference')
        continue
    y = code_map(o)
    print(f'{o:#x} ->', f'{y:#x}' if y is not None else 'NOT MATCHED')
