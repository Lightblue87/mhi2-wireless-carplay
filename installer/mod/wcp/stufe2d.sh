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
DAUER=${DAUER:-150}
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
    else say "=== Ende. Dienst und dio_manager sind beendet; dauerhaft wurde nichts geaendert. ==="; fi
    exit "$1"
}
# notaus: bei Abbruch des Skripts den Dienst beenden und /tmp/wcp leeren.
notaus() {
    if [ -n "$DD" ]; then kill "$DD" 2>/dev/null; sleep 1; kill -9 "$DD" 2>/dev/null; fi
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
say "=== Wireless CarPlay MHI2 - Stufe 2d: erste vollstaendige Sitzung ==="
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
if [ -f "$T/p.txt" ]; then while IFS= read -r z; do case "$z" in *btstack*) say "    Prozess vorher: $z" ;; esac; done < "$T/p.txt"; fi

say ""
say "--- 2. Programme nach /tmp/wcp ---"
cp "$SRC_DIR/wireless-daemon" "$T/wcp_daemon" && cp "$SRC_DIR/wireless_autoconf" "$T/wcp_autoconf" || { say "!! Kopieren fehlgeschlagen"; ende 1; }
chmod 755 "$T/wcp_daemon" "$T/wcp_autoconf"
pruefe "$T/wcp_daemon" wireless-daemon || ende 1
pruefe "$T/wcp_autoconf" wireless_autoconf || ende 1

say ""
say "--- 3. Geraetedaten erzeugen (nur lesen, Ergebnis bleibt im fluechtigen Speicher) ---"
if have ldd; then
    if NAME=wcp_autoconf LD_LIBRARY_PATH="$LIBS" mit_grenze 8 "$T/ldd.txt" ldd "$T/wcp_autoconf"; then
        say "Bibliotheken des Hilfsprogramms (Rueckgabe $RC):"; zeige_ab "$T/ldd.txt" 1
    else
        say "ldd lief in die Zeitgrenze"
    fi
fi
mit_grenze 10 "$T/ie_vor.txt" "$U" -i uap0 sys_cfg_custom_ie
say "Zusatzplaetze des Zugangspunkts vorher ($(zeilen "$T/ie_vor.txt") Zeilen):"; zeige_ie "$T/ie_vor.txt"
IE_VOR=$(summe "$T/ie_vor.txt")
cat > "$T/cfg/dio_manager.json" <<'JSON'
{"iap2":{"accessoryIdentification":{"displayName":"AUDI MMI","manufacturer":"HARMAN","firmwareVersion":"CLU6_MMX2_AU_ER_G22_314PROD"}}}
JSON
# Hotspot-Konfiguration: Arbeitskopie in /tmp/wcp. Gezeigt wird nur der Aufbau.
# Steht der Kanal auf 0 (automatische Wahl), traegt die Kopie den Kanal ein, auf
# dem der Zugangspunkt gerade sendet. Die Datei des Geraets bleibt unberuehrt.
if [ -f "$UCFG" ]; then
    cp "$UCFG" "$T/uaputl.cfg" && chmod 600 "$T/uaputl.cfg"
    sed 's/^[ 	]*//' "$T/uaputl.cfg" > "$T/c.txt"
    KAN_CFG=""
    say "Hotspot-Konfiguration (Aufbau, ohne Zugangsdaten):"
    while IFS= read -r z; do
        case "$z" in
            ''|'#'*) ;;
            *=*)
                k=${z%%=*}; v=${z#*=}; k=${k%% *}
                case "$k" in
                    SSID|PSK|Key_0|Key_1|Key_2|Key_3|AP_MAC) v=${v#\"}; v=${v%\"}; say "    $k: <${#v} Zeichen>" ;;
                    Channel) KAN_CFG=${v%%,*}; say "    $k=$v" ;;
                    *) say "    $k=$v" ;;
                esac ;;
            *) say "    $z" ;;
        esac
    done < "$T/c.txt"
    if [ "$KAN_CFG" = 0 ]; then
        mit_grenze 10 "$T/ch.txt" "$U" -i uap0 sys_cfg_channel
        KAN=""
        while IFS= read -r z; do
            case "$z" in Channel\ =\ *) KAN=${z#Channel = }; KAN=${KAN%%[!0-9]*} ;; esac
        done < "$T/ch.txt"
        zeige_ab "$T/ch.txt" 1
        case "$KAN" in
            [1-9]|1[0-3])
                sed "s/^\([ 	]*Channel[ 	]*=[ 	]*\)0/\1$KAN/" "$T/uaputl.cfg" > "$T/u2.cfg" && cp "$T/u2.cfg" "$T/uaputl.cfg"
                say "Kanal steht auf automatisch (0); fuer diesen Lauf gilt der aktuelle Kanal $KAN" ;;
            *) say "!! Aktueller Kanal nicht lesbar" ;;
        esac
    fi
