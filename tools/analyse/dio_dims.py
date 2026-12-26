# Aufrufer einer Routine in dio_manager (MHI2) mit Umfeld ausgeben.
# Aufruf: python3 tools/analyse/dio_dims.py <ziel> [davor] [danach]
import sys,os,struct
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
P='mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/1_dio_manager'
d=open(P,'rb').read(); B=0x100000
t=int(sys.argv[1],0); pre=int(sys.argv[2]) if len(sys.argv)>2 else 8; post=int(sys.argv[3]) if len(sys.argv)>3 else 24
def ins(a):
    i=next(md.disasm(d[a-B:a-B+4],a),None); return (i.mnemonic+' '+i.op_str) if i else '?'
c=[]
for off in range(0,len(d)-4,4):
    w=struct.unpack('<I',d[off:off+4])[0]
    if (w>>25)&7==5:
        imm=w&0xffffff
        if imm&0x800000: imm-=1<<24
        if B+off+8+imm*4==t: c.append(B+off)
print('Aufrufer',[hex(x) for x in c])
for a in c:
    print('---',hex(a))
    for x in range(a-4*pre,a+4*post+4,4): print(hex(x),ins(x))
