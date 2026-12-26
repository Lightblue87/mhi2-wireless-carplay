import sys,re,struct,collections; sys.path.append(sys.argv[1]); from capstone import Cs,CS_ARCH_ARM,CS_MODE_ARM
md=Cs(CS_ARCH_ARM,CS_MODE_ARM); md.skipdata=True
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/2_btstack','rb').read()
C=collections.Counter(); ex=collections.defaultdict(list)
L=list(md.disasm(d[0x19000:0x1a0000],0x119000))
for i,x in enumerate(L):
    m=re.search(r'#(0x1[ab][0-9a-f]{2})\b',x.op_str)
    if m and x.mnemonic.startswith(('add','movw','ldr','str')):
        v=int(m[1],16); C[v]+=1; ex[v].append(i)
print(sorted((hex(k),n) for k,n in C.items()))
for v in (0x1b4c,0x1b00):
    for i in ex.get(v,[])[:4]:
        print('---',hex(v))
        for x in L[i-5:i+6]: print(hex(x.address),x.mnemonic,x.op_str)
