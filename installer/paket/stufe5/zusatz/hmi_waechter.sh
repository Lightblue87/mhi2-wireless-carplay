#!/bin/sh
# hmi_waechter.sh - bestaetigt den Start der Oberflaeche mit Zusaetzen und haelt danach die beiden
# Zeichenprogramme am Laufen: maneuver_render (Navi-Pfeil im Kombi) und cursor_render (Zeiger).
# Die CarPlay-Karte im Kombi (altscreen_render) betreut karte.sh.
trap '' 1
PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/usr/bin:${PATH:-}
export PATH
Z=${Z:-/mnt/app/root/hmi-zusatz}
PERS=${PERS:-/mnt/persist/carplay}
TMPD=${TMPD:-/tmp}
APP=${APP:-/mnt/app}
WARTE=${WARTE:-400}
RUHE=${RUHE:-30}
LOG=$TMPD/wcp_hmi.log
PF=$TMPD/wcp_hmi_waechter.pid
FREI=$PERS/hmi_dauer
melde() { echo "[wcp-hmi] +${SECONDS:-?}s $*" >> "$LOG" 2>/dev/null; }
MS=${MS:-/mnt/app/root/hooks/wcp_merken.sh}
if [ -f "$MS" ]; then . "$MS"; else merk() { :; }; fi
lebt() { case "${1:-}" in ''|*[!0-9]*) return 1 ;; esac; kill -0 "$1" 2>/dev/null; }
oberflaeche() {   # laeuft die Java-Umgebung (j9) noch? Ohne lesbare Liste zaehlt das Lebenszeichen allein
    pidin arg > "$TMPD/wcp_hmi.p" 2>/dev/null
    _n=0
    while IFS= read -r z; do _n=$((_n+1)); case "$z" in *bin/j9*) return 0 ;; esac; done < "$TMPD/wcp_hmi.p"
    [ "$_n" -lt 5 ]
}
echo "$$" > "$PF"
I=0
while [ "$I" -lt "$WARTE" ] && [ ! -f "$TMPD/wcp_hmi_bereit" ]; do sleep 2; I=$((I+2)); done
if [ ! -f "$TMPD/wcp_hmi_bereit" ]; then melde "kein Lebenszeichen der Oberflaeche - Zaehler bleibt"; merk Oberflaeche "kein Lebenszeichen nach dem Start mit Zusaetzen"; exit 1; fi
melde "Oberflaeche zeigt einen Bildschirm"
sleep "$RUHE"
if ! oberflaeche; then melde "Oberflaeche laeuft nicht mehr - Zaehler bleibt"; merk Oberflaeche "kurz nach dem Start mit Zusaetzen beendet"; exit 1; fi
[ -f "$FREI" ] || exit 0
echo 0 > "$PERS/hmi_versuche" && : > "$PERS/hmi_bewaehrt" && sync && melde "Start bestaetigt, Zaehler auf 0"
rm -f "$TMPD/wcp_hmi.p"

LD_LIBRARY_PATH=/eso/lib:/mnt/app/eso/hmi/lib:/lib:/usr/lib:${LD_LIBRARY_PATH:-}:/mnt/app/root/lib-target:/mnt/app/armle/lib:/mnt/app/armle/usr/lib
export LD_LIBRARY_PATH
unset LD_PRELOAD
# Bildgroesse fuer den Zeiger: der Ring wird passend schmaler gezeichnet und ist auf dem Schirm rund
CP_BREITBILD=""
[ -f "$PERS/breitbild" ] && IFS= read -r CP_BREITBILD < "$PERS/breitbild"
export CP_BREITBILD
cd "$Z/bin" || exit 1
AN() {   # AN <programm>: startet es, setzt N
    "$Z/bin/$1" < /dev/null > /dev/null 2>&1 &
    N=$!
}
M=""; C=""; K=""; FM=0; FC=0; PM=0; PC=0
# Auswahl gilt ab dem Start: Zeichner nur fuer angewaehlte Teile
WM=1; [ -f "$PERS/aus_pfeile" ] && WM=0; WC=1; [ -f "$PERS/aus_zeiger" ] && WC=0
ende() { trap - 2 15; for p in "$M" "$C" "$K"; do [ -n "$p" ] && kill "$p" 2>/dev/null; done; rm -f "$PF"; exit 0; }
trap ende 2 15
while [ -f "$FREI" ]; do
    if [ -n "$M" ] && ! lebt "$M"; then wait "$M" 2>/dev/null; M=""; FM=$((FM+1)); [ "$FM" -le 5 ] && melde "maneuver_render beendet ($FM)"; [ $((FM%5)) = 0 ] && { PM=60; merk Abbiegehinweise "Zeichenprogramm $FM mal beendet"; }; fi
    if [ -n "$C" ] && ! lebt "$C"; then wait "$C" 2>/dev/null; C=""; FC=$((FC+1)); [ "$FC" -le 5 ] && melde "cursor_render beendet ($FC)"; [ $((FC%5)) = 0 ] && { PC=60; merk Zeiger "Zeichenprogramm $FC mal beendet"; }; fi
    if [ "$WM" = 1 ] && [ -z "$M" ]; then if [ "$PM" -gt 0 ]; then PM=$((PM-1)); else AN maneuver_render; M=$N; fi; fi
    if [ "$WC" = 1 ] && [ -z "$C" ]; then if [ "$PC" -gt 0 ]; then PC=$((PC-1)); else AN cursor_render; C=$N; fi; fi
    # Karte: karte.sh endet von selbst, wenn sie abgeschaltet wird
    if [ -n "$K" ] && ! lebt "$K"; then wait "$K" 2>/dev/null; K=""; fi
    if [ "$WM" = 1 ] && [ -z "$K" ] && [ -f "$APP/altscreen_inject" ] && [ ! -f "$PERS/karte_aus" ]; then sh "$Z/karte.sh" < /dev/null > /dev/null 2>&1 & K=$!; fi
    sleep 5
done
ende
