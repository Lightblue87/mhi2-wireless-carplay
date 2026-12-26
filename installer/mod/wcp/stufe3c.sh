#!/bin/sh
# stufe2d.sh - erste vollstaendige drahtlose Sitzung. Wireless CarPlay MHI2 (K3346).
#
# Wie Stufe 2c (dio_manager von Hand mit Zusatzmodul), dazu: Netzregeln fuer die
# AirPlay-Ports auf dem Zugangspunkt (aus einer Kopie in /tmp, am Ende wird die
# Werksfassung wieder geladen und verglichen), unser Dienst, einmalige Anwahl
# des iPhones. Nach DAUER Sekunden wird alles wieder beendet. Es wird KEINE Datei auf dem Geraet dauerhaft geaendert: alles
# liegt in /tmp/wcp, /ramdisk/wcp und /ramdisk/wcp2 (fluechtig) und wird am Ende
# geloescht. Vorher laufen dieselben Pruefungen wie in Stufe 1c (Abschnitte 1-4).
set -u

PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/sbin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin:${PATH:-}
export PATH
SRC_DIR=${SRC_DIR:-.}
LOG=${LOG:-/tmp/wcp_stufe1c.log}
T=${T:-/tmp/wcp}
# D: Ordner fuer die Geraetedaten. /tmp kann auf QNX keine Dateien umbenennen,
# das Hilfsprogramm braucht das. /ramdisk ist ein echtes Dateisystem im
# Arbeitsspeicher und ebenfalls fluechtig.
D=${D:-/ramdisk/wcp}
AKTION=${AKTION:-pruefung}
DAUER=${DAUER:-420}
VORLAUF=${VORLAUF:-20}
BT=${BT:-/mnt/app/eso/bin/apps/btstack}
U=${U:-/mnt/app/armle/sbin/uaputl}
BDADDR=${BDADDR:-/tmp/carplay_bdaddr}
UCFG=${UCFG:-/tmp/uaputl.cfg}
PROBE=${PROBE:-/tmp/carplay_bt_probe}
DHCP2=${DHCP2:-/tmp/dhcp2.opts}
PENDING=${PENDING:-/tmp/carplay_wifi_control.pending}
LISTE=$SRC_DIR/stufe1c.lst
R2=${R2:-/ramdisk/wcp2}
DIODIR=${DIODIR:-/mnt/app/eso/bin/apps}
KERN=${KERN:-/mnt/ota/system/core}
LIBS=/mnt/app/root/lib-target:/eso/lib:/mnt/app/usr/lib:/mnt/app/armle/lib:/mnt/app/armle/lib/dll:/mnt/app/armle/usr/lib
GEHEIM1="@wcp-kein-wert-1@"
GEHEIM2="@wcp-kein-wert-2@"
GEAENDERT=0
DP=""
DD=""
PF_NEU=0
ERG=0
PROBE_NEU=0
TEL=""

