#!/bin/sh
# stufe1b.sh - tauscht btstack gegen die geaenderte Fassung (AKTION=einbau) oder
# stellt das Original wieder her (AKTION=rueckweg). Wireless CarPlay MHI2 (K3346).
#
# Es wird genau EINE Datei des Geraets veraendert: /mnt/app/eso/bin/apps/btstack.
# Daneben entsteht die Sicherungskopie btstack.wcp-stock; eine zweite Kopie des
# Originals kommt auf die Karte (mod/wcp/sicherung_geraet/); zusaetzlich liegt das
# Original aus der Sicherung vom 24.12. als mod/wcp/btstack.stock auf der Karte. Jede Datei wird vor
# und nach jedem Schritt per SHA-256 geprueft. Der Tausch selbst ist ein
# Umbenennen (mv) im selben Ordner. Wirksam wird er erst nach einem Neustart.
set -u

PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/sbin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin:${PATH:-}
export PATH
SRC_DIR=${SRC_DIR:-.}
LOG=${LOG:-/tmp/wcp_stufe1b.log}
AKTION=${AKTION:-}
BT=${BT:-/mnt/app/eso/bin/apps/btstack}
APP=${APP:-/mnt/app}
KARTE=${KARTE:-}
SICH=$BT.wcp-stock
NEU=$BT.wcp-neu
TMP=$BT.wcp-tmp
LISTE=$SRC_DIR/stufe1a.lst
KSICH=$SRC_DIR/sicherung_geraet
SUM=/tmp/wcp_sum

say() { echo "$@"; echo "$@" >> "$LOG" 2>/dev/null; }
# Hinweis: "stop" ist in der ksh des Geraets ein Alias und darf kein Funktionsname sein.
abbruch() { say "!! $*"; say "!! ABBRUCH."; say ""; say "Zustand von btstack: $(zustand)"; exit 1; }
soll() { SOLL_G=""; SOLL_H=""; while read -r n g h; do if [ "$n" = "$1" ]; then SOLL_G=$g; SOLL_H=$h; fi; done < "$LISTE"; }
sha() { [ -f "$1" ] || { echo ""; return; }; set -- $("$SUM" "$1" 2>/dev/null); echo "${1:-}"; }
ist() { soll "$2"; [ -n "$SOLL_H" ] && [ "$(sha "$1")" = "$SOLL_H" ]; }   # ist <datei> <name>
zustand() {
    if ist "$BT" btstack.stock; then echo "ORIGINAL"
    elif ist "$BT" btstack.neu; then echo "GEAENDERT"
    elif ist "$BT" btstack.alt; then echo "ALT"
    else echo "UNBEKANNT"; fi
}

: > "$LOG" 2>/dev/null
say "=== Wireless CarPlay MHI2 - Stufe 1b: btstack, Aktion: ${AKTION:-keine} ==="
case "$AKTION" in einbau|rueckweg) ;; *) say "!! AKTION muss einbau oder rueckweg sein"; exit 1 ;; esac
for f in stufe1a.lst wcp_sum btstack.neu; do [ -f "$SRC_DIR/$f" ] || { say "!! $SRC_DIR/$f fehlt"; exit 1; }; done
[ -f "$BT" ] || { say "!! $BT fehlt"; exit 1; }
cp "$SRC_DIR/wcp_sum" "$SUM" && chmod 755 "$SUM" || { say "!! /tmp nicht beschreibbar"; exit 1; }
set -- $("$SUM" "$LISTE" 2>/dev/null)
_x=${1:-}
[ "${#_x}" = 64 ] || { say "!! Pruefprogramm laeuft nicht"; exit 1; }
if [ "$AKTION" = einbau ]; then
    ist "$SRC_DIR/btstack.neu" btstack.neu || { say "!! btstack.neu auf der Karte ist beschaedigt"; exit 1; }
fi

Z=$(zustand)
say "btstack auf dem Geraet vorher: $Z"

