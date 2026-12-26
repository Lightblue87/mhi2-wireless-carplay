import sys,os,struct,re
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
L='repos/mib2q-carplay-rgi/deploy/smartphone_integrator/smartphone_integrator'
M='mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/b5_smartphone_integrator'
def scan(path,pat,ctx=3,lim=12,names={}):
    d=open(path,'rb').read(); n=0
    for a in range(0x119000,0x1b0000,4):
        i=next(md.disasm(d[a-0x100000:a-0x100000+4],a),None)
        if i and re.search(pat,i.mnemonic+' '+i.op_str):
            n+=1
            if n>lim: continue
            out=[]
            for x in range(a-4*ctx,a+4*ctx+4,4):
                j=next(md.disasm(d[x-0x100000:x-0x100000+4],x),None)
                t=f'{j.mnemonic} {j.op_str}' if j else '?'
                if j and j.mnemonic=='bl':
                    tt=int(j.op_str[1:],0); t+=' ;'+names.get(tt,'')
                out.append(('>' if x==a else ' ')+t)
            print(hex(a),' | '.join(out))
    print('Treffer',n)
if __name__=='__main__':
    which,pat=sys.argv[1],sys.argv[2]
    NL={0x169984:'remove_phone',0x183678:'publish',0x17f2b8:'kick',0x12584c:'event',0x165390:'connect'}
    NM={0x1682e0:'remove_phone',0x185b44:'publish',0x181950:'kick',0x12af5c:'event',0x16546c:'connect'}
    scan(L if which=='L' else M,pat,int(sys.argv[3]) if len(sys.argv)>3 else 3,int(sys.argv[4]) if len(sys.argv)>4 else 12,NL if which=='L' else NM)
