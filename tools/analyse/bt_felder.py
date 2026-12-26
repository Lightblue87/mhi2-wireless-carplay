import sys,struct,os,re,collections
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/2_btstack','rb').read()
shoff,=struct.unpack_from('<I',d,32); es,n=struct.unpack_from('<HH',d,46)
S=[struct.unpack_from('<10I',d,shoff+i*es) for i in range(n)]
F={}
for s in S:
    if s[1] in(2,11):
        for o in range(s[4],s[4]+s[5],16):
            a,v,size,info=struct.unpack_from('<IIIB',d,o); p=S[s[6]][4]+a
            if v and size and info&15==2: F[d[p:d.index(b'\0',p)].decode()]=(v,size)
def off(v):
    for s in S:
        if s[2]&2 and s[1]!=8 and s[3]<=v<s[3]+s[5]: return s[4]+v-s[3]
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
def dis(n):
    v,z=F[n]; return list(md.disasm(d[off(v):off(v)+z],v))
if len(sys.argv)<2:
    print(len(F)); print([k for k in F if re.search(r'(?i)^(sdp|me|cmgr|ds_|sec)_?',k)][:150])
else:
    for n in sys.argv[1:]:
        print('==',n,hex(F[n][0]))
        for i in dis(n):
            if re.search(r'#(0xc|0xd|0x26|0x30|0x34)\b',i.op_str) and '[sp' not in i.op_str and 'sp,' not in i.op_str: print('  %x %s %s'%(i.address,i.mnemonic,i.op_str))
if len(sys.argv)<2: print([k for k in F if re.search(r'(?i)sdp|devicecontext|findremote|remdev|ME_GetBdAddr|MeMapBd',k)])
