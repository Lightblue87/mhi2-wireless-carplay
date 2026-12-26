#!/usr/bin/env python3
"""Linkage-Pruefung: Lukas carplay_hook.jar gegen die Stock-Klassen einer Firmware.
Aufruf: java_linkage.py <hook.jar> <stock.jar> [weitere jars/ordner...]
Nur lesend. Prueft Klassen-, Methoden- und Feldverweise (mit Vererbung)."""
import sys,struct,zipfile,os,io,collections
def parse(b):
    if b[:4]!=b'\xca\xfe\xba\xbe': return None
    n=struct.unpack_from('>H',b,8)[0]; cp=[None]*n; o=10; i=1
    while i<n:
        t=b[o]
        if t==1:
            l=struct.unpack_from('>H',b,o+1)[0]; cp[i]=(1,b[o+3:o+3+l].decode('utf8','replace')); o+=3+l
        elif t in(3,4): o+=5
        elif t in(5,6): o+=9; i+=1
        elif t in(7,8,16,19,20): cp[i]=(t,struct.unpack_from('>H',b,o+1)[0]); o+=3
        elif t in(9,10,11,12,17,18): cp[i]=(t,)+struct.unpack_from('>HH',b,o+1); o+=5
        elif t==15: o+=4
        else: raise ValueError(t)
        i+=1
    u=lambda k:cp[k][1]
    cls=lambda k:u(cp[k][1])
    acc,this,sup,ni=struct.unpack_from('>HHHH',b,o); o+=8
    ifs=[cls(k) for k in struct.unpack_from('>%dH'%ni,b,o)]; o+=2*ni
    mem=[]
    for kind in 'fm':
        c=struct.unpack_from('>H',b,o)[0]; o+=2; s={}
        for _ in range(c):
            a,nm,ds,ac=struct.unpack_from('>HHHH',b,o); o+=8
            for _ in range(ac):
                l=struct.unpack_from('>I',b,o+2)[0]; o+=6+l
            s[(u(nm),u(ds))]=a
        mem.append(s)
    refs=set()
    for e in cp:
        if not e: continue
        if e[0] in(9,10,11):
            nt=cp[e[2]]; refs.add(('f' if e[0]==9 else 'm',cls(e[1]),u(nt[1]),u(nt[2])))
        elif e[0]==7:
            c=u(e[1])
            while c.startswith('['): c=c[1:]
            if c.startswith('L'): c=c[1:-1]
            if len(c)>1: refs.add(('c',c,'',''))
    return dict(name=cls(this),sup=cls(sup) if sup else None,ifs=ifs,acc=acc,f=mem[0],m=mem[1],refs=refs)
def load(path,idx,raw=None):
    paths=[]
    if os.path.isdir(path):
        for r,_,fs in os.walk(path):
            paths+=[os.path.join(r,f) for f in fs if f.endswith(('.jar','.zip')) and not f.startswith('._')]
    else: paths=[path]
    for p in sorted(paths):
        try: z=zipfile.ZipFile(p)
        except Exception: continue
        for n in z.namelist():
            if n.endswith('.class'):
                try: c=parse(z.read(n))
                except Exception: c=None
                if c and c['name'] not in idx:
                    idx[c['name']]=c
    return idx
def find(idx,owner,kind,name,desc,seen=None):
    seen=seen or set()
    if owner in seen: return None
    seen.add(owner); c=idx.get(owner)
    if not c: return 'unbekannt'
    if (name,desc) in c[kind]: return True
    for p in ([c['sup']] if c['sup'] else [])+c['ifs']:
        r=find(idx,p,kind,name,desc,seen)
        if r: return r
    return None
def shape(c): return (c['sup'],tuple(sorted(c['ifs'])),tuple(sorted(c['f'].items())),tuple(sorted(c['m'].items())))
if __name__=='__main__':
    hook=load(sys.argv[1],{}); stock={}
    for p in sys.argv[2:]: load(p,stock)
    print('Hook-Klassen',len(hook),'Stock-Klassen',len(stock))
    idx=dict(stock); idx.update(hook)
    miss=collections.defaultdict(set); nref=0
    for c in hook.values():
        for k,o,n,d in c['refs']:
            if o in hook: continue
            nref+=1
            if k=='c':
                if o not in stock: miss[o].add(('Klasse fehlt','',c['name']))
            else:
                r=find(idx,o,k,n,d)
                if r is not True:
                    miss[o].add(('Klasse fehlt' if o not in stock else ('Methode fehlt' if k=='m' else 'Feld fehlt'),n+d,c['name']))
    print('Externe Verweise',nref,'davon nicht aufloesbar',sum(len(v) for v in miss.values()),'in',len(miss),'Klassen')
    for o in sorted(miss):
        for t,s,w in sorted(miss[o]): print(' ',t,o,s,'<-',w)
    rep=[n for n in hook if n in stock]
    print('Ersetzte Stock-Klassen (Name in beiden):',len(rep))
    import pickle
    pickle.dump({n:shape(stock[n]) for n in rep},open(os.environ.get('SHAPE_OUT','/dev/null'),'wb'))
    print('Hook-Klassen ohne Stock-Gegenstueck (neu):',len(hook)-len(rep))
