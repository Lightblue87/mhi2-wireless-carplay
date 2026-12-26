#!/bin/sh
# wireless_boot.sh - Begleitskript fuer den Dauerbetrieb (MHI2 K3346), Stufe 4.
#
# Wird bei jedem Hochfahren vom Starter des Smartphone-Dienstes abgekoppelt gestartet, aber nur
# mit Dauer-Freigabe (/mnt/persist/carplay/si_dauer). Aufgaben:
#   1. Startzaehler nach stabilem Lauf auf 0 setzen (sonst startet nach 4 Versuchen das Original)
#   2. AirPlay-Netzregeln fuer den Zugangspunkt laden und bei Bedarf erneuern (nur Arbeitsspeicher)
#   3. den Dienst (wireless_si_runtime.sh) am Laufen halten
#   4. bekannte iPhones regelmaessig suchen lassen, solange keine Sitzung laeuft
# Entfernt man die Dauer-Freigabe, beendet es den Dienst und sich selbst.
set -u
PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/sbin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin:${PATH:-}
export PATH
unset LD_PRELOAD
H=${H:-/mnt/app/root/hooks}
PERS=${PERS:-/mnt/persist/carplay}
TMPD=${TMPD:-/tmp}
ETC=${ETC:-/etc}
SILOG=$TMPD/carplay_si_startup.log
SIPID=$TMPD/carplay_si.pid
BLOG=$TMPD/wcp_boot.log
BPID=$TMPD/wcp_boot.pid
WECK=$TMPD/carplay_bt_wake
ZAEHLER=$PERS/si_versuche
FREI=$PERS/si_dauer
STABIL=${STABIL:-30}
WARTE_MAX=${WARTE_MAX:-150}
SCHNELL_BIS=${SCHNELL_BIS:-60}
T=$TMPD/wcpb_arbeit
DD=""
ZSOLL=0

