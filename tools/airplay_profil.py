#!/usr/bin/env python3
"""Schreibt MHI2-Adressen und 16-Byte-Vorlagen aus libairplay.so (nur lesend).
Aufruf: python3 -I airplay_profil.py REPO LIBAIRPLAY"""
import ast, struct, sys, hashlib
repo, lib = sys.argv[1:3]
tree = ast.parse(open(repo + '/deploy/binpatch/wireless_install.py', encoding='utf-8').read())
C = {n.targets[0].id: ast.literal_eval(n.value) for n in tree.body if isinstance(n, ast.Assign)
     and getattr(n.targets[0], 'id', '').startswith('AIRPLAY_210')}
d = open(lib, 'rb').read()
shoff, = struct.unpack_from('<I', d, 32); shnum, = struct.unpack_from('<H', d, 48)
S = [struct.unpack_from('<10I', d, shoff + i*40) for i in range(shnum)]
ex = {}
for s in S:
    if s[1] == 11:
        for o in range(s[4], s[4]+s[5], 16):
            n, v, _, info, _, ndx = struct.unpack_from('<IIIBBH', d, o)
            p = S[s[6]][4] + n
            if v and ndx and info & 15 == 2:
                ex[d[p:d.index(b'\0', p)].decode('latin1')] = v
def hits(b):
    out, at = [], d.find(b)
    while at >= 0:
        if not at & 3: out.append(at)
        at = d.find(b, at+1)
    return out
print('sha256=' + hashlib.sha256(d).hexdigest())
for ref, name, hx in C['AIRPLAY_210_FUNCS']:
    if name:
        a = ex[name]
    else:
        h = hits(bytes.fromhex(hx)); a = h[0] if len(h) == 1 else None
    if a is None:
        print(f'0x{ref:x} -> fehlt (_ScreenSetup: in SessionSetup eingebaut, SetSecurityInfo-Aufruf 0x23324)')
    else:
        print(f'0x{ref:x} -> 0x{a:x} {d[a:a+16].hex()} eindeutig={len(hits(d[a:a+16]))==1} {name or "intern"}')
pre = bytes.fromhex(C['AIRPLAY_210_SRCVERS_PRE']); post = bytes.fromhex(C['AIRPLAY_210_SRCVERS_POST'])
s = [h+len(pre)+4 for h in hits(pre) if d[h+len(pre)+3] == 0xeb and d[h+len(pre)+4:h+len(pre)+4+len(post)] == post]
print('callsite_srcvers', [hex(x) for x in s])
