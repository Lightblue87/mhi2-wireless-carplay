import sys,struct,subprocess,re
p=sys.argv[1]; d=open(p,'rb').read()
rel=subprocess.run(['readelf','-rW',p],capture_output=True,text=True).stdout
names=[m.group(1) for m in re.finditer(r'R_ARM_JUMP_SLOT\s+\S+\s+(\S+)',rel)]
sec=subprocess.run(['readelf','-SW',p],capture_output=True,text=True).stdout
g=lambda n:[int(x,16) for x in re.search(r' '+re.escape(n)+r'\s+PROGBITS\s+([0-9a-f]+)\s+([0-9a-f]+)\s+([0-9a-f]+)',sec).groups()]
pva,po,ps=g('.plt'); tva,to,ts=g('.text')
stub={pva+20+12*i:n for i,n in enumerate(names)}
want={a:n for a,n in stub.items() if sys.argv[2] in n}
print({hex(a):n for a,n in want.items()})
for o in range(to,to+ts,4):
    w,=struct.unpack_from('<I',d,o)
    if (w>>24)&0xf in (0xa,0xb):
        x=w&0xffffff; x=x-(1<<24) if x&0x800000 else x
        t=tva+(o-to)+8+x*4
        if t in want: print('%s %s at %08x'%('call' if (w>>24)&0xf==0xb else 'jump',want[t],tva+o-to))
