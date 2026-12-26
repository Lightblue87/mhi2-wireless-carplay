# btdis.py <start> <end> : disassembliert das Original-btstack (MHI2), vaddr-Basis 0x100000
import sys,os,struct
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
P=os.path.expanduser('~/mnt/Audi MMI/mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/2_btstack')
d=open(P,'rb').read()
s,e=int(sys.argv[1],0),int(sys.argv[2],0)
for a in range(s,e,4):
    off=a-0x100000; w=d[off:off+4]
    i=next(md.disasm(w,a),None)
    t=f'{i.mnemonic} {i.op_str}' if i else w.hex()
    if i and '[pc' in i.op_str and '#' in i.op_str:
        try:
            imm=int(i.op_str.split('#')[-1].rstrip(']'),0)
            v=struct.unpack('<I',d[off+8+imm:off+12+imm])[0]; t+=f'  ; ={v:#x}'
            if 0x100000<=v<0x100000+len(d):
                z=d[v-0x100000:v-0x100000+60].split(b'\0')[0]
                if len(z)>3 and all(32<=c<127 for c in z): t+=f' "{z.decode()}"'
        except Exception: pass
    print(f'{a:#x}  {t}')
