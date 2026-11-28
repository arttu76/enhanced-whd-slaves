#!/usr/bin/env python3
"""Views into work/re/688.dis (flat image offsets = hunk-0 offsets for code).
   688.dis is an objdump-style disassembly of the flat image that hunk.py writes. The
   repository has no tool that writes it. Run disv.py in the 688/ directory.
   disv.py r START END        lines in [START,END)
   disv.py funcs START END    link.w addresses in range, with callers count
   disv.py xref ADDR          lines that reference ADDR (hex)"""
import sys, re
L = open('work/re/688.dis').read().split('\n')
def addr(l):
    m = re.match(r'\s*([0-9a-f]+):\t', l)
    return int(m.group(1), 16) if m else None
cmd = sys.argv[1]
if cmd == 'r':
    a, b = int(sys.argv[2], 16), int(sys.argv[3], 16)
    for l in L:
        x = addr(l)
        if x is not None and a <= x < b:
            print(l.split('\t', 2)[0] + '\t' + l.split('\t')[-1])
elif cmd == 'funcs':
    a, b = int(sys.argv[2], 16), int(sys.argv[3], 16)
    txt = '\n'.join(L)
    for l in L:
        x = addr(l)
        if x is not None and a <= x < b and 'link.w' in l:
            n = len(re.findall(r'(?:jsr|bsr\S*|pea|jmp) 0x%x\b' % x, txt))
            print(f'{x:6x} calls {n}  {l.split(chr(9))[-1]}')
elif cmd == 'xref':
    pat = re.compile(r'0x%s\b' % sys.argv[2].lower().replace('0x', ''))
    for l in L:
        if pat.search(l):
            print(l.split('\t', 2)[0] + '\t' + l.split('\t')[-1])
