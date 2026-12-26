"""Baut wcp_bus.jar: die gemeinsamen Klassen com/mhi2/carplay/framework/* aus coverart_hook.jar (top11r, GPL).
Steht im Klassenpfad zuletzt und zaehlt nur, wenn weder rgd_hook.jar noch coverart_hook.jar geladen ist.
Aufruf: bus.py <coverart_hook.jar> <wcp_bus.jar>"""
import sys,zipfile
D=(2026,12,26,12,0,0)
a=zipfile.ZipFile(sys.argv[1])
with zipfile.ZipFile(sys.argv[2],'w') as z:
    for n in ['META-INF/MANIFEST.MF']+sorted(n for n in a.namelist() if n.startswith('com/mhi2/carplay/framework/') and n.endswith('.class')):
        d=a.read(n) if n.endswith('.class') else b'Manifest-Version: 1.0\r\n\r\n'
        if n.endswith('.class'): assert d[7]<=48
        i=zipfile.ZipInfo(n,D); i.compress_type=8; z.writestr(i,d)
