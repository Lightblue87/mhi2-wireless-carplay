#!/bin/sh
# stufe1a.sh - Trockenprobe fuer den Bluetooth-Test. Wireless CarPlay MHI2 (K3346).
#
# Aendert KEINE Datei auf dem Geraet und tauscht nichts aus. Alles laeuft im
# fluechtigen Speicher /tmp/wcp, der am Ende wieder geleert wird:
#   1. Original-btstack per SHA-256 pruefen.
#   2. btstack.neu und wireless-daemon von der Karte nach /tmp/wcp kopieren und
#      dort per SHA-256 pruefen.
#   3. Ladeprobe mit ldd: zeigt, ob das Betriebssystem das geaenderte btstack
#      laden kann. ldd startet das Programm nicht, es laesst nur den Lader die
#      Bibliotheken aufloesen (LD_TLO=1). Vorher wird ldd an wcp_sum erprobt.
#      Geprobt wird an Kopien mit eigenen Namen in /tmp, nie am laufenden btstack.
#   4. wireless-daemon --probe-mfi: liest das Zertifikat des
#      Authentifizierungschips (nur lesen) und meldet dessen Laenge.
#      Wird uebersprungen, solange ein iPhone per Kabel verbunden ist.
# Jeder Fremdstart hat eine Zeitgrenze und wird danach beendet.
set -u

PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/sbin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin:${PATH:-}
export PATH
SRC_DIR=${SRC_DIR:-.}
LOG=${LOG:-/tmp/wcp_stufe1a.log}
T=${T:-/tmp/wcp}
BT=${BT:-/mnt/app/eso/bin/apps/btstack}
LISTE=$SRC_DIR/stufe1a.lst

