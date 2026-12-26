import sys,struct,re,collections; sys.path.append(sys.argv[1]); from capstone import Cs,CS_ARCH_ARM,CS_MODE_ARM
md=Cs(CS_ARCH_ARM,CS_MODE_ARM); md.skipdata=True
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/2_btstack','rb').read()
shoff,=struct.unpack_from('<I',d,32); n,sx=struct.unpack_from('<HH',d,48)
S=[struct.unpack_from('<10I',d,shoff+i*40) for i in range(n)]
st=S[sx][4]; got=next(s for s in S if d[st+s[0]:d.index(b'\0',st+s[0])]==b'.got')[3]
K=(0x2d1974-got)&0xffffffff
L=list(md.disasm(d[0x19000:0x1a0000],0x119000))
tag={};hits=collections.defaultdict(list)
for i,x in enumerate(L):
    o=x.op_str; m=x.mnemonic
    if m=='push': tag={}
    r=re.match(r'(\w+), \[pc, #(0x[0-9a-f]+|\d+)\]$',o)
    if m=='ldr' and r:
        a=x.address+8+int(r[2],0); v=struct.unpack_from('<I',d,a-0x100000)[0]
        tag.pop(r[1],None)
        if v==K: tag[r[1]]=('K',0)
        continue
    r=re.match(r'(\w+), \[(\w+), (\w+)\]$',o)
    if m=='ldr' and r and tag.get(r[3],('',0))[0]=='K': tag[r[1]]=('P',0); continue
    r=re.match(r'(\w+), \[(\w+)\]$',o)
    if m.startswith('ldr') and r and tag.get(r[2],('',0))[0]=='P': tag[r[1]]=('C',0); continue
    r=re.match(r'(\w+), #(0x[0-9a-f]+|\d+)$',o)
    if m=='movw' and r: tag[r[1]]=('I',int(r[2],0)); continue
    r=re.match(r'(\w+), (\w+), (#?)(\w+)$',o)
    if m.startswith('add') and r and tag.get(r[2],('',0))[0]=='C':
        v=int(r[4],0) if r[3] else (tag[r[4]][1] if tag.get(r[4],('',0))[0]=='I' else None)
        if v is not None:
            tot=tag[r[2]][1]+v; tag[r[1]]=('C',tot)
            if tot>0x1000 and any(z.op_str=='r2, #6' for z in L[i-5:i+8]): hits[tot].append(x.address)
            continue
    r=re.match(r'(\w+),',o)
    if r and not m.startswith(('str','cmp','tst')): tag.pop(r[1],None)
    if m in('bl','blx'):
        for k in ('r0','r1','r2','r3','ip','lr'): tag.pop(k,None)
for v,a in sorted(hits.items()): print(hex(v),len(a),[hex(q) for q in a[:4]])
