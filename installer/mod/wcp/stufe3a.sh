#!/bin/sh
# stufe3a.sh - Smartphone-Dienst (smartphone_integrator, "SI") fuer Wireless CarPlay MHI2 (K3346).
#
# AKTION=einbau   legt den Starter an die Stelle des SI-Programms. Ohne Freigabe startet der
#                 Starter bei jedem Hochfahren das unveraenderte Original (Kopie im Ordner
#                 /mnt/app/root/si-wireless/stock). Verhalten des MMI bleibt gleich.
# AKTION=einmal   setzt eine Einmal-Freigabe: beim NAECHSTEN Start laeuft einmalig der angepasste
#                 SI mit Adapter, noch ohne drahtlose Geraete. Der Starter loescht die Freigabe
#                 vor dem Start; danach laeuft wieder das Original.
# AKTION=rueckweg stellt das SI-Programm wieder her und entfernt alle Zusatzdateien und Freigaben.
# AKTION=dauer    Stufe 4: tauscht den Starter gegen die aktuelle Fassung und setzt die Dauer-Freigabe.
#                 Der angepasste SI laeuft dann bei jedem Hochfahren. Nach vier Starts ohne stabilen
#                 Lauf startet von selbst wieder das Original (Zaehler si_versuche).
# AKTION=dauer_aus entfernt nur die Dauer-Freigabe; ab dem naechsten Hochfahren laeuft das Original.
# AKTION=status   liest nur.
# Jede Datei wird vor und nach jedem Schritt per SHA-256 geprueft; getauscht wird durch Umbenennen.
set -u

PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/sbin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin:${PATH:-}
export PATH
SRC_DIR=${SRC_DIR:-.}
LOG=${LOG:-/tmp/wcp_stufe3a.log}
AKTION=${AKTION:-}
SIB=${SIB:-/mnt/app/eso/bin/apps/smartphone_integrator}
APP=${APP:-/mnt/app}
DIR=${DIR:-/mnt/app/root/si-wireless}
PERS=${PERS:-/mnt/persist/carplay}
KARTE=${KARTE:-}
NEU=$SIB.wcp-neu
TMP=$SIB.wcp-tmp
POL=$PERS/wireless_policy.conf
LISTE=$SRC_DIR/stufe3.lst
KSICH=$SRC_DIR/sicherung_geraet
SUM=/tmp/wcp_sum

