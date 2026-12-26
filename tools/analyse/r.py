import sys,runpy
sys.path.insert(0,'repos/mib2q-carplay-rgi/deploy/binpatch')
import btstack_patcher as b, si_wireless_patcher as s
B='mmi_dateien/MMI_Dateien_fuer_Analyse/binaries_und_configs/'
for n,f,p in (('btstack',b.resolve_btstack,'2_btstack'),('si',s.resolve_si,'b5_smartphone_integrator')):
    try: r=f(open(B+p,'rb').read()); print(n,'OK',str(r)[:1500])
    except Exception as e: print(n,'FEHLER',type(e).__name__,e)
