import sys,struct,re,binascii
sys.path.insert(0,'repos/mib2q-carplay-rgi/deploy/binpatch'); sys.path.append(sys.argv[1])
import si_wireless_patcher as s
from capstone import Cs,CS_ARCH_ARM,CS_MODE_ARM
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/b5_smartphone_integrator','rb').read()
rx=[p for p in s.parse_elf32(d)[1] if p[0]==1][0]; lo,size,va=rx[1],rx[4],rx[2]
cache={}
def tok(wb):
    if wb not in cache:
        x=next(md.disasm(wb,0),None)
        cache[wb]=(x.mnemonic,re.sub(r'#-?(0x)?[0-9a-f]+','#',re.sub(r'\b(r\d+|sb|sl|fp|ip)\b','R',x.op_str))) if x else ('?','')
    return cache[wb]
T=[tok(d[i:i+4]) for i in range(lo,lo+size-3,4)]
for name,h in s.SI_SIGS:
    b=binascii.unhexlify(h); S=[tok(b[i:i+4]) for i in range(0,len(b),4)]; n=len(S)
    sc=[]
    for i in range(len(T)-n):
        v=sum(2 if T[i+j]==S[j] else (1 if T[i+j][0]==S[j][0] else 0) for j in range(n))
        if v>=n: sc.append((v,i))
    sc.sort(reverse=True)
    top=[(f'0x{va+i*4:x}',v) for v,i in sc[:3]]
    clear = top and top[0][1]>=1.7*n and (len(top)<2 or top[0][1]-top[1][1]>=max(3,n//3))
    print(f'{name:18} max {2*n:3} {top}' + ('  <- klarer Kandidat' if clear else ''))
