import sys,os,struct,re
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
P='mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/1_dio_manager'
d=open(P,'rb').read()
phoff=struct.unpack_from('<I',d,28)[0]; phn=struct.unpack_from('<H',d,44)[0]
segs=[struct.unpack_from('<8I',d,phoff+32*i) for i in range(phn)]
load=[(v,o,fs) for t,o,v,p,fs,ms,fl,al in segs if t==1]
def off(va):
    for v,o,fs in load:
        if v<=va<v+fs: return va-v+o
def va(o):
    for v,of,fs in load:
        if of<=o<of+fs: return o-of+v
sh=[struct.unpack_from('<10I',d,struct.unpack_from('<I',d,32)[0]+40*i) for i in range(struct.unpack_from('<H',d,48)[0])]
shstr=sh[struct.unpack_from('<H',d,50)[0]]
name=lambda s:d[shstr[4]+s[0]:].split(b'\0')[0].decode()
sec={name(s):s for s in sh}
# PLT-Aufloesung ueber .rel.plt
rel={}
for s in sh:
    if s[1]==9:
        sym=sh[s[6]]; st=sh[sym[6]]
        for k in range(s[5]//8):
            ro,info=struct.unpack_from('<II',d,s[4]+8*k)
            e=struct.unpack_from('<IIIBBH',d,sym[4]+16*(info>>8))
            rel[ro]=d[st[4]+e[0]:].split(b'\0')[0].decode()
plt=sec['.plt']; pl={}
a=plt[3]; end=plt[3]+plt[5]
code=d[plt[4]:plt[4]+plt[5]]
ins=list(md.disasm(code,plt[3]))
for i in range(len(ins)-2):
    x,y,z=ins[i:i+3]
    if x.mnemonic=='add' and x.op_str.startswith('ip, pc') and z.mnemonic=='ldr' and 'pc' in z.op_str:
        def rot(s):
            p=s.split('#')[1:]; v=int(p[0].strip(', '),0)
            if len(p)>1:
                r=int(p[1],0); v=((v>>r)|(v<<(32-r)))&0xffffffff
            return v
        try:
            g=x.address+8+rot(x.op_str)+rot(y.op_str)+int(z.op_str.split('#')[-1].strip(']!'),0)
            if g in rel: pl[x.address]=rel[g]
        except Exception: pass

import bisect,subprocess
syms={}
for s_ in sh:
    if s_[1] in (2,11):
        st=sh[s_[6]]
        for k in range(s_[5]//16):
            e=struct.unpack_from('<IIIBBH',d,s_[4]+16*k)
            if e[1] and (e[3]&15)==2: syms.setdefault(e[1],d[st[4]+e[0]:].split(b'\0')[0].decode())
ks=sorted(syms)
def near(a):
    i=bisect.bisect_right(ks,a)-1
    return '%s+%#x'%(syms[ks[i]][:60],a-ks[i]) if i>=0 else '?'
tx=sec['.text']; base=tx[3]; T=d[tx[4]:tx[4]+tx[5]]
def callers(t):
    r=[]
    for o in range(0,len(T),4):
        w=struct.unpack_from('<I',T,o)[0]
        if (w>>24)&0xf in(0xa,0xb) and (w>>28)!=0xf:
            imm=w&0xffffff
            if imm&0x800000: imm-=0x1000000
            if base+o+8+imm*4==t: r.append(base+o)
    return r
def plt_of(name): return [a for a,n in pl.items() if n==name]
def fstart(a):
    while (struct.unpack_from('<I',d,off(a))[0]&0xffff0000)!=0xe92d0000: a-=4
    return a
def dis(a,b):
    for x in range(a,b,4):
        w=d[off(x):off(x)+4]; i=next(md.disasm(w,x),None)
        t=f'{i.mnemonic} {i.op_str}' if i else w.hex()
        if i and i.mnemonic in('bl','b','blx','beq','bne') and i.op_str.startswith('#'):
            tt=int(i.op_str[1:],0)
            if tt in pl: t+='  ; '+pl[tt]
            elif i.mnemonic=='bl': t+='  ; '+near(tt)
        if i and '[pc' in i.op_str and i.mnemonic=='ldr':
            imm=int(i.op_str.split('#')[-1].rstrip(']'),0) if '#' in i.op_str else 0
            v=struct.unpack_from('<I',d,off(x+8+imm))[0]; t+=f'  ; ={v:#x}'
        print(f'{x:#x}  {t}')