say() { echo "$@"; echo "$@" >> "$LOG" 2>/dev/null; }
have() { command -v "$1" >/dev/null 2>&1; }
aufraeumen() { [ "${VERBOSE_NEU:-0}" = 1 ] && rm -f /tmp/carplay_verbose 2>/dev/null; rm -f "$R2"/pairing/* "$R2"/pairing/.[!.]* 2>/dev/null; rmdir "$R2/pairing" 2>/dev/null; rm -f "$R2"/* "$R2"/.[!.]* 2>/dev/null; rmdir "$R2" 2>/dev/null; [ "$PROBE_NEU" = 1 ] && rm -f "$PROBE" 2>/dev/null; rm -f "$D"/* "$D"/.[!.]* 2>/dev/null; rmdir "$D" 2>/dev/null; rm -f "$T"/cfg/* 2>/dev/null; rmdir "$T/cfg" 2>/dev/null; rm -f "$T"/* 2>/dev/null; rmdir "$T" 2>/dev/null; }
ende() {
    aufraeumen
    say ""
    if [ "$GEAENDERT" = 0 ]; then say "=== Ende. Am Geraet wurde nichts geaendert. ==="
    else say "=== Ende. Der Dienst ist beendet; dieses Skript hat nichts dauerhaft eingebaut. ==="; fi
    exit "$1"
}
# notaus: bei Abbruch des Skripts den Dienst beenden und /tmp/wcp leeren.
notaus() {
    if [ -n "$DD" ]; then kill "$DD" 2>/dev/null; sleep 1; kill -9 "$DD" 2>/dev/null; have slay && { slay -f wireless_runtime; slay -f wireless-daemon; } >/dev/null 2>&1; fi
    if [ -n "$DP" ]; then kill "$DP" 2>/dev/null; sleep 1; kill -9 "$DP" 2>/dev/null; fi
    if [ "$PF_NEU" = 1 ] && [ -f "$T/pf_orig.conf" ]; then pfctl -f "$T/pf_orig.conf" >/dev/null 2>&1; fi
    say "!! Skript wurde unterbrochen - Dienst beendet. Bitte MMI neu starten."
    aufraeumen
    exit 3
}
trap notaus 1 2 15
soll() {
    SOLL_G=""; SOLL_H=""
    while read -r n g h; do
        if [ "$n" = "$1" ]; then SOLL_G=$g; SOLL_H=$h; fi
    done < "$LISTE"
}
pruefe() {
    soll "$2"
    _name=$2
    [ -n "$SOLL_H" ] || { say "!! $_name fehlt in der Liste"; return 1; }
    set -- $("$T/wcp_sum" "$1" 2>/dev/null)
    if [ "${1:-}" = "$SOLL_H" ] && [ "${2:-}" = "$SOLL_G" ]; then say "gleich   $_name (SHA-256)"; return 0; fi
    say "!! ANDERS oder nicht lesbar: $_name"; return 1
}
summe() { set -- $("$T/wcp_sum" "$1" 2>/dev/null); echo "${1:-keine}"; }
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
    if [ -n "${NAME:-}" ] && have slay; then slay -f "$NAME" >/dev/null 2>&1; fi
    RC=124
    return 1
}
# maske: entfernt Adressen, lange Hex-Folgen und Namen aus einem Text.
X='[0-9A-Fa-f]'
MACRE="$X$X:$X$X:$X$X:$X$X:$X$X:$X$X"
HEXRE="$X$X$X$X$X$X$X$X$X$X$X$X$X*"
maske() {
    sed -e "s/$MACRE/xx:xx:xx:xx:xx:xx/g" -e "s/$HEXRE/<hex>/g" \
        -e 's/name=[^ ]*/name=<name>/g' -e 's/host=[^ ]*/host=<host>/g' \
        -e 's/SSID[ =:].*/SSID <ausgelassen>/' -e 's/[Pp]assphrase.*/passphrase <ausgelassen>/' "$@"
}
# zeige_ab <datei> <ab_zeile>: gibt die Zeilen maskiert aus; Zeilen mit dem
# Netznamen oder dem Passwort werden ganz ausgelassen.
zeige_ab() {
    maske "$1" | sed -n "$2,\$p" | while IFS= read -r z; do
        case "$z" in
            *"$GEHEIM1"*|*"$GEHEIM2"*) say "    <Zeile mit Zugangsdaten ausgelassen>" ;;
            *) say "    $z" ;;
        esac
    done
}
# zeige_ie <datei>: nur die Gliederung der Zusatzplaetze, nie deren Inhalt.
zeige_ie() {
    _a=0
    while IFS= read -r z; do
        case "$z" in
            *[Ii]ndex*|*[Mm]ask*|*[Ll]ength*|*[Ll]en\ *) say "    $z" ;;
            *) _a=$((_a+1)) ;;
        esac
    done < "$1"
    say "    (weitere $_a Zeilen mit Inhalt nicht gezeigt)"
}
zeilen() { _n=0; while IFS= read -r _z; do _n=$((_n+1)); done < "$1"; echo "$_n"; }
laeuft() { # laeuft <muster>: 0, wenn ein Prozess mit dem Namen laeuft
    have pidin || return 1
    pidin arg > "$T/p.txt" 2>&1
    _r=1
    while IFS= read -r z; do case "$z" in *$1*) _r=0 ;; esac; done < "$T/p.txt"
    return "$_r"
}
# umgebung: setzt in einer Unterschale die Umgebung des Dienstes.
umgebung() {
    unset LD_PRELOAD CP_SI_CONTROL CP_WIFI_INTERNET CP_NET_DIAG CP_BSS_MONITOR CP_MFI_CERT_FILE CP_MFI_KEY_FILE
    . "$D/wcp.env"
    export CP_MODEL=MIB2 CP_HARDWARE=1.0.0 CP_SERIAL=Media_1.0.61.1
    export IPL_CONFIG_DIR_DIO_MANAGER="$T/cfg" IPL_CONFIG_DIR="$T/cfg"
    export CP_AIRPLAY_PORT=5000 CP_RECEIVER=stock210 CP_SOURCE_VERSION=210.81
    export CP_IE_MONITOR_SECONDS=0 CP_WIFI_WMM_TUNE=0 CP_WIFI_TX_POWER=off CP_UAPUTL="$U"
    export CARPLAY_SI_POLICY_PATH="$D/policy.conf" CP_WIFI_INTERNET_CACHE="$D/wifi_internet"
    export IAP2_VEHICLE_ENGINE=gasoline
    export LD_LIBRARY_PATH="$LIBS"
}

