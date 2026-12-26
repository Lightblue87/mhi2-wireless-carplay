import sys,struct,re,collections; sys.path.append(sys.argv[1]); from capstone import Cs,CS_ARCH_ARM,CS_MODE_ARM
md=Cs(CS_ARCH_ARM,CS_MODE_ARM); md.skipdata=True
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/2_btstack','rb').read()
L=list(md.disasm(d[0x19000:0x1a0000],0x119000))
# Muster: add rX,#0x1b00 / #0x1a00 ... ; add #rest  -> Zugriffe mit Laenge 6
C=collections.Counter(); at={}
for i,x in enumerate(L):
    m=re.match(r'(\w+), (\w+), #0x1b00$',x.op_str)
    if x.mnemonic=='add' and m:
        for y in L[i+1:i+5]:
            n=re.match(rf'\w+, {m[1]}, #(0x[0-9a-f]+|\d+)$',y.op_str)
            if y.mnemonic=='add' and n:
                v=0x1b00+int(n[1],0)
                near=L[i-6:i+10]
                if any(z.op_str in('r2, #6','r1, #6') for z in near): C[v]+=1; at.setdefault(v,x.address)
                break
    m=re.search(r'#(0x1[ab][0-9a-f]{2})$',x.op_str)
    if m and x.mnemonic in('add','movw'):
        if any(z.op_str in('r2, #6',) for z in L[i-6:i+10]): C[int(m[1],16)]+=1; at.setdefault(int(m[1],16),x.address)
for v,n in sorted(C.items()): print(hex(v),n,'z.B.',hex(at[v]))
