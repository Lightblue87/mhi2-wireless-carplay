"""Fuegt die Seite carplay_drahtlos_karte in M.I.B.s Launcher-*.esd auf der SD-Karte ein (vor PATCH AIO) oder erneuert sie.
Aufruf: einfuegen.py <esd-Ordner der Karte>. Legt einmal Launcher-*.esd.orig an."""
import os,re,shutil,sys
H=os.path.dirname(os.path.abspath(__file__)); S=open(H+'/seite.esd','rb').read(); Z=sys.argv[1]
for n in ('Launcher-sda0.esd','Launcher-MHIG-sda0.esd'):
    p=Z+'/'+n; d=open(p,'rb').read()
    if not os.path.exists(p+'.orig'): open(p+'.orig','wb').write(d)
    d=re.sub(rb'#{91}\r\n#\r\n# Main[^\r]*WCP-BEGIN.*?# WCP-END\r\n\r\n?',b'',d,flags=re.S)
    m=re.search(rb'\r\nscreen patch_unit_aio ',d); assert m,n
    i=d.rfind(b'#'*91+b'\r\n#\r\n',0,m.start()); assert 0<m.start()-i<600
    open(p,'wb').write(d[:i]+S+d[i:]); print(n,len(d),'->',len(d)+len(S))
