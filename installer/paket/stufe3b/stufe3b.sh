#!/bin/sh
# Offline vorbereitete MHI2-Stufe 3b. Startet keinen Dienst und setzt keine SI-Freigabe.
# SRC_DIR zeigt auf dieses Paket. TARGET_ROOT ist nur fuer den separaten Pruefstand.
set -u
umask 077
SRC_DIR=${SRC_DIR:-${0%/*}}
TARGET_ROOT=${TARGET_ROOT:-}
AKTION=${AKTION:-pruefung}
PATH=/proc/boot:/bin:/sbin:/usr/bin:/usr/sbin:/mnt/app/armle/usr/bin:${PATH:-}
export PATH
H=$TARGET_ROOT/mnt/app/root/hooks
B=$TARGET_ROOT/mnt/app/root/si-wireless/stufe3b
J=$TARGET_ROOT/mnt/system/etc/eso/production/smartphone_integrator.json
K=$SRC_DIR/sicherung_geraet_stufe3b
LISTE=$SRC_DIR/stufe3b.lst
SUM=${SUM:-}
abbruch() { echo "ABBRUCH: $*" >&2; exit 1; }
sha() { set -- $("$SUM" "$1" 2>/dev/null); echo "${1:-}"; }   # ohne printf (am Geraet nicht belegt)
gleich() { [ -f "$1" ] && [ ! -L "$1" ] && [ "$(sha "$1")" = "$2" ]; }
soll() {
    SOLL=
    while read -r n g h; do [ "$n" != "$1" ] || SOLL=$h; done < "$LISTE"
    [ -n "$SOLL" ]
}
paket_ok() {
    while read -r n g h; do
        case "$n" in hooks/*|smartphone_integrator.original.json|smartphone_integrator.stufe3b.json|wcp_sum) ;;
            *) return 1 ;; esac
        case "$n" in *..*|*//*) return 1 ;; esac
        gleich "$SRC_DIR/$n" "$h" || return 1
    done < "$LISTE"
}
schreibbar() {
    [ -n "$TARGET_ROOT" ] && return 0
    mount -uw /mnt/app && mount -uw /mnt/system
}
tauschen() {
    # Temporare Datei ist auf demselben realen Dateisystem wie das Ziel.
    [ ! -e "$2.wcp3b-neu" ] && [ ! -L "$2.wcp3b-neu" ] || return 1
    cp -p "$2" "$2.wcp3b-neu" && cat "$1" > "$2.wcp3b-neu" && gleich "$2.wcp3b-neu" "$3" &&
        mv "$2.wcp3b-neu" "$2" && gleich "$2" "$3"
}
pruefen() {
    gleich "$J" "$ORIGINAL" || abbruch 'SI-Konfiguration ist nicht das bekannte Original'
    [ ! -e "$H" ] && [ ! -L "$H" ] || abbruch 'hooks existiert; vorhandene Dateien bleiben erhalten'
    [ ! -e "$B" ] && [ ! -L "$B" ] || abbruch 'Stufe-3b-Sicherung existiert bereits'
    # Eine Kartensicherung aus einem frueheren Einbau ist zulaessig, wenn sie das Original enthaelt.
    if [ -e "$K" ] || [ -L "$K" ]; then
        [ -d "$K" ] && [ ! -L "$K" ] && gleich "$K/smartphone_integrator.original.json" "$ORIGINAL" ||
            abbruch 'Kartensicherung existiert, enthaelt aber nicht das Original'
    fi
    [ -d "${B%/*}" ] || abbruch 'Stufe 3a fehlt'
    for f in si_dauer si_einmal; do
        [ ! -e "$TARGET_ROOT/mnt/persist/carplay/$f" ] || abbruch 'SI-Freigabe vor Wartung entfernen'
    done
    # Keine laufende neue Sitzung waehrend eines Konfigurationswechsels.
    [ ! -S "$TARGET_ROOT/tmp/carplay_si_control.sock" ] || abbruch 'Adapter-Steuersocket vorhanden'
    if [ -z "$TARGET_ROOT" ]; then
        for pair in /mnt/app:16384 /mnt/system:128; do
            pf=${pair%:*}; need=${pair#*:}
            # vierte Spalte der letzten df-Zeile, ohne tail/awk (wie in Stufe 1b/3a)
            avail=
            df -k "$pf" 2>/dev/null > "${TMPDIR:-/tmp}/wcp_df3b.txt"
            while read -r _a _b _c _d _e; do case "$_d" in ''|*[!0-9]*) ;; *) avail=$_d ;; esac; done < "${TMPDIR:-/tmp}/wcp_df3b.txt"
            rm -f "${TMPDIR:-/tmp}/wcp_df3b.txt"
            case "$avail" in ''|*[!0-9]*) abbruch 'Freier Speicher nicht ermittelbar' ;; esac
            [ "$avail" -ge "$need" ] || abbruch "Zu wenig Platz: $pf"
        done
    fi
}
rueckweg() {
    # Vor jeder Aenderung alle Kollisionen pruefen; unbekannte Daten erhalten.
    if [ ! -e "$B" ] && [ ! -e "$H" ]; then
        gleich "$J" "$ORIGINAL" || return 1
        echo 'BEREITS ORIGINAL'; return 0
    fi
    [ -d "$B" ] && [ ! -L "$B" ] && [ -f "$B/angefangen" ] || return 1
    gleich "$B/smartphone_integrator.original.json" "$ORIGINAL" || return 1
    gleich "$J" "$ORIGINAL" || gleich "$J" "$KANDIDAT" || return 1
    [ ! -L "$H" ] || return 1
    # Fremde oder veraenderte Dateien im Hooks-Ordner halten den Rueckweg der Konfiguration
    # nicht auf: Die Werksdatei wird in jedem Fall wiederhergestellt, solche Dateien bleiben stehen.
    if [ -e "$J.wcp3b-neu" ] || [ -L "$J.wcp3b-neu" ]; then
        gleich "$J.wcp3b-neu" "$KANDIDAT" || gleich "$J.wcp3b-neu" "$ORIGINAL" || return 1
    fi
    schreibbar || return 1
    rm -f "$J.wcp3b-neu" || return 1
    if ! gleich "$J" "$ORIGINAL"; then
        tauschen "$B/smartphone_integrator.original.json" "$J" "$ORIGINAL" || return 1
    fi
    # Nur die oben vollstaendig geprueften eigenen Nutzdateien entfernen.
    FREMD=0
    if [ -d "$H" ]; then
        for p in "$H"/* "$H"/.[!.]* "$H"/..?*; do
            [ -e "$p" ] || [ -L "$p" ] || continue
            if [ -f "$p" ] && [ ! -L "$p" ] && soll "hooks/${p##*/}" && gleich "$p" "$SOLL"; then
                rm "$p" || return 1
            else
                FREMD=1; echo "Hinweis: bleibt stehen (fremd oder veraendert): hooks/${p##*/}"
            fi
        done
        [ "$FREMD" = 1 ] || rmdir "$H" || return 1
    fi
    rm -f "$B/angefangen" "$B/fertig" "$B/smartphone_integrator.original.json" || return 1
    rmdir "$B" || return 1
    sync
    echo 'ZURUECK: Werkskonfiguration wiederhergestellt; Kartensicherung bleibt erhalten'
}
rechte() { # rechte <datei> <name>
    case "$2" in
        *.sh|dio_owner_exec|wireless-daemon|wireless_autoconf|wireless_runtime) chmod 755 "$1" ;;
        *) chmod 644 "$1" ;;
    esac
}
aktualisieren() { # tauscht nur abweichende Dateien im Hooks-Ordner, jede einzeln durch Umbenennen
    [ -f "$B/fertig" ] && [ -d "$H" ] && [ ! -L "$H" ] || abbruch 'Stufe 3b ist nicht eingebaut'
    gleich "$J" "$KANDIDAT" || abbruch 'SI-Konfiguration ist nicht die von Stufe 3b'
    schreibbar || abbruch 'Partitionen nicht beschreibbar'
    NEUE=0
    for p in "$SRC_DIR"/hooks/*; do
        name=${p##*/}
        soll "hooks/$name" || abbruch "nicht in der Liste: $name"
        t=$H/$name.wcp3b-neu
        rm -f "$t"
        gleich "$H/$name" "$SOLL" && continue
        [ ! -L "$H/$name" ] || abbruch "Verweis statt Datei: $name"
        cp "$p" "$t" && gleich "$t" "$SOLL" && rechte "$t" "$name" && mv "$t" "$H/$name" &&
            gleich "$H/$name" "$SOLL" || { rm -f "$t"; abbruch "Austausch fehlgeschlagen: $name (bisherige Fassung bleibt, falls noch vorhanden)"; }
        NEUE=$((NEUE+1)); echo "ausgetauscht: hooks/$name"
    done
    sync
    echo "AKTUALISIERT: $NEUE Datei(en) ausgetauscht; kein Dienst gestartet, keine Freigabe gesetzt"
}
fehlgeschlagen() {
    trap - 1 2 15
    echo 'Einbau fehlgeschlagen; versuche geprueften Rueckweg' >&2
    rueckweg || echo 'Rueckweg unvollstaendig: Daten erhalten, manuelle Pruefung noetig' >&2
    exit 1
}
case "$AKTION" in pruefung|einbau|aktualisieren|rueckweg|status) ;; *) abbruch 'Unbekannte Aktion' ;; esac
if [ -z "$SUM" ]; then
    # Wie in Stufe 3a: nicht auf Ausfuehrbarkeit der SD-Karte verlassen.
    SUM=${TMPDIR:-/tmp}/wcp_sum3b.$$
    [ ! -e "$SUM" ] && [ ! -L "$SUM" ] || abbruch 'Temporaerer SHA-Pfad belegt'
    cp "$SRC_DIR/wcp_sum" "$SUM" && chmod 755 "$SUM" || abbruch 'SHA-Helfer nicht kopierbar'
    trap 'rm -f "$SUM"' 0