: > "$LOG" 2>/dev/null
say "=== Wireless CarPlay MHI2 - Stufe 3c: Sitzung ueber den Smartphone-Dienst ==="
case "$AKTION" in pruefung|start) ;; *) say "!! unbekannte AKTION"; exit 1 ;; esac
for f in stufe1c.lst stufe1a.lst stufe2.lst wcp_sum wireless-daemon wireless_autoconf libcarplay_hook.stufe2.so airplay210.profile; do
    [ -f "$SRC_DIR/$f" ] || { say "!! $SRC_DIR/$f fehlt"; exit 1; }
done
aufraeumen
mkdir -p "$T/cfg" 2>/dev/null
chmod 700 "$T" 2>/dev/null
mkdir -p "$D" 2>/dev/null
chmod 700 "$D" 2>/dev/null
( echo x > "$D/probe.a" ) 2>/dev/null && mv "$D/probe.a" "$D/probe.b" 2>/dev/null
if [ -f "$D/probe.b" ]; then rm -f "$D/probe.b"; else say "!! $D ist nicht nutzbar (Anlegen oder Umbenennen geht nicht)"; ende 1; fi
cp "$SRC_DIR/wcp_sum" "$T/wcp_sum" && chmod 755 "$T/wcp_sum" || { say "!! /tmp nicht beschreibbar"; ende 1; }
set -- $("$T/wcp_sum" "$LISTE" 2>/dev/null)
_x=${1:-}
[ "${#_x}" = 64 ] || { say "!! Pruefprogramm laeuft nicht"; ende 1; }

say ""
say "--- 1. Voraussetzungen ---"
OK=1
LISTE_C=$LISTE
LISTE=$SRC_DIR/stufe1a.lst
if pruefe "$BT" btstack.neu; then say "btstack: GEAENDERT (wie eingebaut)"; else say "!! btstack ist nicht die geaenderte Fassung"; OK=0; fi
LISTE=$LISTE_C
if [ -f "$BDADDR" ]; then say "Bluetooth-Eingriff: Adressdatei vorhanden"; else say "!! Bluetooth-Eingriff: Adressdatei fehlt"; OK=0; fi
if [ -x "$U" ]; then
    mit_grenze 10 "$T/bss.txt" "$U" -i uap0 sys_cfg_bss_status
    BSS=0
    while IFS= read -r z; do case "$z" in *"BSS status = started"*) BSS=1 ;; esac; done < "$T/bss.txt"
    if [ "$BSS" = 1 ]; then say "Zugangspunkt: sendet"; else say "!! Zugangspunkt sendet nicht - bitte den Hotspot im MMI einschalten"; OK=0; fi
else
    say "!! uaputl fehlt"; OK=0
fi
if laeuft wcp_daemon || laeuft wireless-daemon; then say "!! Der Dienst laeuft bereits"; OK=0; else say "Dienst: laeuft nicht (richtig so)"; fi
if laeuft dio_manager; then say "!! Ein iPhone haengt am Kabel (dio_manager laeuft) - bitte abziehen"; OK=0; else say "Kabel-CarPlay: nicht aktiv (richtig so)"; fi
if [ -e "$PENDING" ]; then say "!! Steuermarke $PENDING liegt noch da - bitte MMI neu starten"; OK=0; fi
DHCP2_VOR=0; [ -e "$DHCP2" ] && DHCP2_VOR=1
if have pidin; then pidin info > "$T/pi.txt" 2>&1; while IFS= read -r z; do case "$z" in *[Bb]oot[Tt]ime*|*BootTime*) say "MMI: $z" ;; esac; done < "$T/pi.txt"; fi
date > "$T/d.txt" 2>&1 && zeige_ab "$T/d.txt" 1
[ "$OK" = 1 ] || { say "ERGEBNIS Voraussetzungen: NICHT erfuellt - es wird nichts gestartet"; ende 1; }
say "ERGEBNIS Voraussetzungen: erfuellt"

