# Disassembliert dio_manager (MHI2) ab Adresse: python3 tools/analyse/dio_at.py <adr> <anzahl> [...]
import sys,os,struct
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/1_dio_manager','rb').read(); B=0x100000
a=sys.argv[1:]
for k in range(0,len(a),2):
    s=int(a[k],0); n=int(a[k+1])
    print('==',hex(s))
    for x in range(s,s+4*n,4):
        w=struct.unpack('<I',d[x-B:x-B+4])[0]
        i=next(md.disasm(d[x-B:x-B+4],x),None)
        print(f'{x:#x} {w:08x} {(i.mnemonic+" "+i.op_str) if i else "?"}')
