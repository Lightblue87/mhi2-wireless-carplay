#!/bin/sh
# karte.sh - haelt altscreen_render am Laufen: er nimmt das zweite Bild von CarPlay (Kartenansicht)
# auf 127.0.0.1:17111 an und zeichnet es ins Kombi. Gestartet und beendet von hmi_waechter.sh.
# Der Zeichner beendet sich nach jeder CarPlay-Sitzung selbst (Ende 0) und wird sofort neu gestartet;
# nach einem Fehler erst nach 5 s, nach fuenf Fehlern in Folge erst nach 5 Minuten.
trap '' 1
PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/usr/bin:${PATH:-}
export PATH
Z=${Z:-/mnt/app/root/hmi-zusatz}
APP=${APP:-/mnt/app}
PERS=${PERS:-/mnt/persist/carplay}
TMPD=${TMPD:-/tmp}
SHM=${SHM:-/dev/shmem}
melde() { echo "[wcp-hmi] +${SECONDS:-?}s Karte: $*" >> "$TMPD/wcp_hmi.log" 2>/dev/null; }
MS=${MS:-/mnt/app/root/hooks/wcp_merken.sh}
if [ -f "$MS" ]; then . "$MS"; else merk() { :; }; fi
R=""
ende() { trap - 2 15; [ -n "$R" ] && kill "$R" 2>/dev/null; rm -f "$SHM/altscreen_live"; exit 0; }
trap ende 2 15
an() { [ -f "$PERS/hmi_dauer" ] && [ -f "$APP/altscreen_inject" ] && [ ! -f "$PERS/karte_aus" ]; }
cd "$Z/bin" || exit 1
F=0; G=0
while an; do
    "$Z/bin/altscreen_render" --listen < /dev/null > /dev/null 2>&1 &
    R=$!
    wait "$R"; rc=$?
    R=""
    # Ohne Zeichner darf das Kombi nicht auf der leeren Kartenansicht stehen bleiben
    rm -f "$SHM/altscreen_live"
    # Endet der Zeichner mitten im Begruessungsbild, wuerde dessen Merkdatei die Navi-Pfeile dauerhaft sperren
    rm -f "$SHM/altscreen_intro"
    if [ "$rc" = 0 ]; then
        F=0; G=$((G+1))
        [ $((G%10)) = 0 ] && sleep 2
        continue
    fi
    F=$((F+1)); melde "Zeichner beendet mit $rc ($F)"
    W=1; [ "$F" -ge 5 ] && { W=60; F=0; merk Karte "Zeichenprogramm 5 mal mit Fehler $rc beendet, 5 Minuten Pause"; }
    while [ "$W" -gt 0 ] && an; do sleep 5; W=$((W-1)); done
done
ende
