#!/bin/bash
# Baut wcp_karte.jar (muss im Klassenpfad VOR rgd_hook.jar stehen). Aufruf: bauen.sh <leerer Arbeitsordner>
set -e
W=$(cd "$(dirname "$0")" && pwd); P=$(cd "$W/../../../.." && pwd); H=${1:?Arbeitsordner}; mkdir -p "$H"/{cls,tools}
B="$P/arbeit/java/MU1438-base.jar"; R="$P/repos/mhi2-aug22-carplay/bin/rgd_hook.jar"; J="$P/tools/java/ecj.jar"; T="$P/arbeit/port_mhi2/toolchain/java"
ASM=$T/asm-9.7.jar:$T/asm-tree-9.7.jar
java -jar "$J" -nowarn -source 1.4 -target 1.4 -encoding UTF-8 -cp "$R:$B" -bootclasspath "$R:$B" -d "$H/cls" "$W/src"
java -jar "$J" -nowarn -source 11 -target 11 -cp "$ASM" -d "$H/tools" "$W/KartePatch.java"
java -cp "$H/tools:$ASM" KartePatch "$R" "$H/cls"
python3 - "$H" <<'PY'
import zipfile,os,sys
H=sys.argv[1]
with zipfile.ZipFile(H+'/wcp_karte.jar','w') as z:
    def auf(n,d):
        i=zipfile.ZipInfo(n,(2026,12,26,12,0,0)); i.compress_type=8; z.writestr(i,d)
    auf('META-INF/MANIFEST.MF',b'Manifest-Version: 1.0\r\n\r\n')
    for d,_,fs in sorted(os.walk(H+'/cls')):
        for f in sorted(fs):
            p=os.path.join(d,f); b=open(p,'rb').read(); assert b[7]<=48,(f,b[7]); auf(os.path.relpath(p,H+'/cls'),b)
PY
python3 "$P/tools/java_linkage.py" "$H/wcp_karte.jar" "$B" "$R" | grep -i 'aufloesbar'
