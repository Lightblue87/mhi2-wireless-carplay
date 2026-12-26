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
run('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/b5_smartphone_integrator',0x182634,0x1829e8 if 0 else 0x18261c+8+0x3c4,[0x908,0xfc8,0xa34,0xdb0])