melde() { echo "[wcp-boot] +${SECONDS:-?}s $*" >> "$BLOG"; }   # Sekunden seit Start dieses Skripts
MS=${MS:-$H/wcp_merken.sh}
if [ -f "$MS" ]; then . "$MS"; else merk() { :; }; fi
lebt() { case "${1:-}" in ''|*[!0-9]*) return 1 ;; esac; kill -0 "$1" 2>/dev/null; }
lies1() { _z=""; [ -f "$1" ] && IFS= read -r _z < "$1"; echo "$_z"; }
mit_grenze() {   # mit_grenze <sekunden> <ausgabe> <befehl...>
    _s=$1; _o=$2; shift 2
    "$@" > "$_o" 2>&1 &
    _p=$!; _i=0
    # Die Befehle sind meist nach Millisekunden fertig: erst kurz ohne Schlafen nachsehen
    while [ "$_i" -lt 1500 ]; do
        kill -0 "$_p" 2>/dev/null || { wait "$_p" 2>/dev/null; RC=$?; return 0; }
        _i=$((_i+1))
    done
    _i=0
    while [ "$_i" -lt "$_s" ]; do
        kill -0 "$_p" 2>/dev/null || { wait "$_p" 2>/dev/null; RC=$?; return 0; }
        sleep 1; _i=$((_i+1))
    done
    kill -9 "$_p" 2>/dev/null; wait "$_p" 2>/dev/null; RC=124; return 1
}
sitzung() {   # laeuft ein dio_manager?
    mit_grenze 5 "$T.pid" pidin arg || return 1
    while IFS= read -r z; do case "$z" in *dio_manager*) return 0 ;; esac; done < "$T.pid"
    return 1
}
adapter() {   # Zustand des Adapters seit dem letzten Start des Smartphone-Dienstes
    AD=warte
    [ -f "$SILOG" ] || return 0
    while IFS= read -r z; do
        case "$z" in
            "si-startup: pid="*) AD=warte ;;
            "si-startup: stock SI"*) AD=original ;;
            *"slot table published"*) AD=bereit ;;
            *"[si-adapter] disabled at"*) AD=aus ;;
        esac
    done < "$SILOG"
}
kuerze() {   # Protokolle liegen im Arbeitsspeicher: Groesse begrenzen
    for f in "$TMPD/carplay_hook.log" "$TMPD/carplay_wireless.log" "$TMPD/carplay_si_startup.log" "$TMPD/carplay_wrapper.log" "$BLOG"; do
        [ -f "$f" ] || continue
        _g=0
        set -- $(ls -l "$f" 2>/dev/null)
        [ $# -ge 5 ] && _g=$5
        case "$_g" in ''|*[!0-9]*) continue ;; esac
        if [ "$_g" -gt 524288 ]; then : > "$f"; echo "[wcp-boot] Protokoll geleert ($_g Byte)" >> "$f"; fi
    done
}
netzregeln() {   # laedt die Zusatzregeln, wenn sie fehlen. 0 = vorhanden
    mit_grenze 10 "$T.sr" pfctl -sr || return 1
    E1=0; M0=0; P0=0; E0=0; DA=0; ZEILEN=0
    while IFS= read -r z; do
        ZEILEN=$((ZEILEN+1))
        case "$z" in *"on uap0"*"5000:5001"*|*"on uap0"*"= 6200"*|*"on uap0"*"= 6032"*|*"on uap0"*"= 5020"*) DA=1 ;; esac
        case "$z" in *" ecm1 "*) E1=1 ;; esac
        case "$z" in *"(mlan0)"*) M0=1 ;; esac
        case "$z" in *" ppp0 "*) P0=1 ;; esac
        case "$z" in *" ecm0 "*) E0=1 ;; esac
    done < "$T.sr"
    [ "$DA" = 1 ] && return 0
    # Falls pfctl Ports anders ausgibt: an der Zeilenzahl nach dem letzten Laden erkennen
    [ "$ZSOLL" -gt 0 ] && [ "$ZEILEN" = "$ZSOLL" ] && return 0
    [ "$ZEILEN" -ge 20 ] || return 1      # Werksregeln noch nicht geladen
    Q=""
    if [ "$E1" = 1 ]; then Q=$ETC/pf.ecm0.conf
    elif [ "$M0" = 1 ]; then Q=$ETC/pf.mlan0.conf
    elif [ "$P0" = 1 ] && [ "$E0" = 1 ]; then Q=$ETC/pf.conf
    elif [ "$P0" = 1 ]; then Q=$ETC/pf.ppp0.conf
    fi
    { [ -n "$Q" ] && [ -f "$Q" ] && [ -f "$H/pf_airplay.conf" ]; } || { melde "Netzregeln: geltende Regeldatei unklar"; merk Netzregeln "geltende Regeldatei unklar"; return 1; }
    NA=0; : > "$T.neu"
    while IFS= read -r z; do
        case "$z" in
            "load anchor"*) continue ;;
            "# WLAN to WLAN traffic"*) NA=$((NA+1)); cat "$H/pf_airplay.conf" >> "$T.neu" ;;
        esac
        echo "$z" >> "$T.neu"
    done < "$Q"
    [ "$NA" = 1 ] || { melde "Netzregeln: Einfuegestelle in $Q nicht eindeutig ($NA)"; merk Netzregeln "Einfuegestelle nicht eindeutig"; return 1; }
    mit_grenze 15 "$T.pr" pfctl -nf "$T.neu"
    [ "$RC" = 0 ] || { melde "Netzregeln: Pruefung fehlgeschlagen ($RC), nichts geladen"; merk Netzregeln "Pruefung fehlgeschlagen"; return 1; }
    mit_grenze 15 "$T.pr" pfctl -f "$T.neu"
    if [ "$RC" != 0 ]; then
        # halb geladene Regeln nie stehen lassen
        _r=$RC; grep -v '^load anchor' "$Q" > "$T.alt"; mit_grenze 15 "$T.pr" pfctl -f "$T.alt"
        melde "Netzregeln: Laden fehlgeschlagen, Werksregeln wieder geladen (Rueckgabe $_r)"; merk Netzregeln "Laden fehlgeschlagen"; return 1
    fi
    mit_grenze 10 "$T.sr" pfctl -sr; ZSOLL=0
    while IFS= read -r z; do ZSOLL=$((ZSOLL+1)); done < "$T.sr"
    melde "Netzregeln mit AirPlay-Zusatz geladen (Grundlage ${Q##*/}, vorher $ZEILEN, jetzt $ZSOLL Zeilen)"
    return 0
}
modulfehler() {   # neue Fehlermeldungen des CarPlay-Moduls: nur Anzahl und Bereich merken, keinen Inhalt
    [ -f "$TMPD/carplay_hook.log" ] || return 0
    grep '\[ERR\]' "$TMPD/carplay_hook.log" > "$T.er" 2>/dev/null
    ME=0; MB=""
    while IFS= read -r z; do ME=$((ME+1)); MB=${z#*"[ERR] ["}; MB=${MB%%"]"*}; done < "$T.er"
    [ "$ME" -lt "$MODF" ] && MODF=0
    if [ "$ME" -gt "$MODF" ]; then
        case "$MB" in *[!A-Za-z0-9_-]*|"") MB=unbekannt ;; esac
        merk CarPlay-Modul "$((ME-MODF)) Fehlermeldung(en), zuletzt im Bereich $MB"; MODF=$ME
    fi
}
regeln() { if netzregeln; then REGELN=1; else REGELN=0; fi; }
dienst_an() { ( cd "$H" && exec sh "$H/wireless_si_runtime.sh" ) > /dev/null 2>&1 & DD=$!; }
dienst_aus() {
    if [ -n "$DD" ]; then kill "$DD" 2>/dev/null; sleep 2; kill -9 "$DD" 2>/dev/null; DD=""; fi
    command -v slay >/dev/null 2>&1 && { slay -f wireless_runtime; slay -f wireless-daemon; } >/dev/null 2>&1
}
schluss() { trap - 1 2 15; dienst_aus; [ "$(lies1 "$BPID")" = "$$" ] && rm -f "$BPID"; rm -f "$T".*; exit "$1"; }

