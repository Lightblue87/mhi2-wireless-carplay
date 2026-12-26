import sys,os,struct,re,pickle
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
P='/tmp/bt_ins.pkl'
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/2_btstack','rb').read()
if os.path.exists(P): ins=pickle.load(open(P,'rb'))
else:
    md=Cs(CS_ARCH_ARM,CS_MODE_ARM); md.skipdata=True
    sh=[struct.unpack_from('<10I',d,struct.unpack_from('<I',d,32)[0]+40*i) for i in range(struct.unpack_from('<H',d,48)[0])]
    ss=sh[struct.unpack_from('<H',d,50)[0]]
    tx=[s for s in sh if d[ss[4]+s[0]:].split(b'\0')[0]==b'.text'][0]
    ins=[(i.address,i.mnemonic+' '+i.op_str) for i in md.disasm(d[tx[4]:tx[4]+tx[5]],tx[3])]
    pickle.dump(ins,open(P,'wb'))
idx={a:k for k,(a,_) in enumerate(ins)}
def ctx(k,b=4,a=5): return ' ; '.join(t for _,t in ins[max(0,k-b):k+a])