fi
[ -f "$LISTE" ] && [ -x "$SUM" ] || abbruch 'Paket oder SHA-Helfer fehlt'
paket_ok || abbruch 'Paketpruefsumme ungueltig'
soll smartphone_integrator.original.json || abbruch 'Original fehlt'; ORIGINAL=$SOLL
soll smartphone_integrator.stufe3b.json || abbruch 'Kandidat fehlt'; KANDIDAT=$SOLL
case "$AKTION" in
    status)
        if gleich "$J" "$ORIGINAL"; then echo 'JSON ORIGINAL'
        elif gleich "$J" "$KANDIDAT"; then echo 'JSON STUFE3B'
        else echo 'JSON UNBEKANNT'; exit 1; fi
        [ ! -f "$B/fertig" ] || echo 'Stufe 3b eingebaut; keine Aussage ueber laufenden SI'
        exit 0 ;;
    rueckweg) rueckweg || abbruch 'Rueckweg wegen fehlender Sicherung oder fremder Aenderung gestoppt'; exit 0 ;;
    aktualisieren) aktualisieren; exit 0 ;;
    pruefung) pruefen; echo 'PRUEFUNG OK: Paket und Ausgangsdatei bekannt; keine Installation'; exit 0 ;;
esac
pruefen
schreibbar || abbruch 'Partitionen nicht beschreibbar'
if [ ! -d "$K" ]; then
    mkdir "$K" || abbruch 'Kartensicherung kann nicht angelegt werden'
    cp "$J" "$K/smartphone_integrator.original.json" || abbruch 'Kartensicherung fehlgeschlagen'
