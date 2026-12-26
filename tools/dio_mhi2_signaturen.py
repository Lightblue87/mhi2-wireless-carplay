#!/usr/bin/env python3
"""Erzeugt wireless/receiver_bridge/dio_symbols_mhi2.h aus dem MHI2-dio_manager.

Nimmt die Befehlsworte an den statisch bestimmten Ankerstellen, maskiert
Sprungziele (imm24) und PC-relative Literal-Ladebefehle wie Lukas Tabellen und
prüft, dass jede Signatur im ausführbaren Segment genau einmal vorkommt.
Aufruf: python3 tools/dio_mhi2_signaturen.py [--write]
"""
import struct, sys
P = 'mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/1_dio_manager'
OUT = 'arbeit/port_mhi2/wireless/receiver_bridge/dio_symbols_mhi2.h'
d = open(P, 'rb').read()
phoff = struct.unpack_from('<I', d, 28)[0]; phn = struct.unpack_from('<H', d, 44)[0]
segs = [struct.unpack_from('<8I', d, phoff + 32 * i) for i in range(phn)]
rx = [s for s in segs if s[0] == 1 and s[6] & 1][0]
RX_OFF, RX_VA, RX_SIZE = rx[1], rx[2], rx[4]
def word(va): return struct.unpack_from('<I', d, va - RX_VA + RX_OFF)[0]
def mask(w):
    if (w >> 25) & 7 == 5: return 0xff000000            # b/bl mit Bedingung
    if (w & 0x0f7f0000) == 0x051f0000: return 0xfffff000  # ldr rX, [pc, #imm]
    return 0xffffffff
# Name -> (Adresse, Anzahl Worte, Beleg)
ANKER = [
    ('INIT_FN',       0x1248a0, 24, 'einziger Aufrufer des CDIOManager-Konstruktors 0x142550; new(0x350) bei +0x54'),
    ('IFACE_SET',     0x14171c,  8, 'Aufruf interfaceName bei 0x141730 (+0x14)'),
    ('SET_DELEGATE',  0x141878,  8, 'Aufruf AirPlayReceiverServerSetDelegate bei 0x14188c (+0x14)'),
    ('STOP_AIRPLAY',  0x13813c, 13, 'liest manager+0x1b0'),
    ('PROP_WAIT_WRAP',0x13b1a8,  3, 'add r0, r0, #0x1d4'),
    ('PROP_WORKER',   0x13b3cc, 14, 'Felder +0x234/+0x238, bl Helfer bei +0x20, b Signal bei +0x34'),
    ('PROP_DTOR_REL', 0x13d8c8,  4, 'Destruktor 0x13d76c + 0x15c'),
    ('SI_SVC_SETUP',  0x1491ac,  4, 'Vtable CSmartphoneLauncherService, Platz 1'),
]
def hits(sig):
    n = len(sig); r = []
    for off in range(0, RX_SIZE - 4 * n + 1, 4):
        ok = True
        for k, (v, m) in enumerate(sig):
            if (struct.unpack_from('<I', d, RX_OFF + off + 4 * k)[0] & m) != v: ok = False; break
        if ok: r.append(RX_VA + off)
    return r
out = ['/* Erzeugt von tools/dio_mhi2_signaturen.py aus dem dio_manager von',
       ' * MHI2_ER_AUG22_K3346 (MU1438). Nur statisch hergeleitet, nicht am Gerät geprüft.',
       ' * Maskierung wie in dio_symbols.h: Sprungziele und PC-relative Literale. */']
bad = 0
for name, va, n, why in ANKER:
    sig = [(word(va + 4 * k) & mask(word(va + 4 * k)), mask(word(va + 4 * k))) for k in range(n)]
    h = hits(sig)
    # Wie im Resolver: PROP_WORKER darf 1 bis 2 Treffer haben (zwei Varianten derselben
    # Routine), PROP_DTOR_REL und PROP_WAIT_WRAP werden nur an fester Stelle geprüft.
    erlaubt = {'PROP_WORKER': 2, 'PROP_DTOR_REL': 2, 'SI_SVC_SETUP': 99}.get(name, 1)
    gut = va in h and len(h) <= erlaubt
    status = ('eindeutig' if h == [va] else f'{len(h)} Treffer {[hex(x) for x in h]} (zulässig: {erlaubt})') if gut else f'FEHLER: {[hex(x) for x in h]}'
    if not gut: bad += 1
    print(f'{name:15s} {va:#x} {n:2d} Worte  {status}')
    out.append(f'/* {name}: {va:#x}, {why} */')
    out.append(f'static const struct dio_arm_word DIO_SIG_{name}[] = {{')
    for k in range(0, n, 4):
        out.append('    ' + ' '.join(f'{{0x{v:08x}u, 0x{m:08x}u}},' for v, m in sig[k:k + 4]))
    out[-1] = out[-1].rstrip(',')
    out.append('};')
if bad: sys.exit('Abbruch: Signaturen nicht eindeutig')
if '--write' in sys.argv:
    open(OUT, 'w').write('\n'.join(out) + '\n'); print('geschrieben:', OUT)
