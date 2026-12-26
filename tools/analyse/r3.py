import sys,struct,binascii
sys.path.insert(0,'repos/mib2q-carplay-rgi/deploy/binpatch'); sys.path.append(sys.argv[1])
import btstack_patcher as b
from capstone import Cs,CS_ARCH_ARM,CS_MODE_ARM
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
raw=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/2_btstack','rb').read()
rx=[p for p in b.parse_elf32(raw)[1] if p[0]==1][0]
W=[x[0] for x in struct.iter_unpack('<I',raw[rx[1]:rx[1]+rx[4]&~3])]
def mask(w):
    if (w>>25)&7==5: return 0xff000000
    if (w>>26)&3==1: return 0xfff00000   # ldr/str: Offset und Zielregister offen
    if (w>>26)&3==0: return 0xfff00000   # Datenverarbeitung/halbwort: grob
    return 0xffffffff
for name,off,h in b.BT_SIGS[:2]:
    S=[x[0] for x in struct.iter_unpack('<I',binascii.unhexlify(h))]
    print('##',name,'Vorlage:')
    for x in md.disasm(binascii.unhexlify(h),0): print('    ',x.mnemonic,x.op_str)
    sc=sorted(((sum((W[i+j]&mask(s))==(s&mask(s)) for j,s in enumerate(S)),i) for i in range(len(W)-len(S))),reverse=True)[:3]
    for n,i in sc:
        a=rx[2]+i*4; print(f'  Kandidat 0x{a:x}: {n}/{len(S)}')
        if n>=len(S)-2:
            for x in md.disasm(raw[rx[1]+i*4:rx[1]+i*4+4*len(S)],a): print('      ',hex(x.address),x.mnemonic,x.op_str)