say() { echo "$@"; echo "$@" >> "$LOG" 2>/dev/null; }
abbruch() { say "!! $*"; say "!! ABBRUCH."; say ""; say "Zustand des SI-Programms: $(zustand)"; exit 1; }
soll() { SOLL_G=""; SOLL_H=""; while read -r n g h; do if [ "$n" = "$1" ]; then SOLL_G=$g; SOLL_H=$h; fi; done < "$LISTE"; }
sha() { [ -f "$1" ] || { echo ""; return; }; set -- $("$SUM" "$1" 2>/dev/null); echo "${1:-}"; }
ist() { soll "$2"; [ -n "$SOLL_H" ] && [ "$(sha "$1")" = "$SOLL_H" ]; }   # ist <datei> <name>
zustand() {
    if ist "$SIB" si.stock; then echo "ORIGINAL"
    elif ist "$SIB" si_startup; then echo "STARTER"
    elif ist "$SIB" si_startup.alt1; then echo "STARTER_ALT"
    else echo "UNBEKANNT"; fi
}
teile_ok() { ist "$DIR/stock/smartphone_integrator" si.stock && ist "$DIR/smartphone_integrator" si.wcp && ist "$DIR/libsi_adapter.so" libsi_adapter.so; }
pol_auto() {   # 0, 1 oder leer (keine Datei)
    _a=""
    if [ -f "$POL" ]; then while IFS= read -r z; do case "$z" in auto=*) _a=${z#auto=} ;; esac; done < "$POL"; fi
    echo "$_a"
}
freigaben() {
    [ -f "$PERS/si_versuche" ] && { IFS= read -r _v < "$PERS/si_versuche"; say "    Startzaehler: $_v"; }
    for f in si_einmal si_ohne_wlan si_dauer; do
        if [ -f "$PERS/$f" ]; then say "    Freigabe vorhanden: $f"; else say "    Freigabe nicht da:  $f"; fi
    done
}
einstellung() {
    # Der Dienst soll CarPlay nicht selbst starten, sondern auf die Bestaetigung am MMI
    # warten (auto=0). Nur dann laeuft die Oberflaeche denselben Weg wie mit Kabel.
    # Die Datei liest nur unser Zusatz, nie das Original.
    : > /tmp/wcp_pol.txt
    echo "version=1" >> /tmp/wcp_pol.txt; echo "wireless=1" >> /tmp/wcp_pol.txt; echo "usb=1" >> /tmp/wcp_pol.txt
    echo "auto=0" >> /tmp/wcp_pol.txt; echo "bt_guard=1" >> /tmp/wcp_pol.txt
    if [ -f "$POL" ]; then
        while IFS= read -r z; do case "$z" in last_used=*|known=*) echo "$z" >> /tmp/wcp_pol.txt ;; esac; done < "$POL"
    fi
    cp /tmp/wcp_pol.txt "$POL" 2>/dev/null; rm -f /tmp/wcp_pol.txt 2>/dev/null; sync
    [ "$(pol_auto)" = 0 ] || abbruch "Einstellung 'auf Bestaetigung warten' liess sich nicht schreiben - keine Freigabe gesetzt"
    say "Einstellung: CarPlay wartet auf die Bestaetigung am MMI"
}
lage() {
    say "SI-Programm: $(zustand)"
    for p in "$DIR/stock/smartphone_integrator:si.stock" "$DIR/smartphone_integrator:si.wcp" "$DIR/libsi_adapter.so:libsi_adapter.so"; do
        f=${p%%:*}; n=${p##*:}
        if [ ! -f "$f" ]; then say "    fehlt:   $f"
        elif ist "$f" "$n"; then say "    gleich:  $f"
        else say "    ANDERS:  $f"; fi
    done
    freigaben
}
original_zurueck() {   # stellt $SIB aus einer geprueften Quelle wieder her; 0 = gelungen
    Q=""
    if ist "$DIR/stock/smartphone_integrator" si.stock; then Q=$DIR/stock/smartphone_integrator
    elif ist "$KSICH/smartphone_integrator.stock" si.stock; then Q=$KSICH/smartphone_integrator.stock
    elif ist "$SRC_DIR/smartphone_integrator.stock" si.stock; then Q=$SRC_DIR/smartphone_integrator.stock
    fi
    [ -n "$Q" ] || return 1
    say "Quelle fuer das Original: $Q (geprueft)"
    rm -f "$TMP" 2>/dev/null
    cp "$Q" "$TMP" && chmod 777 "$TMP" && ist "$TMP" si.stock || { rm -f "$TMP"; return 1; }
    mv "$TMP" "$SIB" || { rm -f "$TMP"; return 1; }
    sync
    ist "$SIB" si.stock
}

: > "$LOG" 2>/dev/null
say "=== Wireless CarPlay MHI2 - Stufe 3a: Smartphone-Dienst, Aktion: ${AKTION:-keine} ==="
case "$AKTION" in einbau|einmal|einmal_wlan|dauer|dauer_aus|rueckweg|status) ;; *) say "!! AKTION muss einbau, einmal, einmal_wlan, dauer, dauer_aus, rueckweg oder status sein"; exit 1 ;; esac
for f in stufe3.lst wcp_sum; do [ -f "$SRC_DIR/$f" ] || { say "!! $SRC_DIR/$f fehlt"; exit 1; }; done
[ -f "$SIB" ] || { say "!! $SIB fehlt"; exit 1; }
cp "$SRC_DIR/wcp_sum" "$SUM" && chmod 755 "$SUM" || { say "!! /tmp nicht beschreibbar"; exit 1; }
set -- $("$SUM" "$LISTE" 2>/dev/null)
_x=${1:-}
[ "${#_x}" = 64 ] || { say "!! Pruefprogramm laeuft nicht"; exit 1; }

Z=$(zustand)
say "Vorher:"
lage

if [ "$AKTION" = status ]; then
    if command -v pidin >/dev/null 2>&1; then
        pidin -F "%a %N %A" 2>/dev/null > /tmp/wcp_p3.txt
        while IFS= read -r z; do case "$z" in *smartphone_integrator*|*si_startup*) say "    Prozess: $z" ;; esac; done < /tmp/wcp_p3.txt
    fi
    for f in /tmp/carplay_si_startup.log /tmp/carplay_si.pid /tmp/carplay_si_adapter.log /tmp/carplay_si.log; do
        [ -f "$f" ] || continue
        say "--- $f (letzte 40 Zeilen) ---"
        n=0; while IFS= read -r z; do n=$((n+1)); done < "$f"
        a=$((n-39)); [ "$a" -lt 1 ] && a=1
        sed -n "$a,\$p" "$f" 2>/dev/null | sed -e 's/\([0-9A-Fa-f][0-9A-Fa-f]:\)\{5\}[0-9A-Fa-f][0-9A-Fa-f]/xx:xx:xx:xx:xx:xx/g' -e 's/[Nn]ame[ :=].*/name <ausgelassen>/' | while IFS= read -r z; do say "    $z"; done
    done
    ls /tmp 2>/dev/null > /tmp/wcp_l3.txt
    while IFS= read -r z; do case "$z" in carplay*|si-*|si_*) say "    in /tmp: $z" ;; esac; done < /tmp/wcp_l3.txt
    say ""
    say "Nur gelesen, nichts geaendert."
    exit 0
