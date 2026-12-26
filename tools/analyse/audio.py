import sys,os
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/3_libairplay.so','rb').read()
for start,size in ((0x1fcd4,752),(0x201e0,128)):
    print('==',hex(start))
    for i in md.disasm(d[start:start+size],start):
        if i.mnemonic.startswith(('ldr','str','add','sub','bl','mov','push')): print(hex(i.address),i.mnemonic,i.op_str)
