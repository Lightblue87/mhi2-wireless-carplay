#!/bin/sh
# stufe4.sh - Zustand des Dauerbetriebs (Wireless CarPlay MHI2, K3346). Liest nur, aendert nichts.
# Sammelt die fluechtigen Protokolle aus /tmp ohne Adressen, Zugangsdaten, Namen und Titel.
set -u
PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/sbin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin:${PATH:-}
export PATH
SRC_DIR=${SRC_DIR:-.}
LOG=${LOG:-/tmp/wcp_stufe4.log}
TMPD=${TMPD:-/tmp}
PERS=${PERS:-/mnt/persist/carplay}
PENV=$PERS/wireless_carplay.env
T=$TMPD/wcp_s4
GEHEIM1="@wcp-kein-wert-1@"
GEHEIM2="@wcp-kein-wert-2@"
say() { echo "$@"; echo "$@" >> "$LOG" 2>/dev/null; }
zeilen() { _n=0; while IFS= read -r _z; do _n=$((_n+1)); done < "$1"; echo "$_n"; }
X='[0-9A-Fa-f]'
MACRE="$X$X:$X$X:$X$X:$X$X:$X$X:$X$X"
HEXRE="$X$X$X$X$X$X$X$X$X$X$X$X$X*"
maske() {
    sed -e "s/$MACRE/xx:xx:xx:xx:xx:xx/g" -e "s/$HEXRE/<hex>/g" \
        -e 's/name=[^ ]*/name=<name>/g' -e 's/host=[^ ]*/host=<host>/g' \
        -e 's/SSID[ =:].*/SSID <ausgelassen>/' -e 's/[Pp]assphrase.*/passphrase <ausgelassen>/' "$@"
}
privat() { sed -e 's/road=.*/road=<ausgelassen>/' -e 's/turnTo=.*/turnTo=<ausgelassen>/' -e 's/text=\[.*/text=<ausgelassen>/' -e 's/[Ss]treet=.*/street=<ausgelassen>/' -e 's/path=[^ ]*/path=<pfad>/g' -e 's/desc=.*/desc=<ausgelassen>/' -e 's/carplay_icon_[^ ]*/carplay_icon_<app>/' -e 's/[Dd]estination[^ ]*[ =:].*/destination <ausgelassen>/' -e 's/[Tt]itle[ =:].*/title <ausgelassen>/' -e 's/[Aa]rtist[ =:].*/artist <ausgelassen>/' -e 's/[Aa]lbum[ =:].*/album <ausgelassen>/' -e 's/[Nn]ame[ :=].*/name <ausgelassen>/' -e 's/peer-[0-9a-f]*/peer-<ausgelassen>/g'; }
if [ -r "$PENV" ]; then
    _s=$( . "$PENV" >/dev/null 2>&1; echo "${CP_SSID:-}" ); [ -n "$_s" ] && GEHEIM1=$_s
    _s=$( . "$PENV" >/dev/null 2>&1; echo "${CP_PASSPHRASE:-}" ); [ -n "$_s" ] && GEHEIM2=$_s
fi
sauber() {   # sauber <datei> <hoechstens>: letzte Zeilen maskiert ins Protokoll
    [ -f "$1" ] || { say "--- $1: nicht vorhanden"; return 0; }
    N=$(zeilen "$1"); AB=1; [ "$N" -gt "$2" ] && AB=$((N-$2+1))
    say "--- $1: Zeilen $AB bis $N (im Protokoll auf der Karte)"
    maske "$1" | privat | sed -n "$AB,\$p" | while IFS= read -r z; do
        case "$z" in
            *"$GEHEIM1"*|*"$GEHEIM2"*|*"Cached transient icon"*) ;;
            *) echo "    $z" >> "$LOG" ;;
        esac
    done
}
: > "$LOG" 2>/dev/null
say "=== Wireless CarPlay MHI2 - Stufe 4: Zustand des Dauerbetriebs ==="
ZM=${ZM:-/mnt/app/root/hmi-zusatz/menue}
[ -f "$ZM/status.sh" ] || ZM=$SRC_DIR/stufe5/zusatz/menue
if [ -f "$ZM/status.sh" ]; then
    sh "$ZM/status.sh" > "$T.s" 2>/dev/null
    while IFS= read -r z; do say "    $z"; done < "$T.s"; rm -f "$T.s"
