"""Schreibt stufe3b.lst und stufe5.lst neu (Name Groesse SHA-256) und meldet Aenderungen."""
import hashlib,os,shutil,sys
I=os.path.dirname(os.path.abspath(__file__))+'/paket/'
h=lambda p:hashlib.sha256(open(p,'rb').read()).hexdigest()
def z(p,n): return (n,os.path.getsize(p),h(p))
def alt(f): return {l.split()[0]:l.split()[2] for l in open(f) if l.strip()} if os.path.exists(f) else {}
def schreib(f,L):
    a=alt(f)
    for n,g,s in L:
        if a.get(n)!=s: print(os.path.basename(f),'neu/geaendert:',n)
    open(f,'w').write(''.join('%s %d %s\n'%t for t in L))
b=I+'stufe3b/'; schreib(b+'stufe3b.lst',[z(b+n,n) for n in ['hooks/'+x for x in sorted(os.listdir(b+'hooks'))]+['smartphone_integrator.original.json','smartphone_integrator.stufe3b.json','wcp_sum']])
c=I+'stufe5/'
shutil.copyfile(os.path.dirname(I[:-1])+'/mod/wcp/stufe4.sh',c+'zusatz/menue/protokoll.sh')   # dieselbe Fassung fuer das Geraet
J=['wcp_karte.jar','rgd_hook.jar','touch_cursor.jar','carplay_hooks.jar','wcp_tasten.jar','coverart_hook.jar','pdc_hook.jar','wcp_klima.jar','wcp_frist.jar','wcp_bus.jar']
T={'wcp_karte.jar':'pfeile','rgd_hook.jar':'pfeile','touch_cursor.jar':'zeiger','coverart_hook.jar':'cover','pdc_hook.jar':'pdc','wcp_klima.jar':'klima'}   # Teil im Auswahlmenue
assert sorted(J)==sorted(os.listdir(c+'zusatz/jars'))
open(c+'zusatz/jars.lst','w').write(''.join(('%s %d %s'%(j,os.path.getsize(c+'zusatz/jars/'+j),T.get(j,''))).rstrip()+'\n' for j in J))
N=['lsd.sh.stock','lsd.sh.wcp']+['zusatz/'+x for x in ['jars.lst','hmi_jars.sh','hmi_waechter.sh','karte.sh']]+['zusatz/menue/'+x for x in sorted(os.listdir(c+'zusatz/menue'))]+['zusatz/jars/'+j for j in J]+['zusatz/bin/'+x for x in sorted(os.listdir(c+'zusatz/bin'))]
schreib(c+'stufe5.lst',[z(c+n,n) for n in N]+[z(b+'hooks/libcarplay_hook.so','modul')])
