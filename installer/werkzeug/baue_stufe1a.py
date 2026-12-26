#!/usr/bin/env python3
"""Erzeugt die Nutzlast fuer Stufe 1a (Trockenprobe, nichts wird am Geraet getauscht).

- btstack.neu: Mirkos Original-btstack aus der Sicherung + gebauter Blob, mit dem
  Patcher aus dem Arbeitsbaum (deploy/binpatch/btstack_patcher.py).
- wireless-daemon: gebauter Dienst.
- stufe1a.lst: "Name Groesse SHA-256" fuer beide Dateien und das Original-btstack.
Aufruf im Projektordner: python3 -B arbeit/installer_mhi2/werkzeug/baue_stufe1a.py
"""
import hashlib, os, shutil, struct, sys, glob
P = os.getcwd()
SICH = glob.glob(P + '/sicherung/sd_2026-12-24/*/advanced')[0]
STOCK = SICH + '/MU1438-appimg/eso/bin/apps/btstack'
BAU = os.path.expanduser('~/mnt/qnx-dev/sources/port_mhi2')
if not os.path.isdir(BAU): BAU = '/Volumes/Lexar/qnx-dev/sources/port_mhi2'
BLOB = BAU + '/wireless/graft/out'
DAEMON = BAU + '/wireless/daemon/target/armv7-unknown-nto-qnx650/release/wireless-daemon'
OUT = P + '/arbeit/installer_mhi2/paket/stufe1a'
sys.path.insert(0, P + '/arbeit/port_mhi2/deploy/binpatch')
import btstack_patcher as b
def sha(p): return hashlib.sha256(open(p, 'rb').read()).hexdigest()
os.makedirs(OUT, exist_ok=True)
neu = OUT + '/btstack.neu'
if os.path.exists(neu): os.remove(neu)
rc, res = b.apply_graft(BLOB, STOCK, neu)
if rc != 0: sys.exit(f'Patcher fehlgeschlagen: {res}')
# Kontrolle: nur Kopf und zwei Befehle duerfen sich im Originalbereich aendern
s = open(STOCK, 'rb').read(); d = open(neu, 'rb').read()
diff = [i for i in range(len(s)) if s[i] != d[i]]
hook = int(res['hook_va'], 16) - 0x100000; eir = int(res['eir_va'], 16) - 0x100000
erlaubt = set(range(0, 0x34)) | set(range(hook, hook + 4)) | set(range(eir, eir + 4))
fremd = [i for i in diff if i not in erlaubt]
if fremd: sys.exit(f'Unerwartete Aenderungen im Originalbereich: {[hex(x) for x in fremd[:8]]}')
shutil.copyfile(DAEMON, OUT + '/wireless-daemon')
zeilen = [f'btstack.stock {len(s)} {hashlib.sha256(s).hexdigest()}',
          f'btstack.neu {len(d)} {sha(neu)}',
          f'wireless-daemon {os.path.getsize(OUT + "/wireless-daemon")} {sha(OUT + "/wireless-daemon")}']
open(OUT + '/stufe1a.lst', 'w').write('\n'.join(zeilen) + '\n')
print('\n'.join(zeilen)); print('geaenderte Bytes im Originalbereich:', len(diff), '| Patcher:', res)