ports() { # zeigt lauschende Ports der Empfaengerseite
    have netstat || return 0
    netstat -an > "$T/n.txt" 2>&1
    _c=0
    while IFS= read -r z; do
        case "$z" in *LISTEN*) case "$z" in *.5000\ *|*.5001\ *|*.7000\ *|*.7100\ *|*.57343\ *|*.5353\ *) say "    lauscht: $z"; _c=$((_c+1)) ;; esac ;; esac
    done < "$T/n.txt"
    [ "$_c" = 0 ] && say "    (keiner der Ports 5000, 5001, 7000, 7100, 57343 lauscht)"
}
prozesse() { # prozesse <muster>: gibt die Prozessnummern aus
    pidin arg > "$T/p.txt" 2>&1
    while read -r a b c; do case "$b $c" in *$1*) case "$a" in *[!0-9]*) ;; *) echo "$a" ;; esac ;; esac; done < "$T/p.txt"
}
# Strassen-, Ziel- und Titelnamen aus der Routenfuehrung und den Medien ausblenden
privat() { sed -e 's/road=.*/road=<ausgelassen>/' -e 's/desc=.*/desc=<ausgelassen>/' -e 's/carplay_icon_[^ ]*/carplay_icon_<app>/' -e 's/[Dd]estination[^ ]*[ =:].*/destination <ausgelassen>/' -e 's/[Tt]itle[ =:].*/title <ausgelassen>/' -e 's/[Aa]rtist[ =:].*/artist <ausgelassen>/' -e 's/[Aa]lbum[ =:].*/album <ausgelassen>/' -e 's/[Nn]ame[ :=].*/name <ausgelassen>/' -e 's/peer-[0-9a-f]*/peer-<ausgelassen>/g'; }
zeige_p() { # zeige_p <datei> <ab_zeile> <kennung>
    maske "$1" | privat | sed -n "$2,\$p" | while IFS= read -r z; do
        case "$z" in
            *"$GEHEIM1"*|*"$GEHEIM2"*) say "  $3 <Zeile mit Zugangsdaten ausgelassen>" ;;
            *) say "  $3 $z" ;;
        esac
    done
}

say ""
say "--- 2. Voraussetzungen fuer den Betrieb ueber den Smartphone-Dienst ---"
H=${H:-/mnt/app/root/hooks}
PENV=${PENV:-/mnt/persist/carplay/wireless_carplay.env}
WLOGF=${WLOGF:-/tmp/carplay_wireless.log}
OK=1
for f in wireless_si_runtime.sh wireless_runtime wireless-daemon wireless_config_mhi2.sh wireless_autoconf carplay_startup.sh carplay.env dio_manager.json libcarplay_hook.so airplay210.profile; do
    [ -f "$H/$f" ] || { say "!! fehlt: $H/$f (Stufe 3b nicht eingebaut?)"; OK=0; }
done
SIW=0
if have pidin; then
    pidin arg > "$T/p.txt" 2>&1
    while IFS= read -r z; do
        case "$z" in *si-wireless/stock/smartphone_integrator*) ;; *si-wireless/smartphone_integrator*) SIW=1 ;; esac
    done < "$T/p.txt"
fi
if [ "$SIW" = 1 ]; then say "Smartphone-Dienst: angepasste Fassung laeuft"
else say "!! Es laeuft der Original-Smartphone-Dienst. Erst die Einmal-Freigabe mit WLAN setzen und das MMI neu starten."; OK=0; fi
if laeuft wireless_runtime; then say "!! Die Startkette laeuft bereits"; OK=0; fi
# Der Adapter im Smartphone-Dienst braucht bis zu 90 s, bis er bereit ist oder aufgibt.
SILOG=${SILOG:-/tmp/carplay_si_startup.log}
if [ "$OK" = 1 ]; then
    AD=warte; I=0
    while [ "$AD" = warte ] && [ "$I" -le 100 ]; do
        if [ -f "$SILOG" ]; then
            while IFS= read -r z; do
                case "$z" in
                    *"slot table published"*) AD=bereit ;;
                    *"[si-adapter] disabled at"*) AD=aus; say "    $z" ;;
                esac
            done < "$SILOG"
        fi
        [ "$AD" = warte ] || break
        [ "$I" = 0 ] && say "Warte auf den Adapter im Smartphone-Dienst (hoechstens 100 s) ..."
        sleep 5; I=$((I+5))
    done
    case "$AD" in
        bereit) say "Adapter im Smartphone-Dienst: bereit" ;;
        aus) say "!! Der Adapter im Smartphone-Dienst hat sich abgeschaltet"; OK=0 ;;
        *) say "!! Der Adapter im Smartphone-Dienst meldet sich nicht"; OK=0 ;;
    esac
    if [ "$OK" = 0 ] && [ -f "$SILOG" ]; then say "Protokoll des Adapters:"; maske "$SILOG" | while IFS= read -r z; do say "    $z"; done; fi
fi
[ "$OK" = 1 ] || { say "ERGEBNIS: Voraussetzungen fuer den SI-Betrieb NICHT erfuellt - es wird nichts gestartet"; ende 1; }
say "ERGEBNIS: Voraussetzungen fuer den SI-Betrieb erfuellt"

