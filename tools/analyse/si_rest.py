import sys,struct,os
sys.path.append(os.path.expanduser('~/.local/lib/python3.10/site-packages'))
from capstone import *
d=open('mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/b5_smartphone_integrator','rb').read()
shoff,=struct.unpack_from('<I',d,32); es,n,si=struct.unpack_from('<HHH',d,46)
S=[struct.unpack_from('<10I',d,shoff+i*es) for i in range(n)]
nm=lambda s:d[S[si][4]+s[0]:d.index(b'\0',S[si][4]+s[0])].decode()
T=[s for s in S if nm(s)=='.text'][0]
print('symtab',any(s[1]==2 for s in S))
md=Cs(CS_ARCH_ARM,CS_MODE_ARM)
def W(a): return struct.unpack_from('<I',d,T[4]+a-T[3])[0]
end=T[3]+T[5]
def show(a,k=14):
    for i in md.disasm(d[T[4]+a-T[3]:T[4]+a-T[3]+4*k],a): print('   %x %s %s'%(i.address,i.mnemonic,i.op_str))
def find(label,cond,maxn=8,k=12):
    H=[a for a in range(T[3],end-64,4) if cond(a)]
    print('==',label,len(H),[hex(x) for x in H[:maxn]])
    for a in H[:3]: show(a,k)
is_push=lambda w:(w&0xffff0000)==0xe92d0000
def win(a,k): return [W(a+4*i) for i in range(k)]
# connect: cmp r2,#3 ; push
find('connect',lambda a:(W(a)&0xfff0ffff)==0xe3500003 and is_push(W(a+4)) and any((x&0x0fff0000)==0x08bd0000 and x>>28==8 for x in win(a,6)))
# get_state: movw rX ; ldr rX,[r0,rX] ; cmp rX,#8
find('get_state',lambda a:(W(a)&0xfff00000)==0xe3000000 and (W(a+4)&0xffff0ff0)==0xe7900000 and (W(a+8)&0xfff0ffff)==0xe3500008,k=10)
# Schalter ueber cmp r1,#3 + addls pc
find('switch_r1_3',lambda a:W(a)==0xe3510003 and W(a+4)==0x908ff101 and any(is_push(W(a-4*j)) for j in range(1,5)),k=12)
# Schleife ueber Geraeteliste +0x180
find('dev_loop',lambda a:(W(a)&0xffff0fff)==0xe5900180 and is_push(W(a+4)) ,k=14)
print('#### 2')
# Umfeld der belegten Funktionen auflisten
def funcs(lo,hi):
    for a in range(lo,hi,4):
        if is_push(W(a)) or is_push(W(a+4)) and (W(a)&0xfe1f0000)==0xe41f0000: pass
    return [a for a in range(lo,hi,4) if is_push(W(a))]
find('cmp3_push',lambda a:(W(a)&0xfff0ffff)==0xe3500003 and any(is_push(W(a+4*j)) for j in (-1,1,2)) and any((x>>28)==8 for x in win(a,5)),maxn=20,k=10)
# switch ueber 8 Zustaende: cmp rX,#8 ; addls/movwls mit ldrb-Rueckgabe
find('get_state2',lambda a:(W(a)&0xfff0ffff)==0xe3500008 and (W(a+4)>>28)==9 and any(x==0xe12fff1e for x in win(a,9)),maxn=20,k=10)
for a in range(0x167800,0x168000,4):
    if is_push(W(a)): print('fn',hex(a),['%08x'%x for x in win(a-4,6)])