else
    say "!! $UCFG fehlt"
fi
if NAME=wcp_autoconf LD_LIBRARY_PATH="$LIBS" mit_grenze 30 "$T/ac.txt" "$T/wcp_autoconf" --output "$D/wcp.env" --uaputl "$U" --uaputl-cfg "$T/uaputl.cfg" --bt-address "$BDADDR"; then
    say "Hilfsprogramm: Rueckgabe $RC"
else
    say "Hilfsprogramm: Zeitgrenze (30 s) - beendet"
fi
if [ -f "$D/wcp.env" ]; then
    chmod 600 "$D/wcp.env" 2>/dev/null
    # Werte ohne Fremdprogramm lesen; sie dienen nur dem Auslassen von Zeilen.
    CP_SSID=""; CP_PASSPHRASE=""; CP_CHANNEL=""; CP_IE_INDEX=""; CP_IP_ADDRESS=""
    . "$D/wcp.env" >/dev/null 2>&1
    S1=$CP_SSID; S2=$CP_PASSPHRASE
    KURZ="Kanal ${CP_CHANNEL:-?}, Zusatzplatz ${CP_IE_INDEX:-?}, Adresse des Zugangspunkts ${CP_IP_ADDRESS:-?}"
    unset CP_SSID CP_PASSPHRASE CP_BT_MAC CP_DEVICE_ID CP_SERIAL CP_MODEL CP_HARDWARE CP_CHANNEL CP_IE_INDEX CP_IP_ADDRESS CP_PAIRING_ID
    if [ -z "$S1" ] || [ -z "$S2" ]; then
        say "!! Netzname oder Passwort nicht lesbar - Abbruch, es wird nichts angezeigt oder gestartet"
        ende 1
    fi
    GEHEIM1=$S1; GEHEIM2=$S2
fi
zeige_ab "$T/ac.txt" 1
if [ "$RC" != 0 ] || [ ! -f "$D/wcp.env" ]; then
    say "ERGEBNIS Geraetedaten: NICHT erzeugt (75 = noch nicht bereit, 76 = Hotspot aus, 78 = Daten passen nicht)"
    [ -e "$PENDING" ] && say "!! Steuermarke $PENDING ist liegen geblieben (verschwindet beim Neustart)"
    ende 1
