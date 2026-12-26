#!/bin/sh
# status.sh - Zustandspruefung fuer Wireless CarPlay auf MHI2 (K3346).
#
# NUR LESEN. Dieses Skript aendert keine Datei auf dem Geraet, beendet keinen
# Prozess und stellt nichts um. Es schreibt nur in den fluechtigen Speicher /tmp:
# das Protokoll ($LOG) und eine Kopie des Pruefprogramms wcp_sum, das es von dort
# startet (liest nur).
#
# Es gibt keine Geraeteadressen (MAC), keine Seriennummern und keine
# WLAN-Zugangsdaten aus: Zeilen mit solchen Angaben werden ausgefiltert.
#
# Nur Shell-Bordmittel plus ls; alles andere wird vorher auf Vorhandensein
# geprueft. R ist ein Praefix nur fuer den Probelauf am Rechner (am Geraet leer).
set -u

# Suchpfad wie im Inventarskript vom 24.12., das auf diesem Geraet gelaufen ist
# (die meisten Werkzeuge liegen unter /mnt/app/armle).
PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/sbin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin:${PATH:-}
export PATH

R=${R:-}
# M.I.B. startet Skripte auf dem MMX-Rechner (so war es am 24.12.). Sollte es
# doch der RCC-Rechner sein, liegen die MMX-Dateien unter /net/mmx.
if [ -z "$R" ] && [ ! -d /mnt/app/eso ] && [ -d /net/mmx/mnt/app/eso ]; then R=/net/mmx; fi
SRC_DIR=${SRC_DIR:-.}
LOG=${LOG:-/tmp/wcp_status.log}
LISTE=$SRC_DIR/stock.lst

say() { echo "$@"; echo "$@" >> "$LOG" 2>/dev/null; }
have() { command -v "$1" >/dev/null 2>&1; }
size_of() { [ -f "$1" ] || { echo ""; return; }; set -- $(ls -l "$1" 2>/dev/null); echo "${5:-}"; }
crc_of() { have cksum || { echo ""; return; }; set -- $(cksum "$1" 2>/dev/null); echo "${1:-}"; }
# Eigenes Pruefprogramm (SHA-256). Die Karte ist FAT und kennt kein Ausfuehrungsrecht,
# deshalb wird es in den fluechtigen Speicher /tmp kopiert und dort gestartet.
# Das ist der einzige Schreibzugriff ausser dem Protokoll; /tmp ist nach dem
# Ausschalten leer.
SUM=""
if [ -f "$SRC_DIR/wcp_sum" ]; then
    if cp "$SRC_DIR/wcp_sum" /tmp/wcp_sum 2>/dev/null && chmod 755 /tmp/wcp_sum 2>/dev/null; then
        set -- $(/tmp/wcp_sum "$SRC_DIR/stock.lst" 2>/dev/null)
        [ "${#1}" = 64 ] && SUM=/tmp/wcp_sum
    fi
fi
sha_of() { [ -n "$SUM" ] || { echo ""; return; }; set -- $("$SUM" "$1" 2>/dev/null); echo "${1:-}"; }

# Gibt die Ausgabe eines Befehls zeilenweise aus, ohne Zeilen mit
# Geraeteadressen, IPv6-Adressen (enthalten die Geraeteadresse) oder Zugangsdaten.
gefiltert() {
    "$@" 2>&1 | while IFS= read -r zeile; do
        case "$zeile" in
            *[0-9a-fA-F][0-9a-fA-F]:[0-9a-fA-F][0-9a-fA-F]:[0-9a-fA-F][0-9a-fA-F]:*) ;;
            *inet6*|*address:*|*ether*|*lladdr*) ;;
            *[Pp]ass*|*PSK*|*psk*|*[Kk]ey*|*SSID*|*ssid*|*[Ss]erial*) ;;
            *) say "    $zeile" ;;
        esac
    done
}

: > "$LOG" 2>/dev/null
say "=== Wireless CarPlay MHI2 - Zustandspruefung (nur lesen) ==="
[ -f "$LISTE" ] || { say "!! $LISTE fehlt"; exit 1; }

