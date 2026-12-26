import sys,runpy,io,contextlib
sys.path.append(sys.argv[1]); sys.argv=['x','repos/mib2q-carplay-rgi','mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/3_libairplay.so']
with contextlib.redirect_stdout(io.StringIO()): g=runpy.run_path('tools/airplay_vergleich.py')
md,d,ex=g['md'],g['d'],g['exports']
for x in md.disasm(d[0x26468:0x264c8],0x26468): print(hex(x.address),x.mnemonic,x.op_str)
a=ex['AirPlayReceiverSessionStart']
L=list(md.disasm(d[a:a+g['sizes']['AirPlayReceiverSessionStart']],a))
for a_,t,n in g['calls'](a,g['sizes']['AirPlayReceiverSessionStart']):
    if t==ex['HTTPClientCreateWithSocket'] or n=='HTTPClientCreateWithSocket':
        print('--- call',hex(a_))
        for x in md.disasm(d[a_-32:a_+4],a_-32): print(hex(x.address),x.mnemonic,x.op_str)