regeln() { # zaehlt Filterregeln in einer Ausgabe von pfctl
    _n=0
    while IFS= read -r z; do case "$z" in pass\ *|block\ *|scrub\ *|anchor\ *) _n=$((_n+1)) ;; esac; done < "$1"
    echo "$_n"
}
# --- Netzregeln vorbereiten (noch nichts laden) ---
have pfctl || { say "!! pfctl fehlt"; ende 1; }
mit_grenze 10 "$T/pf0.txt" pfctl -sr
PFQ=""
E1=0; M0=0; P0=0; E0=0
while IFS= read -r z; do
    case "$z" in *" ecm1 "*) E1=1 ;; esac
    case "$z" in *"(mlan0)"*) M0=1 ;; esac
    case "$z" in *" ppp0 "*) P0=1 ;; esac
    case "$z" in *" ecm0 "*) E0=1 ;; esac
    case "$z" in *"on uap0"*"port = 5353"*|*"on uap0"*"5000:5001"*) say "!! Auf uap0 sind schon AirPlay-Regeln geladen - Abbruch"; ende 1 ;; esac
done < "$T/pf0.txt"
if [ "$E1" = 1 ]; then PFQ=/etc/pf.ecm0.conf
elif [ "$M0" = 1 ]; then PFQ=/etc/pf.mlan0.conf
elif [ "$P0" = 1 ] && [ "$E0" = 1 ]; then PFQ=/etc/pf.conf
elif [ "$P0" = 1 ]; then PFQ=/etc/pf.ppp0.conf
fi
[ -n "$PFQ" ] && [ -f "$PFQ" ] || { say "!! Geltende Regeldatei nicht bestimmbar - Abbruch, nichts gestartet"; ende 1; }
grep -v '^load anchor' "$PFQ" > "$T/pf_orig.conf"
cat > "$T/pf_zusatz.txt" <<'PFR'
# Wireless CarPlay auf dem Zugangspunkt (Test, nur im Arbeitsspeicher)
pass in quick on $wlan_if inet proto udp from any to 224.0.0.251 port 5353 allow-opts queue(control_out, control_ack)
pass in quick on $wlan_if inet6 proto udp from any to FF02::FB port 5353 allow-opts queue(control_out, control_ack)
pass in quick on $wlan_if proto tcp from any to ($wlan_if) port { 5000:5001, 5010, 6000:6001, 6032, 6200 } keep state allow-opts queue(control_out, control_ack)
pass in quick on $wlan_if proto tcp from any to ($wlan_if) port { 6030:6031, 6100, 7000:7001, 7100 } keep state allow-opts queue(video_out, video_ack)
pass in quick on $wlan_if proto udp from any to ($wlan_if) port { 5001, 5020, 5353, 6000:6003, 6010:6011, 6020:6021, 7010:7011, 7070:7071 } keep state allow-opts queue(audio_out, audio_ack)
pass out quick on $wlan_if inet proto udp from any to 224.0.0.251 port 5353 allow-opts queue(control_out, control_ack)
pass out quick on $wlan_if inet6 proto udp from any to FF02::FB port 5353 allow-opts queue(control_out, control_ack)
pass out quick on $wlan_if proto tcp from ($wlan_if) to any port { 5000:5001, 5010, 6000:6001, 6032, 6200, 7000:7001 } keep state allow-opts queue(control_out, control_ack)

PFR
NA=0; while IFS= read -r z; do case "$z" in "# WLAN to WLAN traffic"*) NA=$((NA+1)) ;; esac; done < "$T/pf_orig.conf"
[ "$NA" = 1 ] || { say "!! Einfuegestelle in $PFQ nicht genau einmal vorhanden ($NA) - Abbruch"; ende 1; }
: > "$T/pf_neu.conf"
while IFS= read -r z; do
    case "$z" in "# WLAN to WLAN traffic"*) cat "$T/pf_zusatz.txt" >> "$T/pf_neu.conf" ;; esac
    echo "$z" >> "$T/pf_neu.conf"
done < "$T/pf_orig.conf"
mit_grenze 15 "$T/pfn0.txt" pfctl -nvf "$T/pf_orig.conf"; R0=$RC
mit_grenze 15 "$T/pfn1.txt" pfctl -nvf "$T/pf_neu.conf"; R1=$RC
Z_LIVE=$(regeln "$T/pf0.txt"); Z_ORIG=$(regeln "$T/pfn0.txt"); Z_NEU=$(regeln "$T/pfn1.txt")
say "Netzregeln: gilt $PFQ; Regeln jetzt $Z_LIVE, Werksdatei $Z_ORIG (Pruefung $R0), mit Zusatz $Z_NEU (Pruefung $R1)"
if [ "$R0" != 0 ] || [ "$R1" != 0 ] || [ "$Z_LIVE" != "$Z_ORIG" ] || [ "$Z_NEU" -le "$Z_ORIG" ]; then
    say "!! Die Regeldateien lassen sich nicht sicher pruefen - Abbruch, nichts gestartet, nichts geaendert"
    N=0; while IFS= read -r z; do N=$((N+1)); [ "$N" -le 12 ] && say "    $z"; done < "$T/pfn1.txt"
    ende 1