fi
say "Erzeugte Einstellungen (nur die Namen):"
while IFS= read -r z; do
    case "$z" in export\ *=*) z=${z#export }; say "    ${z%%=*}" ;; esac
done < "$D/wcp.env"
say "    $KURZ"
say "ERGEBNIS Geraetedaten: erzeugt"

say ""
say "--- 4. Dienst prueft seine Einstellungen (--check-config) ---"
if ( umgebung; NAME=wcp_daemon mit_grenze 20 "$T/cc.txt" "$T/wcp_daemon" --check-config; echo "$RC" > "$T/cc.rc" ); then :; fi
RC=$(cat "$T/cc.rc" 2>/dev/null); RC=${RC:-1}
zeige_ab "$T/cc.txt" 1
if [ "$RC" = 0 ]; then say "ERGEBNIS Einstellungen: angenommen"; else say "ERGEBNIS Einstellungen: NICHT angenommen (Rueckgabe $RC)"; ende 1; fi


# umgebung_dio: Umgebung fuer dio_manager wie beim Werksstart (smartphone_integrator.json),
# dazu die Angaben, die das Zusatzmodul braucht. Alle Schreibziele im fluechtigen Speicher.
umgebung_dio() {
    unset LD_PRELOAD CP_SI_CONTROL CP_SI_EPOCH CP_SI_SESSION CP_SI_LINK CP_SI_PARENT_PID CP_SI_STATE_SOCKET
    unset CP_MDNS_MANAGED CP_MDNS_BINARY CP_MFI_CERT_FILE CP_MFI_KEY_FILE CP_WIFI_INTERNET
    . "$D/wcp.env"
    export CP_MODEL=MIB2 CP_HARDWARE=1.0.0 CP_SERIAL=Media_1.0.61.1
    export IPL_CONFIG_DIR=/etc/eso/production IPL_CONFIG_DIR_DIO_MANAGER=/etc/eso/production
    export CP_AIRPLAY_PORT=5000 CP_RECEIVER=stock210 CP_SOURCE_VERSION=210.81
    export CARPLAY_DIO_OWNER_MODE=wireless CP_PAIRING_DIR="$R2/pairing"
    export CARPLAY_DIO_WIRED_PRIORITY_LOCK="$R2/wired.lock" CARPLAY_DIO_OWNER_LOCK="$R2/owner.lock"
    export OWNER_FILE="$R2/generation" CP_MDNS_MARKER="$R2/mdns_marker"
    export AUDIO_AMP_MODE=stock AUDIO_DEVA_PATCHED=0 AUDIO_EXTERNAL_AMP=0 AUDIO_SPATIAL=0 AUDIO_SPATIAL_ATMOS=0
    export LD_LIBRARY_PATH="/mnt/app/eso/lib:$LIBS"
    export LD_PRELOAD="$R2/libcarplay_hook.so"
}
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

say ""
say "--- 5. Vorbereitung: Zusatzmodul, Netzregeln, Adresse des iPhones ---"
[ -x "$DIODIR/dio_manager" ] || { say "!! $DIODIR/dio_manager fehlt"; ende 1; }
mkdir -p "$R2/pairing" 2>/dev/null; chmod 700 "$R2" "$R2/pairing" 2>/dev/null
cp "$SRC_DIR/libcarplay_hook.stufe2.so" "$R2/libcarplay_hook.so" && cp "$SRC_DIR/airplay210.profile" "$R2/airplay210.profile" || { say "!! Kopieren nach $R2 fehlgeschlagen"; ende 1; }
chmod 755 "$R2/libcarplay_hook.so"; chmod 644 "$R2/airplay210.profile"
LISTE=$SRC_DIR/stufe2.lst
pruefe "$R2/libcarplay_hook.so" libcarplay_hook.stufe2.so || ende 1
pruefe "$R2/airplay210.profile" airplay210.profile || ende 1
ls "$KERN" > "$T/k0.txt" 2>/dev/null
MD0=$(prozesse mdnsd)
say "mdnsd vorher: ${MD0:-laeuft nicht}"
if have pidin; then
    pidin -p smartphone_integrator env > "$T/e.txt" 2>&1
    say "Umgebung des Smartphone-Dienstes (Auswahl):"
    while IFS= read -r z; do case "$z" in *IPL_*|*LD_LIBRARY_PATH*|*LD_PRELOAD*|*PATH=*) say "    $z" ;; esac; done < "$T/e.txt"
fi