fi

if [ "$AKTION" = einbau ]; then
    for f in si_startup smartphone_integrator.wcp libsi_adapter.so smartphone_integrator.stock; do [ -f "$SRC_DIR/$f" ] || { say "!! $SRC_DIR/$f fehlt"; exit 1; }; done
    ist "$SRC_DIR/si_startup" si_startup && ist "$SRC_DIR/smartphone_integrator.wcp" si.wcp && ist "$SRC_DIR/libsi_adapter.so" libsi_adapter.so && ist "$SRC_DIR/smartphone_integrator.stock" si.stock || { say "!! Dateien auf der Karte sind beschaedigt"; exit 1; }
    if [ "$Z" = STARTER ] && teile_ok; then say "Schon eingebaut - nichts zu tun."; exit 0; fi
    [ "$Z" = ORIGINAL ] || [ "$Z" = STARTER ] || abbruch "das SI-Programm ist weder das Original noch der Starter - nichts geaendert"
    FREI=0
    df -k "$APP" 2>/dev/null > /tmp/wcp_df.txt
    while read -r a b c d e; do case "$d" in ''|*[!0-9]*) ;; *) FREI=$d ;; esac; done < /tmp/wcp_df.txt
    say "frei auf $APP: $FREI KB"
    [ "$FREI" -ge 8000 ] || abbruch "zu wenig Platz auf $APP (weniger als 8000 KB)"
    # Original auf der Karte sichern, bevor etwas geaendert wird
    [ -n "$KARTE" ] && mount -uw "$KARTE" 2>/dev/null
    mkdir -p "$KSICH" 2>/dev/null
    if [ "$Z" = ORIGINAL ] && ! ist "$KSICH/smartphone_integrator.stock" si.stock; then
        cp "$SIB" "$KSICH/si.tmp" 2>/dev/null && sync
        ist "$KSICH/si.tmp" si.stock && mv "$KSICH/si.tmp" "$KSICH/smartphone_integrator.stock" && sync
        rm -f "$KSICH/si.tmp" 2>/dev/null
    fi
    ist "$KSICH/smartphone_integrator.stock" si.stock || abbruch "Sicherung auf der Karte nicht moeglich (Karte schreibgeschuetzt?) - nichts geaendert"
    say "Sicherung auf der Karte: mod/wcp/sicherung_geraet/smartphone_integrator.stock (geprueft)"
    mount -uw "$APP" 2>/dev/null
    rm -f "$NEU" "$TMP" 2>/dev/null
    # Freigaben entfernen: nach dem Einbau soll ausschliesslich das Original starten
    rm -f "$PERS/si_einmal" "$PERS/si_dauer" "$PERS/si_ohne_wlan" 2>/dev/null
    { [ -f "$PERS/si_einmal" ] || [ -f "$PERS/si_dauer" ]; } && abbruch "alte Freigaben lassen sich nicht entfernen - nichts geaendert"
    mkdir -p "$DIR/stock" 2>/dev/null
    [ -d "$DIR/stock" ] || abbruch "Ordner $DIR/stock konnte nicht angelegt werden - nichts geaendert"
    teil() {   # teil <quelle> <ziel> <name>
        ist "$2" "$3" && return 0
        rm -f "$2.tmp" 2>/dev/null
        cp "$1" "$2.tmp" && chmod 777 "$2.tmp" && ist "$2.tmp" "$3" && mv "$2.tmp" "$2" && sync
        rm -f "$2.tmp" 2>/dev/null
        ist "$2" "$3"
    }
    teil "$SRC_DIR/smartphone_integrator.stock" "$DIR/stock/smartphone_integrator" si.stock || abbruch "Kopie des Originals nach $DIR/stock fehlgeschlagen - SI-Programm unveraendert"
    teil "$SRC_DIR/smartphone_integrator.wcp" "$DIR/smartphone_integrator" si.wcp || abbruch "angepasster SI konnte nicht kopiert werden - SI-Programm unveraendert"
    teil "$SRC_DIR/libsi_adapter.so" "$DIR/libsi_adapter.so" libsi_adapter.so || abbruch "Adapter konnte nicht kopiert werden - SI-Programm unveraendert"
    say "Zusatzdateien in $DIR angelegt (geprueft)"
    if [ "$Z" = ORIGINAL ]; then
        cp "$SRC_DIR/si_startup" "$NEU" && chmod 777 "$NEU" || { rm -f "$NEU"; abbruch "Starter konnte nicht kopiert werden - SI-Programm unveraendert"; }
        ist "$NEU" si_startup || { rm -f "$NEU"; abbruch "Starter nach dem Kopieren fehlerhaft - SI-Programm unveraendert"; }
        mv "$NEU" "$SIB" || { rm -f "$NEU"; abbruch "Umbenennen fehlgeschlagen - SI-Programm unveraendert"; }
        sync
    fi
    if ist "$SIB" si_startup && teile_ok; then
        sync
        say "Nachher:"
        lage
        say ""
        say "EINGEBAUT. Wirksam nach einem Neustart des MMI. Ohne Freigabe startet weiter das Original."
        say "Zurueck: Markierung STUFE_3A_RUECKWEG auf die Karte, Skript erneut starten."
        exit 0
    fi
    say "!! Pruefung nach dem Einbau fehlgeschlagen - stelle das Original wieder her"
    if original_zurueck; then abbruch "Einbau rueckgaengig gemacht, das SI-Programm ist wieder das Original"; fi
    abbruch "Wiederherstellen des Originals ist NICHT gelungen. MMI NICHT ausschalten. Markierung STUFE_3A_RUECKWEG setzen und das Skript erneut starten"