say() { echo "$@"; echo "$@" >> "$LOG" 2>/dev/null; }
have() { command -v "$1" >/dev/null 2>&1; }
ende() { rm -f "$T"/* 2>/dev/null; rmdir "$T" 2>/dev/null; say ""; say "=== Ende. Am Geraet wurde nichts geaendert. ==="; exit "$1"; }
soll() { # soll <name> -> setzt SOLL_G und SOLL_H aus der Liste
    SOLL_G=""; SOLL_H=""
    while read -r n g h; do
        if [ "$n" = "$1" ]; then SOLL_G=$g; SOLL_H=$h; fi
    done < "$LISTE"
}
pruefe() { # pruefe <datei> <name>
    soll "$2"
    [ -n "$SOLL_H" ] || { say "!! $2 fehlt in der Liste"; return 1; }
    set -- $("$T/wcp_sum" "$1" 2>/dev/null) "$2"
    if [ "${1:-}" = "$SOLL_H" ] && [ "${2:-}" = "$SOLL_G" ]; then say "gleich   $4 (SHA-256)"; return 0; fi
    say "!! ANDERS $4"; return 1
}
# mit_grenze <sekunden> <ausgabedatei> <befehl...>: startet den Befehl, wartet
# hoechstens so lange und beendet ihn sonst. Rueckgabe 0 = von selbst beendet.
mit_grenze() {
    _s=$1; _o=$2; shift 2
    "$@" > "$_o" 2>&1 &
    _p=$!
    _i=0
    while [ "$_i" -lt "$_s" ]; do
        kill -0 "$_p" 2>/dev/null || { wait "$_p" 2>/dev/null; RC=$?; return 0; }
        sleep 1; _i=$((_i+1))
    done
    kill "$_p" 2>/dev/null; sleep 1; kill -9 "$_p" 2>/dev/null
    # ldd startet das Programm als eigenen Prozess. Die Probedateien tragen
    # eigene Namen (wcp_...), damit ein haengender Prozess gezielt beendet werden
    # kann, ohne ein Programm des Geraets zu treffen.
    if [ -n "${NAME:-}" ] && have slay; then slay -f "$NAME" >/dev/null 2>&1; fi
    RC=124
    return 1
}
zeige() { while IFS= read -r z; do say "    $z"; done < "$1"; }

: > "$LOG" 2>/dev/null
say "=== Wireless CarPlay MHI2 - Stufe 1a: Trockenprobe (nichts wird getauscht) ==="
for f in stufe1a.lst wcp_sum btstack.neu wireless-daemon; do
    [ -f "$SRC_DIR/$f" ] || { say "!! $SRC_DIR/$f fehlt"; exit 1; }
done
[ -f "$BT" ] || { say "!! $BT fehlt"; exit 1; }
mkdir -p "$T" 2>/dev/null
cp "$SRC_DIR/wcp_sum" "$T/wcp_sum" && chmod 755 "$T/wcp_sum" || { say "!! /tmp nicht beschreibbar"; ende 1; }
set -- $("$T/wcp_sum" "$LISTE" 2>/dev/null)
[ "${#1}" = 64 ] || { say "!! Pruefprogramm laeuft nicht"; ende 1; }

say ""
say "--- 1. Original-btstack ---"
pruefe "$BT" btstack.stock || { say "!! Das btstack auf dem Geraet ist nicht das aus der Sicherung - Abbruch"; ende 1; }

say ""
say "--- 2. Dateien von der Karte nach /tmp/wcp ---"
cp "$SRC_DIR/btstack.neu" "$T/wcp_bt_neu" && cp "$SRC_DIR/wireless-daemon" "$T/wcp_daemon" && cp "$BT" "$T/wcp_bt_orig" || { say "!! Kopieren fehlgeschlagen"; ende 1; }
chmod 755 "$T/wcp_bt_neu" "$T/wcp_bt_orig" "$T/wcp_daemon"
pruefe "$T/wcp_bt_neu" btstack.neu || ende 1
pruefe "$T/wcp_bt_orig" btstack.stock || ende 1
pruefe "$T/wcp_daemon" wireless-daemon || ende 1

say ""
say "--- 3. Ladeprobe (ldd) ---"
if ! have ldd; then
    say "ldd fehlt - Ladeprobe nicht moeglich"
else
    if NAME=wcp_sum mit_grenze 8 "$T/ldd0.txt" ldd "$T/wcp_sum"; then
        say "ldd an wcp_sum (Rueckgabe $RC):"; zeige "$T/ldd0.txt"
        LDD_OK=0
        while IFS= read -r z; do case "$z" in *libc.so*) LDD_OK=1 ;; esac; done < "$T/ldd0.txt"
        if [ "$LDD_OK" = 1 ]; then
            if NAME=wcp_bt_orig mit_grenze 8 "$T/ldd1.txt" ldd "$T/wcp_bt_orig"; then say "ldd am Original-btstack (Rueckgabe $RC):"; zeige "$T/ldd1.txt"; else say "!! ldd am Original lief in die Zeitgrenze"; fi
            if NAME=wcp_bt_neu mit_grenze 8 "$T/ldd2.txt" ldd "$T/wcp_bt_neu"; then
                say "ldd am geaenderten btstack (Rueckgabe $RC):"; zeige "$T/ldd2.txt"
                N1=0; while IFS= read -r z; do N1=$((N1+1)); done < "$T/ldd1.txt"
                N2=0; while IFS= read -r z; do N2=$((N2+1)); done < "$T/ldd2.txt"
                if [ "$RC" = 0 ] && [ "$N1" = "$N2" ] && [ "$N2" -gt 1 ]; then
                    say "ERGEBNIS Ladeprobe: bestanden ($N2 Zeilen wie beim Original)"
                else
                    say "ERGEBNIS Ladeprobe: NICHT bestanden (Original $N1 Zeilen, geaendert $N2 Zeilen, Rueckgabe $RC)"
                fi
            else
                say "ERGEBNIS Ladeprobe: NICHT bestanden (Zeitgrenze - Programm wurde beendet)"
            fi
        else
            say "ldd liefert keine Bibliotheksliste - Ladeprobe am btstack ausgelassen"
        fi
    else
        say "ldd an wcp_sum lief in die Zeitgrenze - Ladeprobe am btstack ausgelassen"
    fi
fi

say ""
say "--- 4. Authentifizierungschip (wireless-daemon --probe-mfi) ---"
IPHONE=0
if have pidin; then
    pidin arg > "$T/p.txt" 2>&1
    while IFS= read -r z; do case "$z" in *dio_manager*|*mm-ipod*) IPHONE=1 ;; esac; done < "$T/p.txt"
fi
if [ "$IPHONE" = 1 ]; then
    say "Ein iPhone ist per Kabel verbunden (dio_manager/mm-ipod laufen)."
    say "Probe ausgelassen. Bitte iPhone abziehen und das Skript erneut starten."
else
    LD_LIBRARY_PATH=/mnt/app/root/lib-target:/eso/lib:/mnt/app/usr/lib:/mnt/app/armle/lib:/mnt/app/armle/lib/dll:/mnt/app/armle/usr/lib:${LD_LIBRARY_PATH:-}
    export LD_LIBRARY_PATH
    if NAME=wcp_daemon mit_grenze 20 "$T/mfi.txt" "$T/wcp_daemon" --probe-mfi; then
        say "Rueckgabe $RC, Ausgabe:"; zeige "$T/mfi.txt"
        if [ "$RC" = 0 ]; then say "ERGEBNIS Chip: erreichbar"; else say "ERGEBNIS Chip: NICHT erreichbar oder Fehler"; fi
    else
        say "ERGEBNIS Chip: Zeitgrenze (20 s) - Dienst wurde beendet"; zeige "$T/mfi.txt"
    fi
fi
ende 0
