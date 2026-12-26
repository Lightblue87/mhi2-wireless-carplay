import sys,os,struct,re
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
L='repos/mib2q-carplay-rgi/deploy/smartphone_integrator/smartphone_integrator'
M='mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/b5_smartphone_integrator'
def run(path,gs):
    d=open(path,'rb').read()
    def ins(a):
        i=next(md.disasm(d[a-0x100000:a-0x100000+4],a),None); return (i.mnemonic+' '+i.op_str) if i else '?'
    def fstart(a):
        while (struct.unpack_from('<I',d,a-0x100000)[0]>>16)!=0xe92d and not ins(a).startswith('push'): a-=4
        return a
    for a in range(0x119000,0x1b0000,4):
        s=ins(a)
        if s in (f'bl #{gs:#x}',f'b #{gs:#x}'):
            seq=[ins(x) for x in range(a+4,a+44,4)]
            vt=[m.group(1) for q in seq for m in [re.match(r'ldr \w+, \[\w+, #(0x[0-9a-f]+|\d+)\]$',q)] if m]
            print(hex(a),'in',hex(fstart(a)),'|',' ; '.join(seq[:9]))
run(L if sys.argv[1]=='L' else M,int(sys.argv[2],0))
