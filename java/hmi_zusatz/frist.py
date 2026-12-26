#!/usr/bin/env python3
"""Baut wcp_frist.jar aus drei Klassen der Audi-Oberflaeche (nur Zahlenwerte geaendert).

  Connecting           Wartezeit auf "verbunden"  14 s -> 45 s
  ActivatingSubsystem  Wartezeit auf "gestartet"  10 s -> 45 s
  Connecting, NotDiscoveredState: Fehlercode 6 (FAILED_NO_CARPLAY_DEVICE) loescht die gespeicherte
                       Zustimmung nicht mehr (Vergleich mit 126, den es nicht gibt)
Aufruf: frist.py <MU1438-base.jar> <Ziel.jar>
"""
import hashlib, struct, sys, zipfile
P = 'de/audi/app/terminalmode/device/TMDeviceControl$SM$BaseState$'
C, A, N = P+'DiscoveredState$Busy$Connecting.class', P+'DiscoveredState$Busy$SubsystemActive$ActivatingSubsystem.class', P+'NotDiscoveredState.class'
SOLL = {C: '38eee34677e8190775995297f8dd9b70bc9aef952860fa2919d9fefbef617d37', A: '2505faadfa94ccc3ff3aae284f7e98613cf07c25955a3db9b79cada2c705e364', N: 'bcf81ddd67f6fe70d297cafacc934dd91d57bb842af0670ce8356c6cd11c7a6d'}

def lang(b, alt, neu):
    """genau eine long-Konstante im Konstantenpool ersetzen"""
    n = struct.unpack('>H', b[8:10])[0]; i, o, t = 1, 10, []
    while i < n:
        k = b[o]
        if k == 1: o += 3+struct.unpack('>H', b[o+1:o+3])[0]
        elif k in (5, 6):
            if k == 5 and struct.unpack('>q', b[o+1:o+9])[0] == alt: t.append(o+1)
            o += 9; i += 1
        elif k in (7, 8, 16): o += 3
        else: o += 5
        i += 1
    assert len(t) == 1, (alt, len(t))
    return b[:t[0]]+struct.pack('>q', neu)+b[t[0]+8:]

def code6(b):
    """iload_1; bipush 6; if_icmpne -> bipush 126"""
    s = b'\x1b\x10\x06\xa0'; assert b.count(s) == 1, b.count(s)
    return b.replace(s, b'\x1b\x10\x7e\xa0')

def main(quelle, ziel):
    z = zipfile.ZipFile(quelle); r = {}
    for n, h in SOLL.items():
        r[n] = z.read(n); ist = hashlib.sha256(r[n]).hexdigest()
        assert ist == h, 'unbekannte Klasse %s %s' % (n, ist)
    r[C] = code6(lang(r[C], 14000, 45000)); r[A] = lang(r[A], 10000, 45000); r[N] = code6(r[N])
    with zipfile.ZipFile(ziel, 'w') as o:
        for n, d in [('META-INF/MANIFEST.MF', b'Manifest-Version: 1.0\r\n\r\n')]+sorted(r.items()):
            i = zipfile.ZipInfo(n, (2026, 12, 26, 12, 0, 0)); i.compress_type = 8; o.writestr(i, d)

if __name__ == '__main__': main(*sys.argv[1:])