[ -f "$FREI" ] || exit 0
kuerze
# --- 1. Startzaehler ---
melde "Start Nr. $$, Versuch $(lies1 "$ZAEHLER")"
ALT=$(lies1 "$BPID")
I=0; AD=warte
while [ "$I" -lt "$WARTE_MAX" ]; do
    adapter
    [ "$AD" = warte ] || break
    sleep 5; I=$((I+5))
done
if [ "$AD" != bereit ]; then melde "Adapter nicht bereit ($AD) - es wird nichts gestartet"; merk CarPlay-Dienst "Adapter nicht bereit ($AD), Startversuch $(lies1 "$ZAEHLER")"; exit 1; fi
P=$(lies1 "$SIPID")
sleep "$STABIL"
adapter
if [ "$AD" = bereit ] && lebt "$P" && [ "$(lies1 "$SIPID")" = "$P" ]; then
    echo 0 > "$ZAEHLER" && sync && melde "Smartphone-Dienst stabil, Startzaehler auf 0"
else
    melde "Smartphone-Dienst nicht stabil - Startzaehler bleibt"; merk CarPlay-Dienst "Smartphone-Dienst nach dem Start nicht stabil"; exit 1
fi
# Nach einem Neustart nur des Smartphone-Dienstes laeuft das erste Begleitskript noch.
if [ "$ALT" != "$$" ] && lebt "$ALT"; then melde "Begleitskript $ALT laeuft schon"; exit 0; fi
echo "$$" > "$BPID"
trap 'schluss 0' 1 2 15

# --- 2. bis 4. Dauerbetrieb ---
MODF=0; N=0; REGELN=0; FEHLER=0; PAUSE=0; WECKEN=6; WECKNR=0; LAUTLOS=0
while [ -f "$FREI" ]; do
    regeln
    if [ -n "$DD" ] && ! kill -0 "$DD" 2>/dev/null; then
        wait "$DD" 2>/dev/null; R=$?; DD=""
        case "$R" in
            75|76) ;;                       # Zugangspunkt noch nicht bereit oder ausgeschaltet
            *) FEHLER=$((FEHLER+1)); melde "Dienst beendet (Rueckgabe $R), Fehler $FEHLER"; merk CarPlay-Dienst "Funkdienst unerwartet beendet (Rueckgabe $R)"
               [ "$FEHLER" -ge 5 ] && { PAUSE=30; FEHLER=0; melde "Pause nach 5 Fehlern"; } ;;
        esac
    fi
    if [ "$PAUSE" -gt 0 ]; then PAUSE=$((PAUSE-1))
    elif [ -z "$DD" ] && [ "$REGELN" = 1 ]; then dienst_an; LAUTLOS=0; fi
    # Bekanntes iPhone suchen lassen: anfangs jede Minute, nach 10 Minuten alle zwei Minuten
    if [ -n "$DD" ]; then
        LAUTLOS=$((LAUTLOS+1))
        if [ "$LAUTLOS" -ge "$WECKEN" ]; then
            LAUTLOS=0
            if sitzung; then WECKEN=6
            else WECKNR=$((WECKNR+1)); echo "wake $WECKNR" > "$WECK"; [ "$WECKNR" -ge 10 ] && WECKEN=12; fi
        fi
    fi
    [ $((N%12)) = 11 ] && modulfehler
    [ $((N%30)) = 29 ] && kuerze
    N=$((N+1))
    # Beim Hochfahren laedt das MMI seine Regeln mehrfach neu und loescht dabei den Zusatz. Nach dem
    # Antippen wartet die Oberflaeche nur 14 s: deshalb zuerst alle 2 s nachsehen, spaeter alle 5 s.
    if [ "$N" -lt "$SCHNELL_BIS" ]; then _k=5; _w=2; else _k=2; _w=5; fi
    while [ "$_k" -gt 0 ] && [ -f "$FREI" ]; do sleep "$_w"; _k=$((_k-1)); [ "$_k" -gt 0 ] && regeln; done
done
melde "Dauer-Freigabe entfernt - Dienst wird beendet"
schluss 0
