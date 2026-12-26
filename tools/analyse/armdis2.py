import sys,struct,subprocess,re
from capstone import *
path=sys.argv[1]; data=open(path,'rb').read()
# program headers
phoff,=struct.unpack_from('<I',data,28); phes,phn=struct.unpack_from('<HH',data,42)
segs=[]
for i in range(phn):
    t,off,va,pa,fs,ms,fl,al=struct.unpack_from('<8I',data,phoff+i*phes)
    if t==1: segs.append((va,off,fs))
def off(va):
    for v,o,s in segs:
        if v<=va<v+s: return o+va-v
def dis(va,n,thumb=False):
    md=Cs(CS_ARCH_ARM,CS_MODE_THUMB if thumb else CS_MODE_ARM)
    o=off(va)
    for k in range(0,n,4):
        r=list(md.disasm(data[o+k:o+k+4],va+k))
        if r: print('  %08x %-7s %s'%(r[0].address,r[0].mnemonic,r[0].op_str))
        else: print('  %08x .word   %08x'%(va+k,struct.unpack_from('<I',data,o+k)[0]))
if sys.argv[2]=='dis':
    dis(int(sys.argv[3],16),int(sys.argv[4]),len(sys.argv)>5)
elif sys.argv[2]=='callers':
    # plt addr of symbol via relocation -> scan for bl to plt stub
    rel=subprocess.run(['readelf','-rW',path],capture_output=True,text=True).stdout
    got={}
    for l in rel.splitlines():
        m=re.match(r'^([0-9a-f]{8})\s+\S+\s+R_ARM_JUMP_SLOT\s+\S+\s+(\S+)',l)
        if m: got[int(m.group(1),16)]=m.group(2)
    sec=subprocess.run(['readelf','-SW',path],capture_output=True,text=True).stdout
    m=re.search(r'\.plt\s+PROGBITS\s+([0-9a-f]+)\s+([0-9a-f]+)\s+([0-9a-f]+)',sec)
    pva,po,ps=[int(x,16) for x in m.groups()]
    md=Cs(CS_ARCH_ARM,CS_MODE_ARM); md.detail=True; stubs={}
    ins=list(md.disasm(data[po:po+ps],pva))
    for k in range(len(ins)-2):
        a,b,c=ins[k:k+3]
        if a.mnemonic=='add' and a.op_str.startswith('ip, pc') and b.mnemonic=='add' and c.mnemonic=='ldr':
            x=a.address+8+a.operands[2].imm+b.operands[2].imm+c.operands[1].mem.disp
            if x in got: stubs[a.address]=got[x]
    want={a:n for a,n in stubs.items() if sys.argv[3] in n}
    print({hex(a):n for a,n in want.items()})
    m=re.search(r'\.text\s+PROGBITS\s+([0-9a-f]+)\s+([0-9a-f]+)\s+([0-9a-f]+)',sec)
    tva,to,ts=[int(x,16) for x in m.groups()]
    for o in range(to,to+ts,4):
        w,=struct.unpack_from('<I',data,o)
        if (w>>24)&0xf==0xb and (w>>28)==0xe:
            d=w&0xffffff; d=d-(1<<24) if d&0x800000 else d
            tgt=tva+(o-to)+8+d*4
            if tgt in want: print('call %s at %08x'%(want[tgt],tva+o-to))
