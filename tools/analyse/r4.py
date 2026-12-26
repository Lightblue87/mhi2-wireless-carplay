import struct
B='mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/'
d=open(B+'b5_smartphone_integrator','rb').read()
shoff,=struct.unpack_from('<I',d,32); n,=struct.unpack_from('<H',d,48)
S=[struct.unpack_from('<10I',d,shoff+i*40) for i in range(n)]
for s in S:
    if s[1]==11:
        names=[]
        for o in range(s[4],s[4]+s[5],16):
            a,v=struct.unpack_from('<II',d,o); p=S[s[6]][4]+a
            names.append((d[p:d.index(b'\0',p)].decode(),v))
for k in ('11s_pInstanceE','15s_listenerArrayE','_ZTVN10smartphone40CControllerInternalJob_FakeConnectDeviceE'):
    print(k,[hex(v) for m,v in names if m.endswith(k)][:3])
print(len(names),'Symbole, FakeConnect:',[m for m,v in names if 'FakeConnect' in m][:4])
