#!/usr/bin/env python3
"""Nur lesend: vergleicht libairplay.so mit Lukas 16-Byte-Vorlagen (AirPlay 210.81).

Aufruf: python3 -I airplay_vergleich.py REPO_mib2q LIBAIRPLAY.so
Braucht capstone. Aus dem Repo wird nur die Pruefliste als Text gelesen, kein Code ausgefuehrt.
"""
import ast, struct, sys
from capstone import Cs, CS_ARCH_ARM, CS_MODE_ARM

repo, lib = sys.argv[1:3]
src = open(repo + '/deploy/binpatch/wireless_install.py', encoding='utf-8').read()
FUNCS = next(ast.literal_eval(n.value) for n in ast.parse(src).body
             if isinstance(n, ast.Assign) and getattr(n.targets[0], 'id', '') == 'AIRPLAY_210_FUNCS')
d = open(lib, 'rb').read()
md = Cs(CS_ARCH_ARM, CS_MODE_ARM)

shoff, = struct.unpack_from('<I', d, 32)
shnum, = struct.unpack_from('<H', d, 48)
S = [struct.unpack_from('<10I', d, shoff + i * 40) for i in range(shnum)]

def name_at(strsec, off):
    start = S[strsec][4] + off
    return d[start:d.index(b'\0', start)].decode('latin1')

exports, sizes, symnames = {}, {}, []
for s in S:
    if s[1] == 11:  # .dynsym
        for off in range(s[4], s[4] + s[5], 16):
            n, val, size, info, _, ndx = struct.unpack_from('<IIIBBH', d, off)
            nm = name_at(s[6], n)
            symnames.append(nm)
            if val and ndx and info & 15 == 2:
                exports[nm], sizes[nm] = val, size

def ins(addr, n=4):
    out = []
    for i in range(n):
        w = d[addr + 4*i:addr + 4*i + 4]
        x = next(md.disasm(w, addr + 4*i), None)
        out.append((w, f'{x.mnemonic} {x.op_str}' if x else '.word ' + w.hex()))
    return out

# PLT-Eintraege auf Symbolnamen abbilden (add ip,pc / add ip,ip / ldr pc,[ip]!)
got = {}
for s in S:
    if s[1] == 9:  # SHT_REL
        for off in range(s[4], s[4] + s[5], 8):
            where, info = struct.unpack_from('<II', d, off)
            if info & 255 == 22:  # R_ARM_JUMP_SLOT
                got[where] = symnames[info >> 8]

def imm(w):
    v, r = w & 255, ((w >> 8) & 15) * 2
    return ((v >> r) | (v << (32 - r))) & 0xffffffff

plt = {}
text_end = max(exports[k] + sizes[k] for k in exports)
for a in range(0, len(d) - 12, 4):
    w0, w1, w2 = struct.unpack_from('<3I', d, a)
    if w0 & 0xfffff000 == 0xe28fc000 and w1 & 0xfffff000 == 0xe28cc000 and w2 & 0xfffff000 == 0xe5bcf000:
        slot = a + 8 + imm(w0) + imm(w1) + (w2 & 0xfff)
        if slot in got:
            plt[a] = got[slot]

def calls(start, size):
    for a in range(start, start + size, 4):
        w, = struct.unpack_from('<I', d, a)
        if w >> 24 == 0xeb:
            off = w & 0xffffff
            if off & 0x800000:
                off -= 1 << 24
            t = (a + 8 + 4*off) & 0xffffffff
            yield a, t, plt.get(t)

same, diff = 0, []
for ref, name, hexb in FUNCS:
    ref_b = bytes.fromhex(hexb)
    if name:
        a = exports.get(name)
    else:
        hits, at = [], d.find(ref_b)
        while at >= 0:
            if not at & 3:
                hits.append(at)
            at = d.find(ref_b, at + 1)
        a = hits[0] if len(hits) == 1 else None
    if a is not None and d[a:a+16] == ref_b:
        same += 1
        continue
    diff.append((ref, name, ref_b, a))

print(f'{same} von {len(FUNCS)} Vorlagen identisch, {len(diff)} abweichend\n')
for ref, name, ref_b, a in diff:
    print(f'## {name or "intern"}  Vorlage 0x{ref:x}  MHI2 ' + (f'0x{a:x}' if a else 'nicht gefunden'))
    r = [next(md.disasm(ref_b[i:i+4], 0), None) for i in range(0, 16, 4)]
    for i, x in enumerate(r):
        left = f'{x.mnemonic} {x.op_str}'
        if a is None:
            print(f'    {left}')
            continue
        w, right = ins(a)[i]
        print(f'  {" " if w == ref_b[4*i:4*i+4] else "!"} {left:34} | {right}')
    print()

# Interne Funktion (_ScreenSetup): Aufrufer von SetSecurityInfo suchen
target = 'AirPlayReceiverSessionScreen_SetSecurityInfo'
print('## Aufrufer von ' + target)
starts = sorted(a for a in range(0, text_end, 4)
                if struct.unpack_from('<I', d, a)[0] & 0xffff4000 == 0xe92d4000)
import bisect
for a, t, nm in calls(0x1000, text_end - 0x1000):
    if nm == target or t == exports.get(target):
        f = starts[bisect.bisect_right(starts, a) - 1]
        print(f'  Aufruf bei 0x{a:x}, Funktionsbeginn 0x{f:x} (Abstand 0x{a-f:x}; Vorlage 0x{0x270b0-0x26f9c:x})')
        for _, text in ins(f, 6):
            print('      ' + text)

# Zugriffe auf grosse Objekt-Offsets zaehlen (Hinweis auf geaenderte Strukturen)
import re
from collections import Counter
print('\n## Objekt-Offsets >= 0x100 je Funktion (ohne sp/pc)')
for nm in (n for _, n, _ in FUNCS if n and n.startswith('AirPlayReceiverSession')):
    a = exports[nm]
    c = Counter()
    for x in md.disasm(d[a:a + sizes[nm]], a):
        m = re.search(r'\[(r\d+|sb|sl|fp|ip|lr), #(0x[0-9a-f]+)\]', x.op_str)
        if m and int(m[2], 16) >= 0x100:
            c[int(m[2], 16)] += 1
    # Hinweis: Literalpool-Woerter koennen als Scheinbefehle mitgelesen werden
    print(f'  {nm} (0x{sizes[nm]:x} Bytes): ' + (' '.join(f'0x{k:x}' for k in sorted(c)) or '-'))
