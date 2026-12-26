import struct
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/b5_smartphone_integrator','rb').read()
shoff,=struct.unpack_from('<I',d,32); n,=struct.unpack_from('<H',d,48)
S=[struct.unpack_from('<10I',d,shoff+i*40) for i in range(n)]
F={}
for s in S:
    if s[1] in(2,11):
        for o in range(s[4],s[4]+s[5],16):
            a,v,size,info=struct.unpack_from('<IIIB',d,o); p=S[s[6]][4]+a
            if v and info&15==2 and struct.unpack_from('<H',d,o+14)[0]: F[v]=(d[p:d.index(b'\0',p)].decode(),size)
print(len(F),'benannte Funktionen; symtab' , any(s[1]==2 for s in S))
for k,a in dict(carplay_device=0x167da4,remove_phone=0x1682e0,get_state=0x163ae4,chk_app_ok=0x167b80,job_enqueue=0x142fb4,handler_event=0x12af5c,enum_conv=0x16ebac).items():
    b=max((v for v in F if v<=a),default=None)
    print(k,hex(a),(F[b][0][:110],hex(a-b),hex(F[b][1])) if b else None)