fi
PF0=$(summe "$T/pf0.txt")
# --- Adresse des iPhones (wie Stufe 1c) ---
if [ -f "$SRC_DIR/iphone_bt.txt" ]; then
    IFS= read -r TEL < "$SRC_DIR/iphone_bt.txt"
    TEL=$(echo "$TEL" | sed 's/[^0-9A-Fa-f:]//g')
    case "$TEL" in
        $MACRE) say "Adresse des iPhones: gelesen (wird nicht angezeigt)" ;;
        *) say "!! iphone_bt.txt hat nicht die Form AA:BB:CC:DD:EE:FF - es wird nicht angewaehlt"; TEL="" ;;
    esac
    if [ -n "$TEL" ] && [ -e "$PROBE" ]; then say "!! $PROBE liegt schon da - es wird nicht angewaehlt"; TEL=""; fi
else
    say "Keine iphone_bt.txt auf der Karte: das Auto waehlt das iPhone nicht an."
fi


say ""
say "--- 3. Netzregeln laden, Startkette starten, $DAUER s ---"
say "Bitte beobachten: Bildschirm des MMI, Tonquelle, iPhone. Kein iPhone ans Kabel."
say "Nach etwa 30 s fragt das MMI, ob CarPlay aktiviert werden soll: bitte bestaetigen."
mit_grenze 10 "$T/ie_vor.txt" "$U" -i uap0 sys_cfg_custom_ie
IE_VOR=$(summe "$T/ie_vor.txt")
ls "$KERN" > "$T/k0.txt" 2>/dev/null
MD0=$(prozesse mdnsd)
VERBOSE_NEU=0
if [ ! -e /tmp/carplay_verbose ]; then ( echo 1 > /tmp/carplay_verbose ) 2>/dev/null && VERBOSE_NEU=1; fi
anz() { if [ -f "$1" ]; then zeilen "$1"; else echo 0; fi; }
HL0=$(anz /tmp/carplay_hook.log); WZ=$(anz "$WLOGF"); SL0=0; KL0=$(anz /tmp/carplay_wrapper.log)
ERG=0
GEAENDERT=1
mit_grenze 15 "$T/pfl.txt" pfctl -f "$T/pf_neu.conf"; PF_NEU=1
say "Netzregeln mit Zusatz geladen (Rueckgabe $RC)"; [ "$RC" = 0 ] || zeige_ab "$T/pfl.txt" 1
kette() {
    ( unset LD_PRELOAD; cd "$H" && exec sh "$H/wireless_si_runtime.sh" ) > "$T/rt.out" 2>&1 &
    DD=$!
}
geheim() {   # Netzname und Passwort nur zum Ausblenden lesen, nie anzeigen
    [ -r "$PENV" ] || return 0
    _s=$( . "$PENV" >/dev/null 2>&1; echo "${CP_SSID:-}" ); [ -n "$_s" ] && GEHEIM1=$_s
    _s=$( . "$PENV" >/dev/null 2>&1; echo "${CP_PASSPHRASE:-}" ); [ -n "$_s" ] && GEHEIM2=$_s
}
# zwischen: sichert waehrend des Laufs einen Zwischenstand auf die Karte, damit die Messwerte
# auch dann da sind, wenn der Lauf vorzeitig endet.
ZW=$SRC_DIR/stufe3c_zwischenstand.log
zwischen() {
    { echo "=== Zwischenstand nach $I s ==="
      cat "$LOG"
      if [ -f /tmp/carplay_hook.log ]; then
          echo "--- Ton und Bild (Auszug) ---"
          maske /tmp/carplay_hook.log | privat | grep -e NVAUDIO -e 'audio]' -e WAUDIO -e SETUP -e ' screen socket' -e IAPCH
      fi
      if [ -f "$SILOG" ]; then echo "--- Smartphone-Dienst ---"; maske "$SILOG" | privat; fi
    } > "$T/zw.txt" 2>/dev/null
    while IFS= read -r z; do
        case "$z" in *"$GEHEIM1"*|*"$GEHEIM2"*) ;; *) echo "$z" ;; esac
    done < "$T/zw.txt" > "$ZW" 2>/dev/null
    sync
}
kette
STARTS=1
I=0
VERB=0
DTOT=0
while [ "$I" -lt "$DAUER" ]; do
    sleep 5; I=$((I+5))
    geheim
    if [ -n "$TEL" ]; then
        case "$I" in
            25) PROBE_NEU=1; echo "$TEL $I $I" > "$PROBE"; say "  >> Anstoss $I s: das Auto waehlt das iPhone an" ;;
            70) if [ "$VERB" = 0 ]; then echo "$TEL $I $I" > "$PROBE"; say "  >> zweiter Anstoss $I s"; fi ;;
        esac
    fi
    N=$(anz "$WLOGF")
    if [ "$N" -gt "$WZ" ]; then
        if [ $((N-WZ)) -gt 80 ]; then say "  W| ($((N-WZ-80)) Zeilen uebersprungen)"; WZ=$((N-80)); fi
        zeige_p "$WLOGF" $((WZ+1)) "W|"; WZ=$N
    fi
    if [ -f "$WLOGF" ]; then while IFS= read -r z; do case "$z" in *"RFCOMM connected"*) VERB=1 ;; esac; done < "$WLOGF"; fi
    if [ "$DTOT" = 0 ] && ! kill -0 "$DD" 2>/dev/null; then
        wait "$DD" 2>/dev/null; R=$?
        say "  Startkette beendet sich nach $I s mit Rueckgabe $R"
        [ -s "$T/rt.out" ] && zeige_p "$T/rt.out" 1 "R|"
        case "$R" in
            75|76) if [ "$STARTS" -lt 12 ]; then STARTS=$((STARTS+1)); kette; else DTOT=1; fi ;;
            *) DTOT=1 ;;
        esac
    fi
    [ $((I%30)) = 0 ] && zwischen
    case "$I" in 30|120|240|360) say "  ... $I von $DAUER s"; ports ;; esac