fi
if [ -f "$PERS/fehler.log" ]; then say "--- Fehlerspeicher (uebersteht Neustarts) ---"; while IFS= read -r z; do say "    $z"; done < "$PERS/fehler.log"; fi
if [ -f "$PERS/si_dauer" ]; then say "Dauer-Freigabe: gesetzt"; else say "Dauer-Freigabe: nicht gesetzt"; fi
V=""; [ -f "$PERS/si_versuche" ] && IFS= read -r V < "$PERS/si_versuche"
say "Startzaehler: ${V:-keiner} (0 = letzter Start war stabil, ab 4 laeuft das Original)"
pidin arg > "$T.p" 2>/dev/null
for m in si-wireless/smartphone_integrator si-wireless/stock/smartphone_integrator wireless_boot.sh wireless_runtime wireless-daemon dio_manager; do
    J=nein; while IFS= read -r z; do case "$z" in *"$m"*) J=ja ;; esac; done < "$T.p"
    say "    laeuft $m: $J"
done
pfctl -sr > "$T.r" 2>/dev/null
say "Netzregeln: $(zeilen "$T.r") Zeilen, davon AirPlay auf uap0: $(grep -c -e 'on uap0.*= 6200' -e 'on uap0.*= 6032' -e 'on uap0.*5000:5001' "$T.r")"
rm -f "$T.p" "$T.r"
if [ -f "$TMPD/wcp_boot.log" ]; then
    say "--- Begleitskript ---"
    maske "$TMPD/wcp_boot.log" | while IFS= read -r z; do say "    $z"; done
else say "--- Begleitskript: kein Protokoll"; fi
sauber "$TMPD/carplay_si_startup.log" 120
sauber "$TMPD/carplay_wireless.log" 400
sauber "$TMPD/carplay_hook.log" 900
# Lueckenlos ueber die ganze Fahrt: Lenkradwalze, Kartenansicht, Zoom
if [ -f "$TMPD/carplay_hook.log" ]; then
    say "--- Walze und Kartenansicht (ganzes Protokoll)"
    grep -e 'encoder: keyboard 4' -e 'key: keyboard 4' -e 'phone map' -e 'cluster context' -e 'Kombikarte' -e 'suggestUI' -e 'breitbild' -e 'alt-link' "$TMPD/carplay_hook.log" > "$T.w" 2>/dev/null
    sauber "$T.w" 600
    say "--- Navi-Pfeile (ganzes Protokoll)"
    grep -e 'BAP maneuver descriptor' -e 'cluster: list' -e 'cluster: nothing' -e 'cluster: no-symbol' -e '\[RouteGuidance\]' -e 'no maneuver' -e 'intro' -e 'render window' "$TMPD/carplay_hook.log" > "$T.w" 2>/dev/null
    sauber "$T.w" 600
    rm -f "$T.w"
fi
if [ -f "$SRC_DIR/stufe5/stufe5.sh" ] || [ -d "${ZM%/menue}" ]; then
    say "--- Zusaetze der Oberflaeche ---"
    if [ -f "$SRC_DIR/stufe5/stufe5.sh" ]; then
        AKTION=status SRC_DIR="$SRC_DIR/stufe5" LOG="$T.5" sh "$SRC_DIR/stufe5/stufe5.sh" > /dev/null 2>&1
        while IFS= read -r z; do say "    $z"; done < "$T.5"; rm -f "$T.5"
    fi
    pidin arg > "$T.p" 2>/dev/null
    for m in maneuver_render cursor_render altscreen_render hmi_waechter.sh; do J=nein; while IFS= read -r z; do case "$z" in *"$m"*) J=ja ;; esac; done < "$T.p"; say "    laeuft $m: $J"; done; rm -f "$T.p"
    sauber "$TMPD/wcp_hmi.log" 60
    sauber "$TMPD/carplay_hooks.log" 120
    sauber "$TMPD/touch_cursor.log" 120
    sauber "$TMPD/cursor_render.log" 80
    sauber "$TMPD/pdc_hook.log" 80
    sauber "$TMPD/wcp_klima.log" 200
    sauber "${SHM:-/dev/shmem}/rgd_render.log" 80
    sauber "${SHM:-/dev/shmem}/altscreen_render.log" 80
    say "--- Merkdateien der Karte ---"
    for m in altscreen_live altscreen_onscreen altscreen_peer altscreen_viewareas altscreen_small altscreen_small_classic altscreen_zoom; do [ -f "${SHM:-/dev/shmem}/$m" ] && say "    $m vorhanden"; done
fi
say ""
say "Nur gelesen, nichts geaendert."
exit 0
