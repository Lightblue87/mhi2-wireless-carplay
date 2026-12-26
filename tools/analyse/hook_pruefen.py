import sys,struct,binascii
sys.path.insert(0,'repos/mib2q-carplay-rgi/deploy/binpatch'); sys.path.append(sys.argv[1])
import btstack_patcher as b
from capstone import Cs,CS_ARCH_ARM,CS_MODE_ARM
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/2_btstack','rb').read()
def w(a): return struct.unpack_from('<I',d,a-0x100000)[0]
# nur der Feld-Offset des LDRB bzw. STRB ist offen
for name,off,h in b.BT_SIGS[:2]:
    S=[x[0] for x in struct.iter_unpack('<I',binascii.unhexlify(h))]
    M=[b.mask_arm_word(s)[1] for s in S]; M[off//4]=0xfffff000
    hits=[a for a in range(0x10a000,0x2a0000,4) if all(w(a+4*i)&m==s&m for i,(s,m) in enumerate(zip(S,M)))]
    print(name,[(hex(a+off),hex(w(a+off)&0xfff),hex(w(a+off))) for a in hits])
# Funktionsbeginn und Texte rund um die HOOK-Stelle
s=next(a for a in range(0x120e4c,0x11e000,-4) if w(a)&0xffff4000==0xe92d4000)
print('Funktion ab',hex(s))
for x in md.disasm(d[s-0x100000:0x120e3c-0x100000],s): print(hex(x.address),x.mnemonic,x.op_str)