fi

if [ "$AKTION" = einmal ] || [ "$AKTION" = einmal_wlan ]; then
    [ "$Z" = STARTER ] || [ "$Z" = STARTER_ALT ] || abbruch "der Starter ist nicht eingebaut - keine Freigabe gesetzt"
    teile_ok || abbruch "Zusatzdateien in $DIR fehlen oder sind veraendert - keine Freigabe gesetzt"
    mkdir -p "$PERS" 2>/dev/null
    [ -d "$PERS" ] || abbruch "$PERS laesst sich nicht anlegen - keine Freigabe gesetzt"
    rm -f "$PERS/si_dauer" 2>/dev/null
    [ -f "$PERS/si_dauer" ] && abbruch "Dauer-Freigabe laesst sich nicht entfernen - keine Freigabe gesetzt"
    if [ "$AKTION" = einmal ]; then
        : > "$PERS/si_ohne_wlan" 2>/dev/null
        [ -f "$PERS/si_ohne_wlan" ] || abbruch "$PERS ist nicht beschreibbar - keine Freigabe gesetzt"
    else
        # mit drahtlosen Geraeten: der Schalter "ohne WLAN" muss weg sein
        rm -f "$PERS/si_ohne_wlan" 2>/dev/null
        [ -f "$PERS/si_ohne_wlan" ] && abbruch "Schalter si_ohne_wlan laesst sich nicht entfernen - keine Freigabe gesetzt"
    fi
    if [ "$AKTION" = einmal_wlan ]; then
        einstellung
    fi
    # Probe: laesst sich eine Datei dort auch wieder loeschen? (das muss der Starter koennen)
    : > "$PERS/si_probe" 2>/dev/null; rm -f "$PERS/si_probe" 2>/dev/null
    [ -f "$PERS/si_probe" ] && { rm -f "$PERS/si_ohne_wlan" 2>/dev/null; abbruch "Dateien in $PERS lassen sich nicht loeschen - keine Freigabe gesetzt"; }
    : > "$PERS/si_einmal" 2>/dev/null
    sync
    [ -f "$PERS/si_einmal" ] || abbruch "Einmal-Freigabe konnte nicht angelegt werden"
    say "Nachher:"
    lage
    say ""
    say "EINMAL-FREIGABE GESETZT. Beim naechsten Start des MMI laeuft einmalig der angepasste"
    if [ "$AKTION" = einmal ]; then say "Smartphone-Dienst (ohne drahtlose Geraete). Beim uebernaechsten Start wieder das Original."
    else say "Smartphone-Dienst MIT drahtlosen Geraeten. Beim uebernaechsten Start wieder das Original."; fi
    exit 0
fi

if [ "$AKTION" = dauer_aus ]; then
    rm -f "$PERS/si_dauer" "$PERS/si_einmal" 2>/dev/null; sync
    [ -f "$PERS/si_dauer" ] && abbruch "Dauer-Freigabe laesst sich nicht entfernen"
    say "Nachher:"
    lage
    say ""
    say "AUSGESCHALTET. Ab dem naechsten Start des MMI laeuft wieder der Original-Smartphone-Dienst."
    exit 0
