import sys,os,struct,re
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/b5_smartphone_integrator','rb').read()
ins={}
for a in range(0x119000,0x1b0000,4):
    w=d[a-0x100000:a-0x100000+4]
    if len(w)<4: break
    i=next(md.disasm(w,a),None)
    if i: ins[a]=f'{i.mnemonic} {i.op_str}'
def func(a):
    while a>0x119000 and not ins.get(a,'').startswith('push'): a-=4
    return a
def calls(t): return [a for a,s in ins.items() if s in (f'bl #{t:#x}',f'b #{t:#x}')]
def show(a,n=14,m=4):
    print('---',hex(a),'in',hex(func(a)))
    for x in range(a-4*n,a+4*m,4): print(hex(x),ins.get(x))
for t in (0x185b44,0x17e178,0x1682e0,0x16546c):
    c=calls(t); print(hex(t),'callers',[hex(x) for x in c][:8])
    if c: show(c[0],10,1)
print('cc4-like', sorted({s.split('#')[-1].rstrip(']') for s in ins.values() if re.search(r'ldr r\d+, \[r\d+, #0xc[a-f0-9]{2}\]$',s)}))
