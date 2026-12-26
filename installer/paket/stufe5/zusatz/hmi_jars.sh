#!/bin/sh
# hmi_jars.sh - wird von lsd.sh vor jedem Start der Audi-Oberflaeche aufgerufen und gibt die
# Zusatz-Jars aus ("a.jar:b.jar") oder nichts. Nichts = die Oberflaeche startet wie ab Werk.
# Notausstieg ohne Bedienung: Jeder Start mit Zusaetzen zaehlt hmi_versuche hoch; erst wenn die
# Oberflaeche nachweislich laeuft (hmi_waechter.sh), geht der Zaehler auf 0. Solange die Zusaetze
# noch nie erfolgreich gelaufen sind, genuegt EIN misslungener Start, danach drei in Folge.
# Im Zweifel (Datei fehlt, falsche Groesse, Zaehler unlesbar oder nicht schreibbar): nichts ausgeben.
PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/usr/bin:${PATH:-}
export PATH
Z=${Z:-/mnt/app/root/hmi-zusatz}
PERS=${PERS:-/mnt/persist/carplay}
TMPD=${TMPD:-/tmp}
LOG=$TMPD/wcp_hmi.log
melde() { echo "[wcp-hmi] $*" >> "$LOG" 2>/dev/null; }
MS=${MS:-/mnt/app/root/hooks/wcp_merken.sh}
if [ -f "$MS" ]; then . "$MS"; else merk() { :; }; fi
[ -f "$PERS/hmi_dauer" ] || exit 0
[ -f "$Z/jars.lst" ] || { melde "Liste fehlt - Werkszustand"; merk Oberflaeche "Dateiliste fehlt, Zusaetze nicht geladen" >/dev/null 2>&1; exit 0; }
V=""; [ -f "$PERS/hmi_versuche" ] && IFS= read -r V < "$PERS/hmi_versuche"
case "$V" in [0-9]) ;; *) melde "Zaehler unlesbar - Werkszustand"; exit 0 ;; esac
G=1; [ -f "$PERS/hmi_bewaehrt" ] && G=3
if [ "$V" -ge "$G" ]; then melde "$V misslungene Starts - Werkszustand"; echo 1 > "$TMPD/wcp_hmi_gesperrt"; merk Oberflaeche "$V Fehlstart(s) mit Zusaetzen, normale Audi-Oberflaeche gestartet" >/dev/null 2>&1; exit 0; fi
L=""
while read -r n g m; do
    [ -n "$n" ] || continue
    # dritte Spalte: Teil aus dem Auswahlmenue; abgewaehlt = nicht laden
    [ -n "${m:-}" ] && [ -f "$PERS/aus_$m" ] && continue
    f=$Z/jars/$n; [ -f "$f" ] || { melde "$n fehlt - Werkszustand"; merk Oberflaeche "$n fehlt, Zusaetze nicht geladen" >/dev/null 2>&1; exit 0; }
    set -- $(ls -l "$f" 2>/dev/null)
    [ "${5:-}" = "$g" ] || { melde "$n hat falsche Groesse - Werkszustand"; merk Oberflaeche "$n ist beschaedigt, Zusaetze nicht geladen" >/dev/null 2>&1; exit 0; }
    if [ -n "$L" ]; then L=$L:$f; else L=$f; fi
done < "$Z/jars.lst"
[ -n "$L" ] || exit 0
# lsd.sh laesst NavActiveIgnore.jar mit Zusaetzen weg, weil rgd_hook.jar dieselben Klassen ersetzt. Ohne
# Abbiegehinweise gehoert sie wieder dazu.
N=${LSDJARS:-/mnt/app/eso/hmi/lsd/jars}/NavActiveIgnore.jar
if [ -f "$PERS/aus_pfeile" ] && [ -f "$N" ]; then L=$L:$N; fi
W=$((V+1))
echo "$W" > "$PERS/hmi_versuche" 2>/dev/null
X=""; IFS= read -r X < "$PERS/hmi_versuche"
[ "$X" = "$W" ] || { melde "Zaehler nicht schreibbar - Werkszustand"; exit 0; }
sync
rm -f "$TMPD/wcp_hmi_bereit" 2>/dev/null
[ -f "$TMPD/wcp_hmi_bereit" ] && { melde "altes Lebenszeichen nicht loeschbar - Werkszustand"; exit 0; }
[ -f "$Z/hmi_waechter.sh" ] || { melde "Waechter fehlt - Werkszustand"; exit 0; }
sh "$Z/hmi_waechter.sh" < /dev/null > /dev/null 2>&1 &
melde "Start mit Zusaetzen, Versuch $W"
echo "$L"
exit 0
