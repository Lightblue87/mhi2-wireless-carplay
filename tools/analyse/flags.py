import struct,sys
def run(path,pcadd,litaddr,offs):
    d=open(path,'rb').read()
    phoff=struct.unpack_from('<I',d,28)[0]; phn=struct.unpack_from('<H',d,44)[0]
    segs=[struct.unpack_from('<8I',d,phoff+32*i) for i in range(phn)]
    def off(va):
        for t,o,v,p,fs,ms,fl,al in segs:
            if t==1 and v<=va<v+fs: return va-v+o
    shoff=struct.unpack_from('<I',d,32)[0]; shn=struct.unpack_from('<H',d,48)[0]
    sh=[struct.unpack_from('<10I',d,shoff+40*i) for i in range(shn)]
    rel={}
    for s in sh:
        if s[1]==9:
            sym=sh[s[6]]; st=sh[sym[6]]
            for k in range(s[5]//8):
                ro,info=struct.unpack_from('<II',d,s[4]+8*k)
                e=struct.unpack_from('<IIIBBH',d,sym[4]+16*(info>>8))
                n=d[st[4]+e[0]:].split(b'\0')[0].decode()
                rel[ro]=(info&255,n)
    got=pcadd+struct.unpack_from('<I',d,off(litaddr))[0]
    for o in offs:
        a=got+o; val=struct.unpack_from('<I',d,off(a))[0] if off(a) is not None else None
        print(path[-30:],hex(o),'slot',hex(a),rel.get(a),'val',hex(val) if val is not None else val, rel.get(val))
    return d

def symval(path,pat):
    d=open(path,'rb').read()
    phoff=struct.unpack_from('<I',d,28)[0]; phn=struct.unpack_from('<H',d,44)[0]
    segs=[struct.unpack_from('<8I',d,phoff+32*i) for i in range(phn)]
    shoff=struct.unpack_from('<I',d,32)[0]; shn=struct.unpack_from('<H',d,48)[0]
    sh=[struct.unpack_from('<10I',d,shoff+40*i) for i in range(shn)]
    for s in sh:
        if s[1]==11:
            st=sh[s[6]]
            for k in range(s[5]//16):
                e=struct.unpack_from('<IIIBBH',d,s[4]+16*k)
                n=d[st[4]+e[0]:].split(b'\0')[0].decode()
                if pat in n and ('CONNECTION_FLAG' in n or 'DEVICE_FLAG' in n):
                    v=e[1]; o=None
                    for t,of,va,p,fs,ms,fl,al in segs:
                        if t==1 and va<=v<va+fs: o=v-va+of
                    print(n.split('Integration')[1][2:-1],hex(v),d[o] if o is not None else 'bss',e[2])
M='mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/b5_smartphone_integrator'
L='repos/mib2q-carplay-rgi/deploy/smartphone_integrator/smartphone_integrator'
for p in (M,L): print('=',p[-40:]); symval(p,'FLAG_')
d=open(L,'rb').read()
import re
