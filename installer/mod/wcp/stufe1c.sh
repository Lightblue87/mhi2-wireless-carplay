#!/bin/sh
# stufe1c.sh - Dienststart per Skript. Wireless CarPlay MHI2 (K3346).
#
# AKTION=pruefung : nur lesen. Prueft, ob die Geraetedaten fuer den Dienst
#                   erzeugt werden koennen und ob der Dienst sie annimmt.
# AKTION=start    : dieselbe Pruefung, danach laeuft der Dienst DAUER Sekunden
#                   und wird wieder beendet.
#
# Es wird KEINE Datei auf dem Geraet dauerhaft geaendert. Alles liegt in /tmp/wcp
# und /ramdisk/wcp (beide fluechtig) und wird am Ende geloescht. Zugangsdaten und
# Adressen bleiben dort und kommen weder auf die Karte noch ins Protokoll.
#
# Was sich bei AKTION=start bis zum Ende des Laufs aendert:
#   - Der Zugangspunkt sendet ein zusaetzliches Kennzeichen (Apple-Element) in
#     einem freien Platz. Es wird am Ende entfernt und der Zustand verglichen.
#   - Der Dienst nimmt Bluetooth-Verbindungen des iPhones an (iAP2) und nutzt
#     den Authentifizierungschip.
# Sendeleistung, Funkabstimmung und Adressvergabe bleiben unberuehrt.
# Ein Neustart des MMI stellt in jedem Fall den Ausgangszustand her.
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
DAUER=${DAUER:-60}
VORLAUF=${VORLAUF:-20}
BT=${BT:-/mnt/app/eso/bin/apps/btstack}
U=${U:-/mnt/app/armle/sbin/uaputl}
BDADDR=${BDADDR:-/tmp/carplay_bdaddr}
UCFG=${UCFG:-/tmp/uaputl.cfg}
PROBE=${PROBE:-/tmp/carplay_bt_probe}
DHCP2=${DHCP2:-/tmp/dhcp2.opts}
PENDING=${PENDING:-/tmp/carplay_wifi_control.pending}
LISTE=$SRC_DIR/stufe1c.lst
LIBS=/mnt/app/root/lib-target:/eso/lib:/mnt/app/usr/lib:/mnt/app/armle/lib:/mnt/app/armle/lib/dll:/mnt/app/armle/usr/lib
GEHEIM1="@wcp-kein-wert-1@"
GEHEIM2="@wcp-kein-wert-2@"
GEAENDERT=0
DP=""
ERG=0
PROBE_NEU=0
TEL=""