say ""
say "--- 1. Geraet ---"
if have uname; then set -- $(uname -n 2>/dev/null); say "Rechner: ${1:-unbekannt}"; fi
[ -n "$R" ] && say "Hinweis: Dateien werden unter $R gelesen"
[ -d "$R/mnt/app/eso" ] || { say "!! /mnt/app/eso fehlt - kein MHI2-Geraet oder /mnt/app nicht eingebunden"; exit 1; }
TRAIN=""
for f in "$R/net/rcc/mnt/efs-persist/SWDL/CachedTrain.txt" "$R/mnt/efs-persist/SWDL/CachedTrain.txt"; do
    if [ -f "$f" ]; then read -r TRAIN < "$f"; break; fi
done
case "$TRAIN" in
    MHI2_*_AUG22_K3346*) say "Softwarestand: $TRAIN (erwartet)" ;;
    "") say "Softwarestand: nicht lesbar (CachedTrain.txt fehlt)" ;;
    *) say "Softwarestand: $TRAIN  !! nicht K3346" ;;
esac

say ""
say "--- 2. Werkzeuge auf dem Geraet ---"
DA=""; WEG=""
for t in cksum cmp cp mv rm mkdir chmod ls cat sync mount df sed awk grep find dirname basename tar gzip sleep kill slay pidin on waitfor ifconfig pfctl uaputl python micropython; do
    if have "$t"; then DA="$DA $t"; else WEG="$WEG $t"; fi
done
say "vorhanden:$DA"
say "fehlt:$WEG"
for t in /mnt/app/armle/usr/bin/awk /mnt/app/armle/usr/bin/sed /mnt/app/armle/usr/bin/find /mnt/app/armle/sbin/uaputl /mnt/app/armle/sbin/pfctl /mnt/app/armle/usr/sbin/auth_chip_diagnostic; do
    if [ -x "$R$t" ]; then say "da:    $t"; else say "fehlt: $t"; fi
done

say ""
say "--- 3. Originaldateien (Groesse und Pruefsumme gegen die Sicherung vom 24.12.) ---"
GLEICH=0; ANDERS=0; FEHLT=0
if [ -n "$SUM" ]; then say "Pruefprogramm wcp_sum laeuft (SHA-256)"; else say "Pruefprogramm wcp_sum laeuft NICHT - nur Groessenvergleich"; fi
while read -r pfad groesse crc sha; do
    [ -n "$pfad" ] || continue
    if [ ! -f "$R$pfad" ]; then say "FEHLT    $pfad"; FEHLT=$((FEHLT+1)); continue; fi
    g=$(size_of "$R$pfad"); c=$(crc_of "$R$pfad"); h=$(sha_of "$R$pfad")
    if [ "$g" != "$groesse" ]; then
        say "ANDERS   $pfad (Groesse $g statt $groesse)"; ANDERS=$((ANDERS+1))
    elif [ -n "$c" ] && [ "$c" != "$crc" ]; then
        say "ANDERS   $pfad (Pruefsumme $c statt $crc)"; ANDERS=$((ANDERS+1))
    elif [ -n "$h" ] && [ "$h" != "$sha" ]; then
        say "ANDERS   $pfad (SHA-256 weicht ab)"; ANDERS=$((ANDERS+1))
    elif [ -n "$h" ]; then
        say "gleich   $pfad (SHA-256)"; GLEICH=$((GLEICH+1))
    elif [ -z "$c" ]; then
        say "Groesse ok $pfad (cksum fehlt, Pruefsumme nicht geprueft)"; GLEICH=$((GLEICH+1))
    else
        say "gleich   $pfad"; GLEICH=$((GLEICH+1))
    fi
done < "$LISTE"
say "Ergebnis: $GLEICH gleich, $ANDERS anders, $FEHLT fehlen"

if [ -n "$SUM" ] && [ -f "$SRC_DIR/stufe1a.lst" ]; then
    h=$(sha_of "$R/mnt/app/eso/bin/apps/btstack"); BTZ=UNBEKANNT
    while read -r n g s; do
        [ "$s" = "$h" ] && case "$n" in btstack.stock) BTZ=ORIGINAL ;; btstack.neu) BTZ=GEAENDERT ;; esac
    done < "$SRC_DIR/stufe1a.lst"
    say "btstack ist: $BTZ"
