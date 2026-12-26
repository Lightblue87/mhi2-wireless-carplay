# Aufruf im Projektordner: python3 -B signaturen_pruefen.py (fuehrt Parser aus repos/mib2q-carplay-rgi/deploy/binpatch aus, nur lesend)
import sys,struct
sys.path.insert(0,'repos/mib2q-carplay-rgi/deploy/binpatch')
import btstack_patcher as b, si_wireless_patcher as s
B='mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/'
for tag,path,sigs in (('BT','2_btstack',[(n,h) for n,_,h in b.BT_SIGS]),('SI','b5_smartphone_integrator',s.SI_SIGS)):
    raw=open(B+path,'rb').read(); e=b.parse_elf32(raw); ph=e[1]
    rx=[p for p in ph if p[0]==1][0]; lo,hi=rx[1],rx[1]+rx[4]
    print(tag,'PT_LOADs',len([p for p in ph if p[0]==1]),'etype',struct.unpack_from('<H',raw,16)[0],'base',hex(rx[2]))
    ok=0
    for n,h in sigs:
        r=b.find_masked_once(raw,h,lo,hi)
        full=len(h)//8
        best=next((k for k in range(full,2,-1) if b.find_masked_once(raw,h[:k*8],lo,hi)!=-1),0)
        if r>=0: ok+=1
        print(f'  {n:20} ' + (f'0x{rx[2]+r-lo:x}' if r>=0 else ('mehrfach' if r==-2 else 'fehlt')) + f'  Anfang passt {best}/{full} Woerter')
    print(tag,ok,'/',len(sigs))
