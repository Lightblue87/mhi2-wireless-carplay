# Sucht in dio_manager (MHI2) alle Stellen, die über die GOT auf ein Symbol zugreifen.
# Aufruf: python3 tools/analyse/dio_ctor.py <Symbolname> [Zeilen danach]
import sys,os,struct,subprocess
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
P='mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/1_dio_manager'
d=open(P,'rb').read(); B=0x100000; GOT=0x19f2c0
name=sys.argv[1]; post=int(sys.argv[2]) if len(sys.argv)>2 else 14
rel=subprocess.check_output(['readelf','-rW',P]).decode()
slots=[int(l.split()[0],16) for l in rel.splitlines() if l.strip().endswith(name) or (' '+name+' ') in l]
syms=subprocess.check_output(['readelf','-Ws',P]).decode()
sv=[int(l.split()[1],16) for l in syms.splitlines() if l.split()[-1:]==[name]]
print('Symbol',[hex(x) for x in sv],'GOT-Plätze',[hex(s) for s in slots])
def ins(a):
    i=next(md.disasm(d[a-B:a-B+4],a),None); return (i.mnemonic+' '+i.op_str) if i else d[a-B:a-B+4].hex()
for s in slots:
    k=struct.pack('<I',s-GOT)
    o=0x162d0
    while True:
        o=d.find(k,o,0x858c0)
        if o<0: break
        if o%4==0:
            lit=B+o
            # Befehle finden, die dieses Literal laden
            for a in range(lit-0x1000,lit,4):
                w=struct.unpack('<I',d[a-B:a-B+4])[0]
                if (w&0x0fff0000)==0x059f0000 and a+8+(w&0xfff)==lit:
                    print('--- Literal',hex(lit),'geladen bei',hex(a))
                    for x in range(a-8,a+4*post,4): print(' ',hex(x),ins(x))
        o+=1
