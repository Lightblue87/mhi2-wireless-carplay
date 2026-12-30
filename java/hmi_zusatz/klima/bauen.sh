#!/bin/bash
# Baut wcp_klima.jar und prueft es. Aufruf: bauen.sh <leerer Arbeitsordner>
set -e
W=$(cd "$(dirname "$0")" && pwd); P=$(cd "$W/../../../.." && pwd); H=${1:?Arbeitsordner}; mkdir -p "$H"/{cls,tools,test,lauf}
J="$P/tools/java/ecj.jar"; T="$P/arbeit/port_mhi2/toolchain/java"; cp "$P/arbeit/java/MU1438-base.jar" "$H/base.jar"; cp "$T"/asm*.jar "$H/"; A=$H/asm-9.7.jar:$H/asm-tree-9.7.jar
java -jar "$J" -nowarn -source 1.4 -target 1.4 -encoding UTF-8 -cp "$H/base.jar" -bootclasspath "$H/base.jar" -d "$H/cls" "$W/src"
java -jar "$J" -nowarn -source 11 -target 11 -cp "$A" -d "$H/tools" "$W/KlimaBau.java"
java -cp "$H/tools:$A" KlimaBau "$H/base.jar" "$H/cls"
java -jar "$J" -nowarn -source 1.8 -target 1.8 -encoding UTF-8 -cp "$H/cls:$H/base.jar" -d "$H/test" "$W/test"
java -cp "$H/test:$H/cls:$H/base.jar" de.wcp.klima.KlimaTest "$H/lauf"
python3 - "$H" <<'PY'
import zipfile,os,sys
H=sys.argv[1]
with zipfile.ZipFile(H+'/wcp_klima.jar','w') as z:
    def auf(n,d):
        i=zipfile.ZipInfo(n,(2026,12,30,12,0,0)); i.compress_type=8; z.writestr(i,d)
    auf('META-INF/MANIFEST.MF',b'Manifest-Version: 1.0\r\n\r\n')
    for d,_,fs in sorted(os.walk(H+'/cls')):
        for f in sorted(fs):
            p=os.path.join(d,f); b=open(p,'rb').read(); assert b[7]<=48 and b[6]==0,(f,b[7])
            assert not any(x in b for x in (b'setAircon',b'showAircon',b'cancelAircon')),f
            auf(os.path.relpath(p,H+'/cls'),b)
PY
python3 "$P/tools/java_linkage.py" "$H/wcp_klima.jar" "$H/base.jar" | grep -i aufloesbar
