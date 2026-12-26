#!/usr/bin/env python3
"""PNG-Bilder aus einer Kanzi-.kzb-Datei auflisten oder herausziehen (nur lesend).
Aufruf: kzb_png.py <datei.kzb> [zielordner]"""
import sys,struct,os,zlib
d=open(sys.argv[1],'rb').read(); out=sys.argv[2] if len(sys.argv)>2 else None
p=0; n=0
while True:
    p=d.find(b'\x89PNG\r\n\x1a\n',p)
    if p<0: break
    q=p+8; w=h=0; ok=True
    while True:
        if q+8>len(d): ok=False; break
        ln,typ=struct.unpack_from('>I4s',d,q)
        if typ==b'IHDR': w,h,bd,ct=struct.unpack_from('>IIBB',d,q+8)
        q+=12+ln
        if typ==b'IEND': break
        if ln>len(d): ok=False; break
    if ok:
        n+=1; print('%3d offset %#8x  %6d Byte  %4d x %-4d typ %d'%(n,p,q-p,w,h,ct))
        if out:
            os.makedirs(out,exist_ok=True); open(os.path.join(out,'%03d_%dx%d_off%x.png'%(n,w,h,p)),'wb').write(d[p:q])
        p=q
    else: p+=8
print(n,'PNG')
