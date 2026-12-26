import sys,runpy,io,contextlib,struct,re
sys.path.append(sys.argv[1]); sys.argv=['x','repos/mib2q-carplay-rgi','mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/3_libairplay.so']
with contextlib.redirect_stdout(io.StringIO()): g=runpy.run_path('tools/airplay_vergleich.py')
md,d,ex,sz,plt=g['md'],g['d'],g['exports'],g['sizes'],g['plt']
def cstr(a):
    if not 0<a<len(d): return None
    s=d[a:d.find(b'\0',a)]
    return s.decode() if 3<len(s)<60 and all(32<=c<127 for c in s) else None
def dis(a,b):
    lit={}
    for p in range(a,b,4):
        x=next(md.disasm(d[p:p+4],p),None)
        if not x: continue
        t=f'{x.mnemonic} {x.op_str}'
        m=re.match(r'ldr (\w+), \[pc, #(0x[0-9a-f]+|\d+)\]',t)
        if m: lit[m[1]]=struct.unpack_from('<I',d,p+8+int(m[2],0))[0]
        m=re.match(r'add (\w+), pc, (\w+)$',t)
        if m and m[2] in lit:
            s=cstr((p+8+lit[m[2]])&0xffffffff)
            if s: t+=f'   ; "{s}"'
        if x.mnemonic=='bl':
            tg=int(x.op_str[1:],16)
            n=plt.get(tg) or next((k for k,v in ex.items() if v==tg),None)
            if n: t+=f'   ; {n}'
        print(hex(p),t)
a=ex['AirPlayReceiverSessionSetup']; dis(a+0x200,a+0x380)
print("=== OFFS")
for n,v in ex.items():
    if not n.startswith('AirPlayReceiverSession') and not n.startswith('_AirPlayReceiver'): continue
    for x in md.disasm(d[v:v+sz[n]],v):
        t=f'{x.mnemonic} {x.op_str}'
        if re.search(r'#(0x2c8|0x2d0|0xb48|0xb50|0x140c|0x1410|0x1408)\b',t) and x.mnemonic.startswith(('add','movw')): print(n,hex(x.address),t)
print("=== A"); dis(0x217e8,0x21860)
print("=== B"); dis(0x23188,0x231c8); dis(0x23488,0x234c8)
print("=== L")
for n,v in ex.items():
    if n=='AirPlayReceiverSessionStart':
        for x in md.disasm(d[v:v+sz[n]],v):
            t=f'{x.mnemonic} {x.op_str}'
            if re.search(r'#(0x2b4|0x2b8|0x2bc|0x2c0|0x2c4)\b',t): print(hex(x.address),t)
