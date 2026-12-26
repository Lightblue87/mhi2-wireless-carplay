import sys,os,struct,re
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
md=Cs(CS_ARCH_ARM,CS_MODE_ARM); md.skipdata=True
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/3_libairplay.so','rb').read()
sh=[struct.unpack_from('<10I',d,struct.unpack_from('<I',d,32)[0]+40*i) for i in range(struct.unpack_from('<H',d,48)[0])]
ss=sh[struct.unpack_from('<H',d,50)[0]]
tx=[s for s in sh if d[ss[4]+s[0]:].split(b'\0')[0]==b'.text'][0]
ins=[(i.address,i.mnemonic,i.op_str) for i in md.disasm(d[tx[4]:tx[4]+tx[5]],tx[3])]
def mem(op):
    m=re.match(r'(\w+), \[(\w+), #(0x[0-9a-f]+|\d+)\]$',op)
    return (m.group(1),m.group(2),int(m.group(3),0)) if m else None
if __name__=='__main__':
    hits={}
    for k,(a,mn,op) in enumerate(ins):
        if mn!='ldr': continue
        m=mem(op)
        if not m or m[2]<300 or m[2]>700: continue
        offs={}
        for a2,mn2,op2 in ins[k:k+10]:
            if mn2=='ldr':
                m2=mem(op2)
                if m2 and m2[1]==m[1]: offs[m2[2]]=a2
        o=m[2]
        if all(x in offs for x in (o,o+4,o+8,o+12)): hits.setdefault(o,[]).append(a)
    for o,v in sorted(hits.items()): print('Basisabstand',o,hex(o),'Stellen',[hex(x) for x in v][:5])
