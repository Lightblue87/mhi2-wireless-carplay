#!/bin/bash
# Baut wcp_tasten.jar und carplay_hooks.jar (Merkmalliste um de.wcp.tasten.Tasten erweitert).
# Aufruf: bauen.sh <Arbeitsordner>   (braucht java; Uebersetzer ist tools/java/ecj.jar)
set -e
W=$(cd "$(dirname "$0")" && pwd); P=$(cd "$W/../../.." && pwd); H=${1:?Arbeitsordner}; T="$P/repos/mhi2-aug22-carplay"
rm -rf "$H/hz"; mkdir -p "$H/hz"/{cls,tools,mod,src,jt,j,out}; B="$H/hz"
cp "$P/arbeit/java/MU1438-base.jar" "$B/j/base.jar"; cp "$T/bin/rgd_hook.jar" "$T/bin/carplay_hooks.jar" "$B/j/"; cp "$P/tools/java/ecj.jar" "$B/j/"; cp "$P/arbeit/port_mhi2/toolchain/java/"asm*.jar "$B/j/"
cp "$T"/src/carplay_hooks/java/com/mhi2/hooks/*.java "$B/src/"; sed -i 's/"com.mhi2.keys.ConsoleKeys"}/"com.mhi2.keys.ConsoleKeys", "de.wcp.tasten.Tasten"}/' "$B/src/CarplayHooks.java"; grep -q 'de.wcp.tasten.Tasten"}' "$B/src/CarplayHooks.java"
cp -r "$W/src/de" "$B/src/"; cp "$W/TastenPatch.java" "$B/"; ASM=$B/j/asm-9.7.jar:$B/j/asm-tree-9.7.jar:$B/j/asm-analysis-9.7.jar
java -jar "$B/j/ecj.jar" -nowarn -source 1.4 -target 1.4 -encoding UTF-8 -cp "$B/j/base.jar:$B/j/rgd_hook.jar" -bootclasspath "$B/j/base.jar" -d "$B/cls" "$B/src"
java -jar "$B/j/ecj.jar" -nowarn -source 11 -target 11 -cp "$ASM" -d "$B/tools" "$B/TastenPatch.java"
java -cp "$B/tools:$ASM" TastenPatch "$B/j/base.jar" "$B/mod"
cp -r "$B/cls/de" "$B/mod/de" "$B/jt/"
python3 - "$B" <<'PY'
import zipfile,os,sys
B=sys.argv[1]; D=(2026,12,26,12,0,0)
def auf(z,n,d):
    if n.endswith('.class'): assert d[7]<=48 and d[6]==0,(n,d[7])
    i=zipfile.ZipInfo(n,D); i.compress_type=8; z.writestr(i,d)
with zipfile.ZipFile(B+'/out/wcp_tasten.jar','w') as z:
    auf(z,'META-INF/MANIFEST.MF',b'Manifest-Version: 1.0\r\n\r\n')
    for d,_,fs in sorted(os.walk(B+'/jt')):
        for f in sorted(fs): p=os.path.join(d,f); auf(z,os.path.relpath(p,B+'/jt'),open(p,'rb').read())
a=zipfile.ZipFile(B+'/j/carplay_hooks.jar')
with zipfile.ZipFile(B+'/out/carplay_hooks.jar','w') as z:
    for i in a.infolist():
        if i.is_dir(): continue
        d=a.read(i)
        if i.filename=='com/mhi2/hooks/CarplayHooks.class': d=open(B+'/cls/com/mhi2/hooks/CarplayHooks.class','rb').read()
        auf(z,i.filename,d)
PY
python3 "$P/tools/java_linkage.py" "$B/out/wcp_tasten.jar" "$B/j/base.jar" "$B/out/carplay_hooks.jar" "$B/j/rgd_hook.jar" | grep 'nicht aufloesbar'
sha256sum "$B"/out/*.jar | cut -c1-20