fi

if [ "$AKTION" = dauer ]; then
    case "$Z" in STARTER|STARTER_ALT) ;; *) abbruch "der Starter ist nicht eingebaut (erst Stufe 3a) - nichts geaendert" ;; esac
    teile_ok || abbruch "Zusatzdateien in $DIR fehlen oder sind veraendert - nichts geaendert"
    ist "$SRC_DIR/si_startup" si_startup || abbruch "Starter auf der Karte ist beschaedigt - nichts geaendert"
    [ -d "$PERS" ] || abbruch "$PERS fehlt - nichts geaendert"
    # Der Starter muss seinen Zaehler schreiben koennen, sonst liefe nur das Original
    echo 0 > "$PERS/si_versuche" 2>/dev/null
    _v=""; [ -f "$PERS/si_versuche" ] && IFS= read -r _v < "$PERS/si_versuche"
    [ "$_v" = 0 ] || abbruch "Startzaehler laesst sich nicht schreiben - nichts geaendert"
    rm -f "$PERS/si_einmal" "$PERS/si_ohne_wlan" 2>/dev/null
    { [ -f "$PERS/si_einmal" ] || [ -f "$PERS/si_ohne_wlan" ]; } && abbruch "alte Freigaben lassen sich nicht entfernen - nichts geaendert"
    einstellung
    if [ "$Z" = STARTER_ALT ]; then
        mount -uw "$APP" 2>/dev/null
        rm -f "$NEU" 2>/dev/null
        cp "$SRC_DIR/si_startup" "$NEU" && chmod 777 "$NEU" && ist "$NEU" si_startup || { rm -f "$NEU"; abbruch "neuer Starter konnte nicht kopiert werden - bisheriger bleibt"; }
        mv "$NEU" "$SIB" || { rm -f "$NEU"; abbruch "Umbenennen fehlgeschlagen - bisheriger Starter bleibt"; }
        sync
        if ! ist "$SIB" si_startup; then
            say "!! Pruefung nach dem Tausch fehlgeschlagen - stelle das Original wieder her"
            original_zurueck && abbruch "Tausch rueckgaengig gemacht, das SI-Programm ist wieder das Original"
            abbruch "Wiederherstellen ist NICHT gelungen. MMI NICHT ausschalten. Markierung STUFE_3A_RUECKWEG setzen und das Skript erneut starten"
        fi
        say "Starter ausgetauscht (geprueft)"
    fi
    : > "$PERS/si_dauer" 2>/dev/null; sync
    [ -f "$PERS/si_dauer" ] || abbruch "Dauer-Freigabe konnte nicht angelegt werden"
    say "Nachher:"
    lage
    say ""
    say "DAUERBETRIEB EINGESCHALTET. Wirksam ab dem naechsten Start des MMI, ohne SD-Karte."
    say "Ausschalten: Markierung STUFE_4_AUS auf die Karte, Skript starten, MMI neu starten."
    exit 0
fi

# ---- rueckweg ----
mount -uw "$APP" 2>/dev/null
rm -f "$PERS/si_einmal" "$PERS/si_dauer" "$PERS/si_ohne_wlan" "$PERS/si_versuche" "$POL" 2>/dev/null
rm -f "$NEU" "$TMP" 2>/dev/null
if [ "$Z" != ORIGINAL ]; then
    [ "$Z" = UNBEKANNT ] && say "Achtung: das SI-Programm ist keine der bekannten Fassungen; es wird durch das Original ersetzt."
    original_zurueck || abbruch "keine gueltige Sicherung gefunden oder Zurueckstellen fehlgeschlagen"
fi
ist "$SIB" si.stock || abbruch "das SI-Programm ist nach dem Zurueckstellen nicht das Original"
rm -f "$DIR/smartphone_integrator" "$DIR/libsi_adapter.so" "$DIR/stock/smartphone_integrator" "$DIR"/*.tmp "$DIR/stock"/*.tmp 2>/dev/null
rmdir "$DIR/stock" 2>/dev/null
rmdir "$DIR" 2>/dev/null
sync
say "Nachher:"
lage
[ -d "$DIR" ] && say "Hinweis: $DIR ist nicht leer und bleibt stehen."
{ [ -f "$PERS/si_einmal" ] || [ -f "$PERS/si_dauer" ]; } && abbruch "Freigaben liessen sich nicht entfernen"
say ""
say "ZURUECKGESTELLT. Wirksam nach einem Neustart des MMI."
exit 0
