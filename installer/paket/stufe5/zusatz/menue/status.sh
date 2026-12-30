#!/bin/sh
# status.sh - verstaendlicher Zustand von Wireless CarPlay und den Zusaetzen. Liest nur.
#   OK = in Ordnung    -- = Hinweis    !! = Auffaelligkeit
trap '' 1
PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/sbin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin:${PATH:-}
export PATH
R=${R:-}
Z=${Z:-$R/mnt/app/root/hmi-zusatz}
HK=${HK:-$R/mnt/app/root/hooks}
SIW=${SIW:-$R/mnt/app/root/si-wireless}
PERS=${PERS:-$R/mnt/persist/carplay}
TMPD=${TMPD:-/tmp}
T=$TMPD/wcp_status.$$
U=0
ok() { echo "  OK  $1"; }
hin() { echo "  --  $1"; }
auf() { echo "  !!  $1"; U=$((U+1)); }
lies() { V=""; [ -f "$1" ] && IFS= read -r V < "$1"; }
laeuft() { J=nein; while IFS= read -r z; do case "$z" in *"$1"*) J=ja ;; esac; done < "$T.p"; [ "$J" = ja ]; }
teil() { [ ! -f "$PERS/$1" ]; }
echo "Wireless CarPlay - Status (nur lesen)"
F=""
for f in "$R/net/rcc/mnt/efs-persist/SWDL/CachedTrain.txt" "$R/mnt/efs-persist/SWDL/CachedTrain.txt"; do if [ -f "$f" ]; then IFS= read -r F < "$f"; break; fi; done
case "$F" in *[!A-Za-z0-9_.-]*) F="" ;; esac
case "$F" in MHI2_*_AUG22_K3346*) ok "Firmware $F passt" ;; "") hin "Firmware nicht lesbar" ;; *) auf "Firmware $F: dafuer ist dieses Paket nicht gebaut" ;; esac
pidin arg > "$T.p" 2>/dev/null || : 2>/dev/null
[ -f "$T.p" ] || echo > "$T.p"
echo ""; echo "Wireless CarPlay:"
if [ ! -f "$HK/libcarplay_hook.so" ] || [ ! -f "$SIW/smartphone_integrator" ]; then auf "nicht oder nicht vollstaendig eingebaut"
elif [ ! -f "$PERS/si_dauer" ]; then hin "ausgeschaltet (Hauptschalter)"
else
    ok "eingebaut und eingeschaltet"
    lies "$PERS/si_versuche"
    case "$V" in
        0) ok "letzter Start des Dienstes war stabil" ;;
        1|2|3) hin "Start noch nicht als stabil bestaetigt ($V) - nach dem Hochfahren 2 Minuten warten" ;;
        [4-9]) auf "$V misslungene Starts: zur Sicherheit laeuft der Original-Dienst (Hauptschalter aus und an setzt zurueck)" ;;
        *) auf "Startzaehler nicht lesbar" ;;
    esac
    if laeuft si-wireless/smartphone_integrator && ! laeuft si-wireless/stock/smartphone_integrator; then ok "Smartphone-Dienst laeuft"; else auf "der angepasste Smartphone-Dienst laeuft nicht"; fi
    if laeuft wireless_boot.sh; then ok "Begleitskript laeuft"; else auf "Begleitskript laeuft nicht"; fi
    ifconfig uap0 > "$T.i" 2>/dev/null; I=nein
    while IFS= read -r z; do case "$z" in *"<UP,"*|*",UP,"*|*"UP>"*) I=ja ;; esac; done < "$T.i"
    if [ "$I" = ja ]; then ok "WLAN-Hotspot ist an"; else auf "WLAN-Hotspot ist aus - im MMI einschalten"; fi
    if laeuft wireless-daemon; then ok "Funkdienst laeuft"; else auf "Funkdienst laeuft nicht"; fi
    pfctl -sr > "$T.r" 2>/dev/null; N=0
    while IFS= read -r z; do case "$z" in *"on uap0"*"= 6200"*|*"on uap0"*"= 6032"*|*"on uap0"*"5000:5001"*) N=$((N+1)) ;; esac; done < "$T.r"
    if [ "$N" -gt 0 ]; then ok "Netzregeln fuer CarPlay geladen"; else auf "Netzregeln fuer CarPlay fehlen"; fi
    if laeuft dio_manager; then ok "CarPlay-Sitzung laeuft"; else hin "gerade kein iPhone mit CarPlay verbunden"; fi
