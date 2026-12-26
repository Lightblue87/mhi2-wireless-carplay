import sys; sys.path.append(sys.argv[1]); from capstone import Cs,CS_ARCH_ARM,CS_MODE_ARM
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/2_btstack','rb').read()
for a,b in ((0x120e80,0x120ea0),(0x120f9c,0x121030)):
    print('---')
    for x in md.disasm(d[a-0x100000:b-0x100000],a): print(hex(x.address),x.mnemonic,x.op_str)
for x in md.disasm(d[0x20b98:0x21080],0x120b98):
    if x.mnemonic.startswith('b') and x.op_str.startswith('#') and int(x.op_str[1:],16) in range(0x120e40,0x120e5c): print('Sprung hinein:',hex(x.address),x.mnemonic,x.op_str)