done

say ""
say "--- 4. Dienst beenden, Kennzeichen entfernen, Netzregeln zurueck ---"
if kill -0 "$DD" 2>/dev/null; then kill "$DD" 2>/dev/null; sleep 3; kill -0 "$DD" 2>/dev/null && kill -9 "$DD" 2>/dev/null; fi
DD=""
if have slay; then slay -f wireless_runtime >/dev/null 2>&1; sleep 1; slay -f wireless-daemon >/dev/null 2>&1; sleep 1; fi
if laeuft wireless-daemon || laeuft wireless_runtime; then say "!! Der Dienst laeuft noch - bitte MMI neu starten"; ERG=2; else say "Dienst: beendet"; fi
for p in $(prozesse mdnsd); do
    ALT=0; for q in $MD0; do [ "$p" = "$q" ] && ALT=1; done
    if [ "$ALT" = 0 ]; then kill "$p" 2>/dev/null; sleep 1; kill -9 "$p" 2>/dev/null; say "mdnsd (waehrend des Laufs gestartet, Nr. $p): beendet"; fi
done
N=$(anz "$WLOGF"); [ "$N" -gt "$WZ" ] && zeige_p "$WLOGF" $((WZ+1)) "W|"
if [ -r "$PENV" ]; then
    if ( unset LD_PRELOAD; . "$H/carplay.env"; . "$PENV"; export IPL_CONFIG_DIR="$H" IPL_CONFIG_DIR_DIO_MANAGER="$H" CP_MODEL=MIB2 CP_HARDWARE=1.0.0 CP_SERIAL=Media_1.0.61.1 CP_WIFI_TX_POWER=off CP_WIFI_WMM_TUNE=0; NAME=wireless-daemon mit_grenze 30 "$T/cl.txt" "$H/wireless-daemon" --clear-ie; echo "$RC" > "$T/cl.rc" ); then :; fi
    RC=$(cat "$T/cl.rc" 2>/dev/null); RC=${RC:-1}
    say "Kennzeichen entfernen: Rueckgabe $RC"; [ -f "$T/cl.txt" ] && zeige_ab "$T/cl.txt" 1
else
    say "Geraetekonfiguration $PENV nicht vorhanden - Kennzeichen wurden nicht gesetzt"
