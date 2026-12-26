import sys,re; sys.path.append(sys.argv[1]); from capstone import Cs,CS_ARCH_ARM,CS_MODE_ARM
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/2_btstack','rb').read()
F=dict(sdp_query=0x1d582c,rf_owned=0x20724c,cmgr_remote=0x2525d8,rf_register=0x24257c,rf_open=0x242028,rf_accept=0x241ea0,rf_disconnect=0x241f5c,rf_send=0x241d5c,rf_max_payload=0x241bd8,cmgr_register=0x2534dc,cmgr_create_link=0x253494,cmgr_remove_link=0x2530c8)
for n,a in F.items():
    acc=[];calls=[]
    for x in md.disasm(d[a-0x100000:a-0x100000+0x300],a):
        t=x.op_str
        m=re.search(r'\[(r\d+|sb|sl|fp|ip), #(0x[0-9a-f]+|\d+)\]',t)
        if m and x.mnemonic.startswith(('ldr','str')): acc.append(f'{x.mnemonic[:5]}+{int(m[2],0):#x}')
        if x.mnemonic in('add','movw') and '#' in t and 'sp' not in t: acc.append(f'{x.mnemonic} {t.split("#")[1]}')
        if x.mnemonic=='bl': calls.append(t[1:])
        if x.mnemonic in('pop','ldm') and 'pc' in t: break
    print(f'{n:17}',' '.join(dict.fromkeys(acc)))
