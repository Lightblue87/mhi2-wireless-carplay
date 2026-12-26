import sys,os,struct
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
def dis(path,start,end,mark):
    d=open(path,'rb').read()
    print('==',path.split('/')[-1],hex(start))
    for a in range(start,end,4):
        off=a-0x100000
        w=d[off:off+4]
        i=next(md.disasm(w,a),None)
        t=f'{i.mnemonic} {i.op_str}' if i else w.hex()
        if i and i.op_str.find('[pc')>=0:
            imm=int(i.op_str.split('#')[-1].rstrip(']'),0) if '#' in i.op_str else 0
            v=struct.unpack('<I',d[off+8+imm:off+12+imm])[0]; t+=f'  ; ={v:#x}'
            if 0x100000<=v<0x100000+len(d):
                s=d[v-0x100000:v-0x100000+50].split(b'\0')[0]
                if len(s)>3 and all(32<=c<127 for c in s): t+=f' "{s.decode()}"'
        print(f'{a:#x} {"*" if a==mark else " "} {t}')
L='repos/mib2q-carplay-rgi/deploy/smartphone_integrator/smartphone_integrator'
M='mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/b5_smartphone_integrator'
import sys
a=[int(x,0) for x in sys.argv[2:]]
dis(L if sys.argv[1]=='L' else M,a[0],a[1],0)