fi
echo ""; echo "Zusaetze:"
if [ ! -d "$Z" ]; then hin "nicht eingebaut"
elif [ ! -f "$PERS/hmi_dauer" ]; then auf "eingebaut, aber nicht freigegeben - Zusaetze neu einbauen"
else
    lies "$PERS/hmi_versuche"
    if [ -f "$TMPD/wcp_neustart" ]; then hin "gerade eingebaut oder aktualisiert - wirksam nach einem Neustart des MMI"
    elif [ -f "$TMPD/wcp_hmi_gesperrt" ]; then auf "nach $V Fehlstart(s) abgeschaltet: es laeuft die normale Audi-Oberflaeche"
    elif [ "$V" = 0 ] && [ -f "$TMPD/wcp_hmi_bereit" ]; then ok "Oberflaeche laeuft mit den Zusaetzen"
    elif [ -f "$TMPD/wcp_hmi.log" ]; then hin "Start der Oberflaeche noch nicht bestaetigt - 2 Minuten warten"
    else hin "werden erst mit dem naechsten Neustart geladen"; fi
    if [ -f "$TMPD/wcp_hmi_bereit" ] && [ ! -f "$TMPD/wcp_hmi_gesperrt" ] && [ ! -f "$TMPD/wcp_neustart" ]; then
        if teil aus_pfeile; then if laeuft maneuver_render; then ok "Abbiegehinweise bereit"; else auf "Abbiegehinweise: Zeichenprogramm laeuft nicht"; fi; else hin "Abbiegehinweise abgewaehlt"; fi
        if teil karte_aus && teil aus_pfeile; then if laeuft altscreen_render; then if teil karte_gleich; then ok "Karte im VC bereit (ergaenzende Ansicht)"; else ok "Karte im VC bereit (gleiche Ansicht wie im MMI)"; fi; else auf "Karte im VC: Zeichenprogramm laeuft nicht"; fi; else hin "Karte im VC abgewaehlt"; fi
        if teil aus_zeiger; then if laeuft cursor_render; then ok "Zeiger bereit"; else auf "Zeiger: Zeichenprogramm laeuft nicht"; fi; else hin "Zeiger abgewaehlt"; fi
    fi
    if teil aus_tasten; then ok "Tasten 1-8 angewaehlt"; else hin "Tasten 1-8 abgewaehlt"; fi
    if teil aus_cover; then ok "Album-Cover angewaehlt"; else hin "Album-Cover abgewaehlt"; fi
    if teil aus_pdc; then ok "Einparkanzeige neben CarPlay angewaehlt"; else hin "Einparkanzeige neben CarPlay abgewaehlt"; fi
    if teil aus_klima; then if [ -f "$TMPD/wcp_klima.log" ]; then ok "Klimadaten werden mitgelesen"; else hin "Klimadaten: noch nichts gelesen"; fi; else hin "Klimadaten mitlesen abgewaehlt"; fi
    lies "$PERS/breitbild"; if [ -n "$V" ]; then hin "Breitbild ist an: ${V%% *}"; fi
fi
echo ""
E=0; if [ -f "$PERS/fehler.log" ]; then while IFS= read -r z; do E=$((E+1)); done < "$PERS/fehler.log"; fi
if [ "$E" = 0 ]; then echo "Fehlerspeicher: leer"
else
    echo "Fehlerspeicher: $E Eintraege, die letzten:"
    I=0; while IFS= read -r z; do I=$((I+1)); [ "$I" -gt $((E-6)) ] && echo "  $z"; done < "$PERS/fehler.log"
fi
rm -f "$T".* 2>/dev/null
echo ""
if [ "$U" = 0 ]; then echo "ERGEBNIS: keine Auffaelligkeiten."; else echo "ERGEBNIS: $U Auffaelligkeit(en). Bitte ein Protokoll erstellen."; fi
exit 0
