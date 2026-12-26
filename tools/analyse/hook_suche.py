import sys,struct
sys.path.append(sys.argv[1]); from capstone import Cs,CS_ARCH_ARM,CS_MODE_ARM
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/2_btstack','rb').read()
def w(a): return struct.unpack_from('<I',d,a-0x100000)[0]
def dis(a,b):
    for x in md.disasm(d[a-0x100000:b-0x100000],a): print(hex(x.address),x.mnemonic,x.op_str)
hits=[]
for a in range(0x10a000,0x2a0000,4):
    x=w(a)
    if x&0xfff00000!=0xe5d00000 or not 0x600<=(x&0xfff)<=0x900: continue   # ldrb mit grossem Offset
    rd=(x>>12)&15
    if w(a+4)!=0xe3500000|(rd<<16) or w(a+8)>>24 not in (0x0a,0x1a): continue
    near=[w(a+4*i) for i in range(1,10)]
    log=any(v&0xfff00fff==0xe1d000f0|0x308 or v&0x0ff000ff==0x01d000f8 for v in near)
    hits.append((a,x&0xfff,log))
print(len(hits),'Treffer')
for h in hits: print(hex(h[0]),'offset',hex(h[1]),'logcheck' if h[2] else '')
for a,o,l in hits:
    if l: print('--- ',hex(a)); dis(a-16,a+32)