fi
mit_grenze 10 "$T/ie_nach.txt" "$U" -i uap0 sys_cfg_custom_ie
IE_NACH=$(summe "$T/ie_nach.txt")
if [ "$IE_VOR" = "$IE_NACH" ] && [ "$IE_VOR" != keine ]; then say "ERGEBNIS Rueckbau Zugangspunkt: Zusatzplaetze wie vorher"
else say "!! ERGEBNIS Rueckbau Zugangspunkt: Zusatzplaetze weichen ab - ein Neustart des MMI stellt sie zurueck"; ERG=2; fi
mit_grenze 15 "$T/pfl.txt" pfctl -f "$T/pf_orig.conf"; PF_NEU=0
mit_grenze 10 "$T/pf1.txt" pfctl -sr
PF1=$(summe "$T/pf1.txt")
if [ "$PF0" = "$PF1" ] && [ "$PF0" != keine ]; then say "ERGEBNIS Rueckbau Netzregeln: wie vorher ($(regeln "$T/pf1.txt") Regeln)"
else say "!! ERGEBNIS Rueckbau Netzregeln: weichen ab (vorher $Z_LIVE, jetzt $(regeln "$T/pf1.txt") Regeln) - ein Neustart des MMI stellt sie zurueck"; ERG=2; fi
[ "${PROBE_NEU:-0}" = 1 ] && rm -f "$PROBE" 2>/dev/null
[ "$VERBOSE_NEU" = 1 ] && rm -f /tmp/carplay_verbose 2>/dev/null

say ""
say "--- 5. Aufnahme ---"
ports
if laeuft dio_manager; then say "dio_manager laeuft (vom Smartphone-Dienst gestartet; wird von diesem Skript nicht beendet)"; else say "dio_manager laeuft nicht"; fi
zeige_neu() {   # zeige_neu <datei> <alte_zeilenzahl> <hoechstens>
    [ -f "$1" ] || { say "Protokolldatei $1: nicht vorhanden"; return 0; }
    N=$(zeilen "$1"); AB=$(($2+1)); [ "$N" -lt "$2" ] && AB=1
    [ $((N-AB)) -ge "$3" ] && AB=$((N-$3+1))
    say "Protokolldatei $1: Zeilen $AB bis $N"
    maske "$1" | privat | sed -n "$AB,\$p" | while IFS= read -r z; do
        case "$z" in *"$GEHEIM1"*|*"$GEHEIM2"*|*"Cached transient icon"*) ;; *) echo "    $z" >> "$LOG" ;; esac
    done
}
zeige_neu /tmp/carplay_si_startup.log "$SL0" 200
zeige_neu /tmp/carplay_wrapper.log "$KL0" 120
zeige_neu /tmp/carplay_hook.log "$HL0" 2000
if have sloginfo; then
    sloginfo 2>/dev/null > "$T/sl.txt"
    grep -i -e touchpad -e knob -e carplay -e airplay -e dio_manager -e smartphone -e PPSObject -e EventReader -e NowPlaying "$T/sl.txt" > "$T/sl3.txt" 2>/dev/null
    # Titel, Namen und Rufnummern stehen in den Attributzeilen des dio_manager: nie mitnehmen
    grep -v -e PPSAttribute -e Attribute -e CallState "$T/sl3.txt" > "$T/sl2.txt" 2>/dev/null
    N=$(zeilen "$T/sl2.txt"); AB=1; [ "$N" -gt 400 ] && AB=$((N-399))
    say "Titelweg: $(grep -c 'PPSObject.*path' "$T/sl3.txt" 2>/dev/null) x abonniert, $(grep -c updateNowPlayingTrackInfo "$T/sl3.txt" 2>/dev/null) x Titel gemeldet"
    say "Systemprotokoll, Zeilen zu Touchpad/Knopf/CarPlay: $N (die letzten 400 im Protokoll auf der Karte)"
    maske "$T/sl2.txt" | privat | sed -n "$AB,\$p" | while IFS= read -r z; do
        case "$z" in *"$GEHEIM1"*|*"$GEHEIM2"*) ;; *) echo "    $z" >> "$LOG" ;; esac
    done
fi
ls "$KERN" > "$T/k1.txt" 2>/dev/null
NEU=""
while IFS= read -r n; do
    A=0; while IFS= read -r o; do [ "$n" = "$o" ] && A=1; done < "$T/k0.txt"
    [ "$A" = 0 ] && NEU="$NEU $n"
done < "$T/k1.txt"
if [ -n "$NEU" ]; then
    say "!! Neue Speicherabbilder waehrend des Laufs:$NEU"
    mkdir -p "$SRC_DIR/kern" 2>/dev/null
    for n in $NEU; do
        case "$n" in *dio_manager*|*mdnsd*|*smartphone*|*wireless*) if cp "$KERN/$n" "$SRC_DIR/kern/$n" 2>/dev/null; then say "    auf die Karte kopiert: kern/$n"; else say "    Kopieren fehlgeschlagen: $n"; fi ;; esac
    done
    sync
else
    say "Keine neuen Speicherabbilder."
fi
ende "$ERG"
