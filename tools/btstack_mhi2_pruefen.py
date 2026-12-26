# Aufruf im Projektordner: python3 -B tools/btstack_mhi2_pruefen.py
# Laesst Lukas resolve_btstack mit den zwei MHI2-Befehlen laufen. Nur lesend, patcht keine Datei.
import sys,struct,binascii
sys.path.insert(0,'repos/mib2q-carplay-rgi/deploy/binpatch')
import btstack_patcher as b
neu={'HOOK':0xE5D536D0,'EIR_HOOK':0xE5C603F8}
b.HOOK_OP_EXPECTED,b.EIR_HOOK_OP_EXPECTED=neu['HOOK'],neu['EIR_HOOK']
sigs=[]
for n,off,h in b.BT_SIGS:
    if n in neu:
        r=bytearray(binascii.unhexlify(h)); struct.pack_into('<I',r,off,neu[n]); h=r.hex()
    sigs.append((n,off,h))
b.BT_SIGS=tuple(sigs)
res,err=b.resolve_btstack(open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/2_btstack','rb').read())
if err: print('FEHLER',err); sys.exit(4)
print('OK',len(res['sdk']),'Stellen,',len(res['plt']),'PLT, bt_ctx',hex(res['bt_ctx']))
for k in ('HOOK','EIR_HOOK'): print(k,hex(res['sdk'][k]))