zeige_p() { # zeige_p <datei> <ab_zeile> <kennung>
    maske "$1" | sed -n "$2,\$p" | while IFS= read -r z; do
        case "$z" in
            *"$GEHEIM1"*|*"$GEHEIM2"*) say "  $3 <Zeile mit Zugangsdaten ausgelassen>" ;;
            *) say "  $3 $z" ;;
        esac
    done
}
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
say "--- 5b. Empfaenger starten (dio_manager mit Zusatzmodul) ---"
say "Bitte den Bildschirm beobachten. Kein iPhone ans Kabel. iPhone entsperrt lassen."
# Ausfuehrliches Protokoll des Zusatzmoduls einschalten (fluechtige Merkdatei)
VERBOSE_NEU=0
if [ ! -e /tmp/carplay_verbose ]; then ( echo 1 > /tmp/carplay_verbose ) 2>/dev/null && VERBOSE_NEU=1; fi
HL0=0; [ -f /tmp/carplay_hook.log ] && HL0=$(zeilen /tmp/carplay_hook.log)
GEAENDERT=1
( umgebung_dio; cd "$DIODIR" && exec "$DIODIR/dio_manager" ) > "$T/dio.log" 2>&1 &
DP=$!
EZ=0
I=0
BEREIT=0
TOT=0
while [ "$I" -lt 40 ]; do
    sleep 2; I=$((I+2))
    N=$(zeilen "$T/dio.log")
    if [ "$N" -gt "$EZ" ]; then zeige_p "$T/dio.log" $((EZ+1)) "E|"; EZ=$N; fi
    while IFS= read -r z; do case "$z" in *"DNSServiceRegister status=0"*) BEREIT=1 ;; esac; done < "$T/dio.log"
    if ! kill -0 "$DP" 2>/dev/null; then wait "$DP" 2>/dev/null; say "!! dio_manager hat sich nach $I s beendet (Rueckgabe $?)."; TOT=1; break; fi
    [ "$BEREIT" = 1 ] && break
done
if [ "$BEREIT" = 1 ]; then
    say "Empfaenger bereit nach $I s."
    say ""
    say "--- 5c. Netzregeln laden, Dienst starten, $DAUER s ---"
    mit_grenze 15 "$T/pfl.txt" pfctl -f "$T/pf_neu.conf"; PF_NEU=1
    say "Netzregeln mit Zusatz geladen (Rueckgabe $RC)"; [ "$RC" = 0 ] || zeige_ab "$T/pfl.txt" 1
    ( umgebung; exec "$T/wcp_daemon" ) > "$T/daemon.log" 2>&1 &
    DD=$!
    DZ=0
    I=0
    DTOT=0
    VERB=0
    while [ "$I" -lt "$DAUER" ]; do
        sleep 5; I=$((I+5))
        if [ -n "$TEL" ]; then
            case "$I" in
                15) PROBE_NEU=1; echo "$TEL $I $I" > "$PROBE"; say "  >> Anstoss $I s: das Auto waehlt das iPhone an" ;;
                60) if [ "$VERB" = 0 ]; then echo "$TEL $I $I" > "$PROBE"; say "  >> zweiter Anstoss $I s"; fi ;;
            esac
        fi
        N=$(zeilen "$T/daemon.log")
        if [ "$N" -gt "$DZ" ]; then
            if [ $((N-DZ)) -gt 80 ]; then say "  D| ($((N-DZ-80)) Zeilen uebersprungen)"; DZ=$((N-80)); fi
            zeige_p "$T/daemon.log" $((DZ+1)) "D|"; DZ=$N
        fi
        N=$(zeilen "$T/dio.log")
        if [ "$N" -gt "$EZ" ]; then
            if [ $((N-EZ)) -gt 80 ]; then say "  E| ($((N-EZ-80)) Zeilen uebersprungen)"; EZ=$((N-80)); fi
            zeige_p "$T/dio.log" $((EZ+1)) "E|"; EZ=$N
        fi
        while IFS= read -r z; do case "$z" in *"RFCOMM connected"*) VERB=1 ;; esac; done < "$T/daemon.log"
        if [ "$DTOT" = 0 ] && ! kill -0 "$DD" 2>/dev/null; then wait "$DD" 2>/dev/null; say "!! Der Dienst hat sich nach $I s beendet (Rueckgabe $?)."; DTOT=1; fi
        if ! kill -0 "$DP" 2>/dev/null; then wait "$DP" 2>/dev/null; say "!! dio_manager hat sich nach $I s beendet (Rueckgabe $?)."; TOT=1; break; fi
        case "$I" in 30|90|145) say "  ... $I von $DAUER s"; ports ;; esac
    done
    say ""
    say "--- 5d. Dienst beenden, Kennzeichen entfernen, Netzregeln zurueck ---"
    if [ "$DTOT" = 0 ]; then
        kill "$DD" 2>/dev/null; sleep 2
        kill -0 "$DD" 2>/dev/null && { kill -9 "$DD" 2>/dev/null; sleep 1; }
        have slay && slay -f wcp_daemon >/dev/null 2>&1
    fi
    DD=""
    if laeuft wcp_daemon; then say "!! Der Dienst laeuft noch - bitte MMI neu starten"; ERG=2; else say "Dienst: beendet"; fi
    N=$(zeilen "$T/daemon.log"); [ "$N" -gt "$DZ" ] && zeige_p "$T/daemon.log" $((DZ+1)) "D|"
    if ( umgebung; NAME=wcp_daemon mit_grenze 30 "$T/cl.txt" "$T/wcp_daemon" --clear-ie; echo "$RC" > "$T/cl.rc" ); then :; fi
    RC=$(cat "$T/cl.rc" 2>/dev/null); RC=${RC:-1}
    say "Kennzeichen entfernen: Rueckgabe $RC"; zeige_ab "$T/cl.txt" 1
    mit_grenze 10 "$T/ie_nach.txt" "$U" -i uap0 sys_cfg_custom_ie
    IE_NACH=$(summe "$T/ie_nach.txt")
    if [ "$IE_VOR" = "$IE_NACH" ] && [ "$IE_VOR" != keine ]; then say "ERGEBNIS Rueckbau Zugangspunkt: Zusatzplaetze wie vorher"
    else say "!! ERGEBNIS Rueckbau Zugangspunkt: Zusatzplaetze weichen ab - ein Neustart des MMI stellt sie zurueck"; ERG=2; fi
    mit_grenze 15 "$T/pfl.txt" pfctl -f "$T/pf_orig.conf"; PF_NEU=0
    mit_grenze 10 "$T/pf1.txt" pfctl -sr
    PF1=$(summe "$T/pf1.txt")
    if [ "$PF0" = "$PF1" ] && [ "$PF0" != keine ]; then say "ERGEBNIS Rueckbau Netzregeln: wie vorher ($(regeln "$T/pf1.txt") Regeln)"
    else say "!! ERGEBNIS Rueckbau Netzregeln: weichen ab (vorher $Z_LIVE, jetzt $(regeln "$T/pf1.txt") Regeln) - ein Neustart des MMI stellt sie zurueck"; ERG=2; fi
