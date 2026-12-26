# Zusammenfassung einer Routine in dio_manager (MHI2): Aufrufe (mit PLT-Namen), Texte, Feldzugriffe.
# Aufruf: python3 tools/analyse/dio_fn.py <start> [max_befehle] [--voll]
import sys,os,struct,subprocess,re
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
P='mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/1_dio_manager'
d=open(P,'rb').read(); B=0x100000; GOT=0x19f2c0
def off(va): return va-B-0x1000 if va>=0x19b520 else va-B
def w(va): return struct.unpack_from('<I',d,off(va))[0]
rel={}
for l in subprocess.check_output(['readelf','-rW',P]).decode().splitlines():
    f=l.split()
    if len(f)>=5 and re.fullmatch(r'[0-9a-f]{8}',f[0]): rel[int(f[0],16)]=f[4]
dyn={}
for l in subprocess.check_output(['readelf','-Ws','--dyn-syms',P]).decode().splitlines():
    f=l.split()
    if len(f)>=8 and f[3]=='FUNC' and f[6]!='UND': dyn[int(f[1],16)]=f[7]
def demangle(n):
    try: return subprocess.check_output(['c++filt',n]).decode().strip()[:90]
    except Exception: return n
def plt(va):
    if not (0x1153c4<=va<0x1162cc): return None
    try:
        i=list(md.disasm(d[va-B:va-B+12],va))
        a=va+8+int(i[0].op_str.split('#')[1],0); a+=int(i[1].op_str.split('#')[1],0); a+=int(i[2].op_str.split('#')[1].rstrip(']!'),0)
        return rel.get(a)
    except Exception: return None
def name(t):
    n=plt(t) or dyn.get(t)
    return demangle(n) if n else ''
def text(va):
    if 0x1858c0<=va<0x19a470:
        s=d[va-B:va-B+80].split(b'\0')[0]
        if len(s)>2 and all(32<=c<127 for c in s): return s.decode()
start=int(sys.argv[1],0); n=int(sys.argv[2]) if len(sys.argv)>2 and not sys.argv[2].startswith('-') else 400
voll='--voll' in sys.argv
gotbase=None; a=start; cnt=0; reg={}
while cnt<n:
    i=next(md.disasm(d[a-B:a-B+4],a),None)
    if not i: break
    note=''
    m=re.match(r'(\w+), \[pc, #(0x[0-9a-f]+|\d+)\]',i.op_str)
    if i.mnemonic=='ldr' and m:
        v=w(a+8+int(m.group(2),0)); reg[m.group(1)]=v; note=f'={v:#x}'
    m=re.match(r'(\w+), pc, (\w+)$',i.op_str)
    if i.mnemonic=='add' and m and m.group(2) in reg:
        gotbase=(a+8+reg[m.group(2)])&0xffffffff; reg['GOT_'+m.group(1)]=gotbase; note=f'Basis {gotbase:#x}'
    m=re.match(r'(\w+), (\w+), (\w+)$',i.op_str)
    if i.mnemonic=='add' and m and ('GOT_'+m.group(2)) in reg and m.group(3) in reg:
        t=text((reg['GOT_'+m.group(2)]+reg[m.group(3)])&0xffffffff)
        if t: note=f'"{t}"'
    m=re.match(r'(\w+), \[(\w+), (\w+)\]$',i.op_str)
    if i.mnemonic=='ldr' and m and ('GOT_'+m.group(2)) in reg and m.group(3) in reg:
        s=(reg['GOT_'+m.group(2)]+reg[m.group(3)])&0xffffffff
        note=f'GOT {rel.get(s,hex(s))}'
    if i.mnemonic in('bl','b','blx','bne','beq') and i.op_str.startswith('#'):
        t=int(i.op_str[1:],0); nm=name(t)
        if nm or i.mnemonic=='bl': note=nm or ''
    if voll or note or i.mnemonic in('bl','blx') or re.search(r'\[r\d+, #0x[0-9a-f]{2,}\]',i.op_str):
        print(f'{a:#x} {i.mnemonic} {i.op_str}  {note}')
    if i.mnemonic=='pop' and 'pc' in i.op_str and cnt>8 and not voll: 
        print('  (Rücksprung)')
    a+=4; cnt+=1