say() { echo "$@"; echo "$@" >> "$LOG" 2>/dev/null; }
have() { command -v "$1" >/dev/null 2>&1; }
aufraeumen() { [ "$PROBE_NEU" = 1 ] && rm -f "$PROBE" 2>/dev/null; rm -f "$D"/* "$D"/.[!.]* 2>/dev/null; rmdir "$D" 2>/dev/null; rm -f "$T"/cfg/* 2>/dev/null; rmdir "$T/cfg" 2>/dev/null; rm -f "$T"/* 2>/dev/null; rmdir "$T" 2>/dev/null; }
ende() {
    aufraeumen
    say ""
    if [ "$GEAENDERT" = 0 ]; then say "=== Ende. Am Geraet wurde nichts geaendert. ==="
    else say "=== Ende. Der Dienst ist beendet; Ergebnis des Rueckbaus siehe oben. ==="; fi
    exit "$1"
}
# notaus: bei Abbruch des Skripts den Dienst beenden und /tmp/wcp leeren.
notaus() {
    if [ -n "$DP" ]; then kill "$DP" 2>/dev/null; sleep 1; kill -9 "$DP" 2>/dev/null; fi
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
say "=== Wireless CarPlay MHI2 - Stufe 1c: Dienststart ($AKTION) ==="
case "$AKTION" in pruefung|start) ;; *) say "!! unbekannte AKTION"; exit 1 ;; esac
for f in stufe1c.lst stufe1a.lst wcp_sum wireless-daemon wireless_autoconf; do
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

if [ "$AKTION" != start ]; then
    say ""
    say "Pruefung bestanden. Der Dienst wurde nicht gestartet."
    ende 0
fi

say ""
say "--- 4b. Beobachtung OHNE Dienst ($VORLAUF s): setzt das MMI WLAN/Bluetooth von selbst zurueck? ---"
graft_starts() { # zaehlt die Anmeldungen des Bluetooth-Eingriffs im Systemprotokoll
    _g=0
    if have sloginfo; then
        sloginfo 2>/dev/null > "$T/sg.txt"
        while IFS= read -r z; do case "$z" in *"cp-graft] init ok"*) _g=$((_g+1)) ;; esac; done < "$T/sg.txt"
    fi
    echo "$_g"
}
G0=$(graft_starts); C0=$(summe "$UCFG")
I=0
while [ "$I" -lt "$VORLAUF" ]; do sleep 5; I=$((I+5)); done
G1=$(graft_starts); C1=$(summe "$UCFG")
say "Anmeldungen des Bluetooth-Eingriffs seit dem Start des MMI: vorher $G0, nachher $G1"
if [ "$C0" = "$C1" ]; then say "Hotspot-Konfiguration: in dieser Zeit unveraendert"; else say "Hotspot-Konfiguration: vom MMI NEU GESCHRIEBEN (ohne Dienst)"; fi
if [ "$G0" = "$G1" ] && [ "$C0" = "$C1" ]; then say "ERGEBNIS Beobachtung: ruhig"; else say "ERGEBNIS Beobachtung: das MMI setzt WLAN/Bluetooth auch ohne den Dienst zurueck"; fi

# Anwahl des iPhones: Bei Luka stoesst der Bildschirmteil die erste Verbindung an,
# indem er die Bluetooth-Adresse des Telefons in eine Datei in /tmp schreibt. Den
# Bildschirmteil gibt es hier noch nicht. Liegt auf der Karte die Datei
# iphone_bt.txt (eine Zeile, Adresse in der Form AA:BB:CC:DD:EE:FF), uebernimmt
# das Skript diesen Anstoss. Die Adresse wird nie angezeigt oder protokolliert.
if [ -f "$SRC_DIR/iphone_bt.txt" ]; then
    IFS= read -r TEL < "$SRC_DIR/iphone_bt.txt"
    TEL=$(echo "$TEL" | sed 's/[^0-9A-Fa-f:]//g')
    case "$TEL" in
        $MACRE) say "Adresse des iPhones: gelesen (17 Zeichen, wird nicht angezeigt)" ;;
        *) say "!! iphone_bt.txt hat nicht die Form AA:BB:CC:DD:EE:FF - es wird nicht angewaehlt"; TEL="" ;;
    esac
    if [ -n "$TEL" ] && [ -e "$PROBE" ]; then say "!! $PROBE liegt schon da - es wird nicht angewaehlt"; TEL=""; fi
else
    say "Keine iphone_bt.txt auf der Karte: das Auto waehlt das iPhone nicht an."
fi

say ""
say "--- 5. Dienst laeuft jetzt $DAUER Sekunden ---"
if [ -n "$TEL" ]; then
    say "Bitte NICHTS umschalten. iPhone entsperrt lassen, Bluetooth an und mit dem"
    say "Auto verbunden. Das Auto waehlt das iPhone EINMAL nach 15 s an."
else
    say "JETZT am iPhone: Bluetooth aus- und wieder einschalten. Das Skript"
    say "beendet den Dienst selbst."
fi
GEAENDERT=1
( umgebung; exec "$T/wcp_daemon" ) > "$T/daemon.log" 2>&1 &
DP=$!
GEZEIGT=0
I=0
TOT=0
while [ "$I" -lt "$DAUER" ]; do
    sleep 5; I=$((I+5))
    N=$(zeilen "$T/daemon.log")
    if [ "$N" -gt "$GEZEIGT" ]; then zeige_ab "$T/daemon.log" $((GEZEIGT+1)); GEZEIGT=$N; fi
    if [ -n "$TEL" ]; then
        case "$I" in
            15)
                PROBE_NEU=1
                echo "$TEL $I $I" > "$PROBE"
                say "  >> Anstoss $I s: das Auto soll das iPhone jetzt anwaehlen (iPhone entsperrt lassen)"
                # Zustand der Threads von btstack im Sekundentakt (nur lesen, nur ins
                # Protokoll): zeigt, ob das Programm haengt oder sofort endet.
                if have pidin; then
                    K=0
                    while [ "$K" -lt 12 ]; do
                        K=$((K+1))
                        echo "    --- btstack-Threads, $K s nach dem Anstoss ---" >> "$LOG"
                        pidin -p btstack > "$T/th.txt" 2>&1
                        while IFS= read -r z; do echo "    $z" >> "$LOG"; done < "$T/th.txt"
                        sleep 1
                    done
                    I=$((I+10))
                    say "  (Threadzustaende von btstack 12 s lang aufgezeichnet)"
                fi ;;
        esac
    fi
    if ! kill -0 "$DP" 2>/dev/null; then wait "$DP" 2>/dev/null; say "Der Dienst hat sich nach $I s selbst beendet (Rueckgabe $?)."; TOT=1; break; fi
    [ $((I % 30)) = 0 ] && say "  ... $I von $DAUER s"
done

say ""
say "--- 6. Dienst beenden und Rueckbau ---"
if [ "$TOT" = 0 ]; then
    kill "$DP" 2>/dev/null; sleep 2
    kill -0 "$DP" 2>/dev/null && { kill -9 "$DP" 2>/dev/null; sleep 1; }
    have slay && slay -f wcp_daemon >/dev/null 2>&1
fi
if laeuft wcp_daemon; then say "!! Der Dienst laeuft noch - bitte MMI neu starten"; ERG=2; else say "Dienst: beendet"; fi
N=$(zeilen "$T/daemon.log")
if [ "$N" -gt "$GEZEIGT" ]; then zeige_ab "$T/daemon.log" $((GEZEIGT+1)); fi
if ( umgebung; NAME=wcp_daemon mit_grenze 30 "$T/cl.txt" "$T/wcp_daemon" --clear-ie; echo "$RC" > "$T/cl.rc" ); then :; fi
RC=$(cat "$T/cl.rc" 2>/dev/null); RC=${RC:-1}
say "Kennzeichen entfernen: Rueckgabe $RC"; zeige_ab "$T/cl.txt" 1
mit_grenze 10 "$T/ie_nach.txt" "$U" -i uap0 sys_cfg_custom_ie
IE_NACH=$(summe "$T/ie_nach.txt")
if [ "$IE_VOR" = "$IE_NACH" ] && [ "$IE_VOR" != keine ]; then
    say "ERGEBNIS Rueckbau Zugangspunkt: Zusatzplaetze wie vorher"
else
    say "!! ERGEBNIS Rueckbau Zugangspunkt: Zusatzplaetze weichen ab - ein Neustart des MMI stellt sie zurueck"
    ERG=2
    zeige_ie "$T/ie_nach.txt"
fi
G2=$(graft_starts); C2=$(summe "$UCFG")
say "Anmeldungen des Bluetooth-Eingriffs: vor dem Dienst $G1, danach $G2"
if [ "$C1" = "$C2" ]; then say "Hotspot-Konfiguration: waehrend des Dienstes unveraendert"; else say "Hotspot-Konfiguration: waehrend des Dienstes vom MMI neu geschrieben"; fi
DHCP2_NACH=0; [ -e "$DHCP2" ] && DHCP2_NACH=1
if [ "$DHCP2_NACH" = 1 ]; then
    IFS= read -r z < "$DHCP2"
    case "$z" in
        3) say "Inhalt von $DHCP2: Sperrzeile des Dienstes" ;;
        6,*) say "Inhalt von $DHCP2: Namensserver-Zeile des MMI (Werkszustand bei Mobilfunkverbindung)" ;;
        *) say "Inhalt von $DHCP2: andere Zeile" ;;
    esac
fi
if [ "$DHCP2_VOR" = "$DHCP2_NACH" ]; then say "Adressvergabe: unveraendert"; else say "!! Adressvergabe: $DHCP2 hat sich geaendert (vorher $DHCP2_VOR, nachher $DHCP2_NACH) - Neustart stellt zurueck"; ERG=2; fi
[ -e "$PENDING" ] && say "!! Steuermarke $PENDING ist liegen geblieben (verschwindet beim Neustart)"
if have sloginfo; then
    sloginfo 2>/dev/null > "$T/sl.txt"
    grep 'cp-graft' "$T/sl.txt" > "$T/sl2.txt" 2>/dev/null
    say "Systemprotokoll, Zeilen des Bluetooth-Eingriffs ($(zeilen "$T/sl2.txt")):"
    zeige_ab "$T/sl2.txt" 1
    # Absturzhinweise: nur ins Protokoll auf der Karte, nicht auf den Bildschirm.
    grep -i 'btstack\|dumper\|sigsegv\|sigbus\|sigabrt\|sigill\|signal\|terminat\|crash\|core\|fault\|died\|respawn' "$T/sl.txt" | grep -v 'cp-graft' > "$T/sl3.txt" 2>/dev/null
    N=$(zeilen "$T/sl3.txt"); AB=1; [ "$N" -gt 150 ] && AB=$((N-149))
    say "Systemprotokoll, Zeilen zu btstack/Abstuerzen: $N (die letzten 150 stehen im Protokoll auf der Karte)"
    maske "$T/sl3.txt" | sed -e 's/[Nn]ame[ :=].*/name <ausgelassen>/' -e 's/+[0-9][0-9 ]*[0-9]/<nummer>/g' | sed -n "$AB,\$p" | while IFS= read -r z; do
        case "$z" in *"$GEHEIM1"*|*"$GEHEIM2"*) ;; *) echo "    $z" >> "$LOG" ;; esac
    done
fi
say "Speicherabbilder (nur Namen und Groessen):"
for d in /var/dumps /var/log /tmp /dev/shmem /mnt/persist /mnt/persist/dumps /mnt/persist/var /mnt/app/var /ramdisk /ramdisk/var /mnt/system/var; do
    [ -d "$d" ] || continue
    ls -l "$d" 2>/dev/null > "$T/l.txt"
    while IFS= read -r z; do
        case "$z" in *core*|*dump*|*btstack*|*.kev*|*crash*) say "    $d: $z" ;; esac
    done < "$T/l.txt"
done
if have pidin; then pidin arg > "$T/p.txt" 2>&1; while IFS= read -r z; do case "$z" in *btstack*) say "    Prozess: $z" ;; esac; done < "$T/p.txt"; fi
DP=""
ende "$ERG"