else
    [ "$TOT" = 0 ] && say "!! Empfaenger nach 40 s nicht bereit - Dienst wird nicht gestartet, Netzregeln bleiben unberuehrt"
fi
GEZEIGT=$EZ

say ""
say "--- 6. Empfaenger beenden und Aufnahme ---"
if [ "$TOT" = 0 ]; then
    ports
    kill "$DP" 2>/dev/null; sleep 3
    kill -0 "$DP" 2>/dev/null && { say "dio_manager reagiert nicht auf das Beenden - wird hart beendet"; kill -9 "$DP" 2>/dev/null; sleep 1; }
fi
N=$(zeilen "$T/dio.log")
if [ "$N" -gt "$GEZEIGT" ]; then zeige_p "$T/dio.log" $((GEZEIGT+1)) "E|"; fi
if kill -0 "$DP" 2>/dev/null; then say "!! dio_manager laeuft noch - bitte MMI neu starten"; ERG=2; else say "dio_manager: beendet"; fi
DP=""
# mdnsd: nur beenden, was waehrend dieses Laufs dazugekommen ist
for p in $(prozesse mdnsd); do
    ALT=0; for q in $MD0; do [ "$p" = "$q" ] && ALT=1; done
    if [ "$ALT" = 0 ]; then kill "$p" 2>/dev/null; sleep 1; kill -9 "$p" 2>/dev/null; say "mdnsd (waehrend des Laufs gestartet, Nr. $p): beendet"; fi