if [ "$AKTION" = einbau ]; then
    [ "$Z" = GEAENDERT ] && { say "Schon eingebaut - nichts zu tun."; exit 0; }
    # ALT = die erste geaenderte Fassung (25.12.2026, mit dem Ausrichtungsfehler);
    # sie wird durch die berichtigte ersetzt. Das Original muss dafuer als
    # gepruefte Sicherung vorliegen.
    [ "$Z" = ORIGINAL ] || [ "$Z" = ALT ] || abbruch "btstack ist weder das Original noch eine bekannte geaenderte Fassung"
    # freier Platz auf /mnt/app (KB, vierte Spalte der letzten df-Zeile)
    FREI=0
    df -k "$APP" 2>/dev/null > /tmp/wcp_df.txt
    while read -r a b c d e; do case "$d" in ''|*[!0-9]*) ;; *) FREI=$d ;; esac; done < /tmp/wcp_df.txt
    say "frei auf $APP: $FREI KB"
    [ "$FREI" -ge 8000 ] || abbruch "zu wenig Platz auf $APP (weniger als 8000 KB)"
    # Karte beschreibbar machen und das Original dort sichern, BEVOR etwas getauscht wird
    [ -n "$KARTE" ] && mount -uw "$KARTE" 2>/dev/null
    mkdir -p "$KSICH" 2>/dev/null
    if [ "$Z" = ORIGINAL ]; then
        if ! ist "$KSICH/btstack.stock" btstack.stock; then
            cp "$BT" "$KSICH/btstack.tmp" 2>/dev/null && sync
            ist "$KSICH/btstack.tmp" btstack.stock && mv "$KSICH/btstack.tmp" "$KSICH/btstack.stock" && sync
            rm -f "$KSICH/btstack.tmp" 2>/dev/null
        fi
        ist "$KSICH/btstack.stock" btstack.stock || abbruch "Sicherung auf der Karte nicht moeglich (Karte schreibgeschuetzt?) - nichts geaendert"
        say "Sicherung auf der Karte: mod/wcp/sicherung_geraet/btstack.stock (geprueft)"
    else
        ist "$KSICH/btstack.stock" btstack.stock || ist "$SRC_DIR/btstack.stock" btstack.stock || abbruch "kein geprueftes Original auf der Karte - nichts geaendert"
        say "Original auf der Karte vorhanden (geprueft)"
    fi
    mount -uw "$APP" 2>/dev/null
    rm -f "$NEU" "$TMP" 2>/dev/null
    if [ -f "$SICH" ]; then
        ist "$SICH" btstack.stock || abbruch "vorhandene Kopie $SICH ist nicht das Original - nichts geaendert"
    elif [ "$Z" = ORIGINAL ]; then
        cp "$BT" "$SICH" || { rm -f "$SICH"; abbruch "Kopie $SICH konnte nicht angelegt werden - nichts geaendert"; }
        ist "$SICH" btstack.stock || { rm -f "$SICH"; abbruch "Kopie $SICH fehlerhaft - nichts geaendert"; }
    else
        if ist "$KSICH/btstack.stock" btstack.stock; then QO=$KSICH/btstack.stock; else QO=$SRC_DIR/btstack.stock; fi
        cp "$QO" "$SICH" || { rm -f "$SICH"; abbruch "Kopie $SICH konnte nicht angelegt werden - nichts geaendert"; }
        ist "$SICH" btstack.stock || { rm -f "$SICH"; abbruch "Kopie $SICH fehlerhaft - nichts geaendert"; }
    fi
    say "Sicherung auf dem Geraet: $SICH (geprueft)"
    cp "$SRC_DIR/btstack.neu" "$NEU" && chmod 777 "$NEU" || { rm -f "$NEU"; abbruch "geaenderte Datei konnte nicht kopiert werden - nichts geaendert"; }
    ist "$NEU" btstack.neu || { rm -f "$NEU"; abbruch "geaenderte Datei nach dem Kopieren fehlerhaft - nichts geaendert"; }
    mv "$NEU" "$BT" || { rm -f "$NEU"; abbruch "Umbenennen fehlgeschlagen - nichts geaendert"; }
    sync
    if ist "$BT" btstack.neu; then
        sync
        say "btstack auf dem Geraet nachher: GEAENDERT (geprueft)"
        say ""
        say "EINGEBAUT. Wirksam nach einem Neustart des MMI."
        say "Zurueck zum Original: Markierung STUFE_1B_RUECKWEG auf die Karte, Skript erneut starten."
        exit 0
    fi
    say "!! Pruefung nach dem Tausch fehlgeschlagen - stelle das Original wieder her"
    cp "$SICH" "$TMP" && chmod 777 "$TMP" && ist "$TMP" btstack.stock && mv "$TMP" "$BT"; sync
    rm -f "$TMP" 2>/dev/null
    if ist "$BT" btstack.stock; then abbruch "Tausch rueckgaengig gemacht, btstack ist wieder das Original"; fi
    abbruch "Wiederherstellen des Originals ist NICHT gelungen. MMI NICHT ausschalten. Markierung STUFE_1B_RUECKWEG setzen und das Skript erneut starten"
fi

# ---- rueckweg ----
if [ "$Z" = ORIGINAL ]; then
    mount -uw "$APP" 2>/dev/null
    rm -f "$NEU" "$TMP" 2>/dev/null
    if [ -f "$SICH" ] && ist "$SICH" btstack.stock; then rm -f "$SICH"; say "Kopie $SICH entfernt."; fi
    sync
    say "btstack ist das Original - nichts zurueckzustellen."
    exit 0
fi
[ "$Z" = UNBEKANNT ] && say "Achtung: btstack ist keine der bekannten Fassungen; es wird durch das Original vom 24.12. ersetzt."
QUELLE=""
if ist "$SICH" btstack.stock; then QUELLE=$SICH
elif ist "$KSICH/btstack.stock" btstack.stock; then QUELLE=$KSICH/btstack.stock
elif ist "$SRC_DIR/btstack.stock" btstack.stock; then QUELLE=$SRC_DIR/btstack.stock
fi
[ -n "$QUELLE" ] || abbruch "keine gueltige Sicherung gefunden (Geraet, Kartensicherung, Kartenoriginal)"
say "Quelle: $QUELLE (geprueft)"
mount -uw "$APP" 2>/dev/null
rm -f "$NEU" "$TMP" 2>/dev/null
cp "$QUELLE" "$TMP" && chmod 777 "$TMP" || { rm -f "$TMP"; abbruch "Kopieren fehlgeschlagen - btstack unveraendert"; }
ist "$TMP" btstack.stock || { rm -f "$TMP"; abbruch "Kopie fehlerhaft - btstack unveraendert"; }
mv "$TMP" "$BT" || { rm -f "$TMP"; abbruch "Umbenennen fehlgeschlagen - btstack unveraendert"; }
sync
ist "$BT" btstack.stock || abbruch "btstack ist nach dem Zurueckstellen nicht das Original"
[ -f "$SICH" ] && rm -f "$SICH"
sync
say "btstack auf dem Geraet nachher: ORIGINAL (geprueft)"
say ""
say "ZURUECKGESTELLT. Wirksam nach einem Neustart des MMI."
exit 0