fi
# Der Bluetooth-Eingriff legt beim Start /tmp/carplay_bdaddr an (Inhalt wird nicht gelesen).
if [ -e "$R/tmp/carplay_bdaddr" ]; then say "Bluetooth-Eingriff: Adressdatei vorhanden (/tmp/carplay_bdaddr)"; else say "Bluetooth-Eingriff: Adressdatei fehlt (/tmp/carplay_bdaddr)"; fi
# Meldungen des Eingriffs im Systemprotokoll (Kennung cp-graft), ohne Geraeteadressen.
if have sloginfo; then
    say "Systemprotokoll, Zeilen mit cp-graft:"
    sloginfo 2>/dev/null | while IFS= read -r zeile; do
        case "$zeile" in
            *[0-9a-fA-F][0-9a-fA-F]:[0-9a-fA-F][0-9a-fA-F]:[0-9a-fA-F][0-9a-fA-F]:*) ;;
            *cp-graft*) say "    $zeile" ;;
        esac
    done
else
    say "sloginfo fehlt - Systemprotokoll nicht lesbar"
fi

say ""
say "--- 4. Spuren frueherer Eingriffe ---"
for p in /mnt/app/root/hooks /mnt/app/root/rc.local /mnt/persist/carplay /mnt/app/eso/hmi/lib/libcarplay_hook.so /mnt/app/altscreen_inject; do
    if [ -e "$R$p" ]; then say "vorhanden: $p"; else say "nicht da:  $p"; fi
done
for f in "$R"/mnt/app/eso/bin/apps/*.wcp-* "$R"/mnt/app/eso/bin/apps/*.carplay-stock "$R"/mnt/app/eso/bin/apps/*.orig "$R"/mnt/system/etc/eso/production/*.orig "$R"/mnt/system/etc/eso/production/*.carplay-stock; do
    [ -e "$f" ] && say "Sicherungskopie: ${f#$R}"
done
say "HMI-Jars (nur Namen):"
for f in "$R"/mnt/app/eso/hmi/lsd/jars/*; do
    [ -e "$f" ] && say "    ${f##*/}"
done

say ""
say "--- 5. Speicher und Einbindung ---"
if have df; then gefiltert df -k "$R/mnt/app" "$R/mnt/system" "$R/mnt/persist"; else say "    df fehlt"; fi
if have mount; then
    mount 2>&1 | while IFS= read -r zeile; do
        case "$zeile" in */mnt/app*|*/mnt/system*|*/mnt/persist*|*/fs/sd*|*/ramdisk*) say "    $zeile" ;; esac
    done
fi

say ""
say "--- 6. WLAN und Netz (ohne Adressen und Zugangsdaten) ---"
for i in uap0 mlan0 carplay0; do
    say "  $i:"
    if have ifconfig; then gefiltert ifconfig "$i"; else say "    ifconfig fehlt"; fi
done
U=/mnt/app/armle/sbin/uaputl
if [ -x "$R$U" ]; then
    say "  Zugangspunkt:"
    gefiltert "$R$U" sys_cfg_bss_status
    gefiltert "$R$U" sys_cfg_channel
else
    say "  uaputl fehlt"
fi
for f in /tmp/uap0 /tmp/mlan0 /tmp/mvloaded /tmp/uaputl.cfg; do
    if [ -e "$R$f" ]; then say "  vorhanden: $f"; else say "  nicht da:  $f"; fi
done

say ""
say "--- 7. Prozesse ---"
if have pidin; then
    pidin arg 2>&1 | while IFS= read -r zeile; do
        case "$zeile" in
            *dio_manager*|*btstack*|*smartphone_integrator*|*mm-ipod*|*mdnsd*|*wpa_supplicant*|*connectionmanager*|*io-pkt*|*dhcpd*|*dnsmasq*|*lsd*) say "    $zeile" ;;
        esac
    done
else
    say "    pidin fehlt"
fi

say ""
say "--- 8. Authentifizierungschip und iAP2 ---"
for f in "$R"/dev/i2c*; do [ -e "$f" ] && say "    ${f#$R}"; done
for d in /ramdisk/pps/iap2 /pps/services/multimedia/iap2 /ramdisk/pps/device; do
    if [ -d "$R$d" ]; then
        say "  $d:"
        for f in "$R$d"/*; do [ -e "$f" ] && say "    ${f##*/}"; done
    else
        say "  nicht da: $d"
    fi
done

say ""
say "=== Ende. Am Geraet wurde nichts geaendert. ==="
exit 0