done
say "Dateien des Zusatzmoduls in $R2 (nur Namen):"
ls -la "$R2" "$R2/pairing" > "$T/r.txt" 2>&1
while IFS= read -r z; do set -- $z; [ $# -ge 9 ] || continue; case "$9" in peer-*) say "    $1 $5 peer-<ausgelassen>" ;; *) say "    $1 $5 $9" ;; esac; done < "$T/r.txt"
[ "$VERBOSE_NEU" = 1 ] && rm -f /tmp/carplay_verbose 2>/dev/null
for f in /tmp/carplay_hook.log /tmp/carplay_wrapper.log /tmp/carplay_wireless.log; do
    [ -f "$f" ] || continue
    N=$(zeilen "$f"); AB=1
    [ "$f" = /tmp/carplay_hook.log ] && AB=$((HL0+1))
    [ $((N-AB)) -gt 500 ] && AB=$((N-499))
    say "Protokolldatei $f: Zeilen $AB bis $N stehen im Protokoll auf der Karte"
    maske "$f" | sed -e 's/[Nn]ame[ :=].*/name <ausgelassen>/' | sed -n "$AB,\$p" | while IFS= read -r z; do
        case "$z" in *"$GEHEIM1"*|*"$GEHEIM2"*) ;; *) echo "    $z" >> "$LOG" ;; esac
    done
done
if have sloginfo; then
    sloginfo 2>/dev/null > "$T/sl.txt"
    grep -i 'dio-\|dio_manager\|airplay\|carplay\|mdns\|cp-graft\|hook' "$T/sl.txt" > "$T/sl2.txt" 2>/dev/null
    N=$(zeilen "$T/sl2.txt"); AB=1; [ "$N" -gt 120 ] && AB=$((N-119))
    say "Systemprotokoll, Zeilen zu dio/airplay/carplay/mdns: $N (die letzten 120 im Protokoll auf der Karte)"
    maske "$T/sl2.txt" | sed -e 's/[Nn]ame[ :=].*/name <ausgelassen>/' | sed -n "$AB,\$p" | while IFS= read -r z; do
        case "$z" in *"$GEHEIM1"*|*"$GEHEIM2"*) ;; *) echo "    $z" >> "$LOG" ;; esac
    done
fi
# 7. Probe des im MMI vorhandenen AAC-Dekoders (eigenes Programm, liest nur)
if [ -f "$SRC_DIR/nvaac_probe" ]; then
    say ""
    say "--- 7. Probe des eingebauten AAC-Dekoders (eigenes Programm, aendert nichts) ---"
    LISTE=$SRC_DIR/stufe2.lst
    if cp "$SRC_DIR/nvaac_probe" "$T/nvaac_probe" 2>/dev/null && chmod 755 "$T/nvaac_probe" && pruefe "$T/nvaac_probe" nvaac_probe; then
        for f in /mnt/app/root/lib-target/libnvmedia_audio.so /lib/libnvos.so /usr/lib/libnvos.so /proc/boot/libnvos.so /mnt/app/armle/usr/lib/libnvos.so; do
            [ -f "$f" ] && say "    vorhanden: $f"
        done
        : > "$T/nv.txt"
        LD_LIBRARY_PATH="$LIBS" "$T/nvaac_probe" > "$T/nv.txt" 2>&1 &
        NVP=$!
        i=0
        while kill -0 "$NVP" 2>/dev/null && [ "$i" -lt 30 ]; do sleep 1; i=$((i+1)); done
        if kill -0 "$NVP" 2>/dev/null; then kill -9 "$NVP" 2>/dev/null; say "!! Probe nach 30 s abgebrochen"; fi
        wait "$NVP" 2>/dev/null
        NVR=$?
        while IFS= read -r z; do say "  N| $z"; done < "$T/nv.txt"
        say "  Rueckgabe des Pruefprogramms: $NVR"
    else
        say "!! Pruefprogramm fuer den Dekoder nicht nutzbar, Probe entfaellt"
    fi
fi
# Neue Speicherabbilder (Absturz von dio_manager oder mdnsd waehrend des Laufs)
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
        case "$n" in *dio_manager*|*mdnsd*) if cp "$KERN/$n" "$SRC_DIR/kern/$n" 2>/dev/null; then say "    auf die Karte kopiert: kern/$n"; else say "    Kopieren fehlgeschlagen: $n"; fi ;; esac
    done
    sync
else
    say "Keine neuen Speicherabbilder."
fi
ende "$ERG"