fi
gleich "$K/smartphone_integrator.original.json" "$ORIGINAL" || abbruch 'Kartensicherung fehlgeschlagen'
mkdir "$B" || abbruch 'Sicherungsverzeichnis kann nicht angelegt werden'
cp -p "$J" "$B/smartphone_integrator.original.json" &&
    gleich "$B/smartphone_integrator.original.json" "$ORIGINAL" || abbruch 'Lokale Sicherung fehlgeschlagen'
: > "$B/angefangen" || abbruch 'Transaktionsmarkierung fehlgeschlagen'
trap 'fehlgeschlagen' 1 2 15
mkdir "$H" || fehlgeschlagen
for p in "$SRC_DIR"/hooks/*; do
    name=${p##*/}
    soll "hooks/$name" || fehlgeschlagen
    # Exklusive neue Zieldateien: unbekannte Bestandsdateien werden nie ersetzt.
    [ ! -e "$H/$name" ] && [ ! -L "$H/$name" ] || fehlgeschlagen
    cp "$p" "$H/$name" && gleich "$H/$name" "$SOLL" || fehlgeschlagen
    # Die Karte traegt keine Unix-Rechte: Rechte ausdruecklich setzen.
    case "$name" in
        *.sh|dio_owner_exec|wireless-daemon|wireless_autoconf|wireless_runtime) chmod 755 "$H/$name" || fehlgeschlagen ;;
        *) chmod 644 "$H/$name" || fehlgeschlagen ;;
    esac
done
chmod 755 "$H" || fehlgeschlagen
tauschen "$SRC_DIR/smartphone_integrator.stufe3b.json" "$J" "$KANDIDAT" || fehlgeschlagen
: > "$B/fertig" || fehlgeschlagen
trap - 1 2 15
sync
echo 'EINGEBAUT: Neustart/Startfreigabe gesondert; kein Dienst gestartet, keine Freigabe gesetzt'
