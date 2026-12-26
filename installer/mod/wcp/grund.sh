#!/bin/sh
# grund.sh - nennt den naechsten Schritt fuer den Eintrag "Wireless CarPlay einbauen / entfernen" im
# M.I.B.-Menue. Liest nur. Letzte Zeile der Ausgabe: SCHRITT <Markierung> oder ENDE. Rueckgabe 1 = nicht moeglich.
set -u
PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/sbin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin:${PATH:-}
export PATH
SRC_DIR=${SRC_DIR:-.}
R=${R:-}
APP=$R/mnt/app
PERS=$R/mnt/persist/carplay
SUM=${SUM:-}
if [ -z "$SUM" ]; then SUM=/tmp/wcp_sumg; cp "$SRC_DIR/wcp_sum" "$SUM" && chmod 755 "$SUM" || { echo "!! Pruefprogramm nicht kopierbar"; exit 1; }; fi
sha() { [ -f "$1" ] || { echo ""; return; }; set -- $("$SUM" "$1" 2>/dev/null); echo "${1:-}"; }
ist() {   # ist <datei> <liste> <name>
    _h=""; while read -r n g h; do [ "$n" = "$3" ] && _h=$h; done < "$SRC_DIR/$2"
    [ -n "$_h" ] && [ "$(sha "$1")" = "$_h" ]
}
TRAIN=""
for f in "$R/net/rcc/mnt/efs-persist/SWDL/CachedTrain.txt" "$R/mnt/efs-persist/SWDL/CachedTrain.txt"; do
    if [ -f "$f" ]; then IFS= read -r TRAIN < "$f"; break; fi
done
BT=$APP/eso/bin/apps/btstack; SI=$APP/eso/bin/apps/smartphone_integrator
if ist "$BT" stufe1a.lst btstack.stock; then B=original; elif ist "$BT" stufe1a.lst btstack.neu; then B=neu; elif ist "$BT" stufe1a.lst btstack.alt; then B=alt; else B=unbekannt; fi
if ist "$SI" stufe3.lst si.stock; then S=original; elif ist "$SI" stufe3.lst si_startup || ist "$SI" stufe3.lst si_startup.alt1; then S=starter; else S=unbekannt; fi
K=nein; [ -f "$APP/root/hooks/libcarplay_hook.so" ] && K=ja
D=nein; [ -f "$PERS/si_dauer" ] && D=ja
Z=nein; { [ -d "$APP/root/hmi-zusatz" ] || [ -f "$PERS/hmi_dauer" ]; } && Z=ja
echo "Dieses MMI: ${TRAIN:-Firmware nicht lesbar}"
case "${1:-}" in
einbau)
    case "$TRAIN" in
        MHI2_*_AUG22_K3346*) ;;
        *) echo "!! Dieses Paket passt nur zu MHI2_ER_AUG22_K3346 (MU1438) - nichts geaendert."; exit 1 ;;
    esac
    [ "$B" = unbekannt ] && { echo "!! Das Bluetooth-Programm ist keine bekannte Fassung - nichts geaendert."; exit 1; }
    [ "$S" = unbekannt ] && { echo "!! Der Smartphone-Dienst ist keine bekannte Fassung - nichts geaendert."; exit 1; }
    if [ "$B" != neu ]; then echo "Schritt 1 von 4: Bluetooth-Programm"; echo "SCHRITT STUFE_1B_EINBAU"
    elif [ "$S" = original ]; then echo "Schritt 2 von 4: Starter fuer den Smartphone-Dienst"; echo "SCHRITT STUFE_3A_EINBAU"
    elif [ "$K" = nein ]; then echo "Schritt 3 von 4: CarPlay-Modul und Startkette"; echo "SCHRITT STUFE_3B_EINBAU"
    elif [ "$D" = nein ]; then echo "Schritt 4 von 4: einschalten"; echo "SCHRITT STUFE_4_EINBAU"
    else echo "VOLLSTAENDIG: Wireless CarPlay ist eingebaut und eingeschaltet."; echo "ENDE"; fi ;;
entfernen)
    if [ "$Z" = ja ]; then echo "Zuerst die Zusaetze der Oberflaeche"; echo "SCHRITT STUFE_5_RUECKWEG"
    elif [ "$S" != original ]; then echo "Smartphone-Dienst zurueck auf das Original"; echo "SCHRITT STUFE_3A_RUECKWEG"
    elif [ "$K" = ja ]; then echo "CarPlay-Modul und Startkette entfernen"; echo "SCHRITT STUFE_3B_RUECKWEG"
    elif [ "$B" != original ]; then echo "Bluetooth-Programm zurueck auf das Original"; echo "SCHRITT STUFE_1B_RUECKWEG"
    else echo "VOLLSTAENDIG: Wireless CarPlay ist entfernt."; echo "ENDE"; fi ;;
*) echo "!! einbau oder entfernen angeben"; exit 1 ;;
esac
exit 0
