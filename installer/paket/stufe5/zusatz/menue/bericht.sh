#!/bin/sh
# bericht.sh - erstellt ein Protokoll und legt es auf die SD-Karte oder den USB-Stick (Ordner CarPlay_Protokolle).
# Ohne Datentraeger bleibt es in /mnt/persist/carplay/protokoll.txt und wird beim naechsten Mal mitkopiert.
#   bericht.sh            Protokoll erstellen
#   bericht.sh leeren     Fehlerspeicher leeren
trap '' 1 2
PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/usr/bin:${PATH:-}
export PATH
Z=${Z:-/mnt/app/root/hmi-zusatz}
PERS=${PERS:-/mnt/persist/carplay}
TMPD=${TMPD:-/tmp}
MEDIEN=${MEDIEN:-"/net/mmx/fs/sda0 /net/mmx/fs/sda1 /net/mmx/fs/sdb0 /net/mmx/fs/sdb1 /fs/sda0 /fs/sda1 /fs/sdb0 /fs/sdb1 /fs/usb0_0 /fs/usb1_0 /net/mmx/fs/usb0_0 /net/mmx/fs/usb1_0"}
if [ "${1:-}" = leeren ]; then
    rm -f "$PERS/fehler.log" "$PERS/protokoll.txt" 2>/dev/null
    if [ -f "$PERS/fehler.log" ]; then echo "!! Der Fehlerspeicher liess sich nicht leeren."; exit 1; fi
    echo "Der Fehlerspeicher ist leer."; echo "Jetzt mit der Back-Taste zurueck."; exit 0
fi
groesse() { set -- $(ls -l "$1" 2>/dev/null); G=${5:-0}; case "$G" in ''|*[!0-9]*) G=0 ;; esac; }
echo "Protokoll wird erstellt, bitte warten ..."
P=$TMPD/wcp_protokoll.txt
SRC_DIR=/kein/ordner LOG=$P sh "$Z/menue/protokoll.sh" > /dev/null 2>&1
groesse "$P"
if [ "$G" -lt 500 ]; then echo "!! Das Protokoll liess sich nicht erstellen."; exit 1; fi
Q=$G
for d in $MEDIEN; do
    [ -d "$d" ] || continue
    mount -uw "$d" 2>/dev/null
    mkdir -p "$d/CarPlay_Protokolle" 2>/dev/null
    [ -d "$d/CarPlay_Protokolle" ] || continue
    n=1; while [ -f "$d/CarPlay_Protokolle/protokoll_$n.txt" ] && [ "$n" -lt 200 ]; do n=$((n+1)); done
    o=$d/CarPlay_Protokolle/protokoll_$n.txt
    cp "$P" "$o" 2>/dev/null; sync; groesse "$o"
    [ "$G" = "$Q" ] || { rm -f "$o" 2>/dev/null; continue; }
    if [ -f "$PERS/protokoll.txt" ]; then
        cp "$PERS/protokoll.txt" "$d/CarPlay_Protokolle/protokoll_${n}_vom_MMI.txt" 2>/dev/null && rm -f "$PERS/protokoll.txt" && sync
    fi
    rm -f "$P"
    echo "FERTIG: CarPlay_Protokolle/protokoll_$n.txt ($Q Byte)"
    echo "Liegt auf der SD-Karte oder dem USB-Stick. Zugangsdaten, Adressen, Namen und"
    echo "Titel sind entfernt. Vor dem Weitergeben trotzdem kurz durchsehen."
    echo "Jetzt mit der Back-Taste zurueck."
    exit 0
done
# kein Datentraeger: gekuerzt auf dem MMI behalten (wenig Platz dort)
_c=0; while IFS= read -r z; do _c=$((_c+1)); done < "$P"
_a=1; if [ "$_c" -gt 1400 ]; then _a=$((_c-1200)); fi
if sed -n -e '1,200p' "$P" 2>/dev/null > "$PERS/protokoll.neu" && { [ "$_a" -le 200 ] && _a=201; sed -n "$_a,\$p" "$P" >> "$PERS/protokoll.neu"; } && mv "$PERS/protokoll.neu" "$PERS/protokoll.txt"; then
    sync; echo "Keine beschreibbare SD-Karte gefunden. Das Protokoll liegt vorerst auf dem MMI."
    echo "Karte einstecken und den Eintrag noch einmal waehlen, dann wird es mitkopiert."
    echo "Jetzt mit der Back-Taste zurueck."; rm -f "$P"; exit 0
fi
rm -f "$PERS/protokoll.neu" 2>/dev/null
echo "!! Keine SD-Karte gefunden und kein Platz auf dem MMI."; exit 1
