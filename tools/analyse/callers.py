import sys,os,struct
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
L='repos/mib2q-carplay-rgi/deploy/smartphone_integrator/smartphone_integrator'
M='mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/b5_smartphone_integrator'
d=open(L if sys.argv[1]=='L' else M,'rb').read(); t=int(sys.argv[2],0); pre=int(sys.argv[3]); post=int(sys.argv[4]); lim=int(sys.argv[5]) if len(sys.argv)>5 else 4
def ins(a):
    i=next(md.disasm(d[a-0x100000:a-0x100000+4],a),None); return (i.mnemonic+' '+i.op_str) if i else '?'
n=0
for a in range(0x119000,0x1b0000,4):
    if ins(a) in (f'bl #{t:#x}',f'b #{t:#x}'):
        n+=1
        if n<=lim:
            print('---',hex(a))
            for x in range(a-4*pre,a+4*post+4,4): print(hex(x),ins(x))
print('Aufrufer',n)
