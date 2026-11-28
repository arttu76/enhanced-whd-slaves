#!/usr/bin/python3
"""List the radio code questions and answers from PASSWORD.CLS. pwd688.py FILE [WORDS]"""
import re, sys
d = open(sys.argv[1], 'rb').read()
for m in re.finditer(rb"\x1d\x00([^\x00]+)\x00(?:\x1d\x00[^\x00]+\x00)?\x0b\x00\x00(.)\x0b\x00\x01(.)\x0b\x00\x02(.)", d):
    q = m.group(1).decode('latin1')
    if all(w.upper() in q for w in sys.argv[2:]):
        print((m.group(2) + m.group(3) + m.group(4)).decode(), q)
