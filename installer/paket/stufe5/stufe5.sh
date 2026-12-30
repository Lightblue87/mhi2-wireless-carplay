#!/bin/sh
# stufe5.sh - Zusaetze fuer die Audi-Oberflaeche (Wireless CarPlay MHI2, K3346):
#   Navi-Hinweise und Pfeil im Virtual Cockpit und HUD, Zeiger ueber die Touch-Flaeche,
#   CarPlay-Apps auf den Stationstasten 1-8, Album-Cover im Kombi, CarPlay-Karte im Kombi.
# AKTION=einbau    legt die Dateien nach /mnt/app/root/hmi-zusatz, ersetzt lsd.sh (Startskript der
#                  Oberflaeche) durch eine Fassung mit Startzaehler und setzt die Freigabe hmi_dauer.
# AKTION=rueckweg  stellt zuerst lsd.sh wieder her und entfernt danach alle Zusaetze.
# AKTION=tasten    uebernimmt nur die Tastenbelegung tasten.conf von der Karte.
# AKTION=karte_aus / karte_an   schaltet nur die CarPlay-Karte im Kombi ab oder wieder ein.
# AKTION=breitbild_an / breitbild_aus   CarPlay-Hauptbild breiter anfordern (breitbild.conf) oder wie ab Werk.
# AKTION=status    liest nur.
# Notausstieg ohne Bedienung: siehe zusatz/hmi_jars.sh.
set -u
PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/sbin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin:${PATH:-}
export PATH
SRC_DIR=${SRC_DIR:-.}
LOG=${LOG:-/tmp/wcp_stufe5.log}
AKTION=${AKTION:-status}
R=${R:-}                                  # nur Pruefstand: anderer Wurzelordner
KARTE=${KARTE:-}
APP=$R/mnt/app
PERS=$R/mnt/persist/carplay
Z=$APP/root/hmi-zusatz
LSD=$APP/eso/hmi/lsd/lsd.sh
JARS=$APP/eso/hmi/lsd/jars
LIB=$APP/eso/hmi/lib
MODUL=$APP/root/hooks/libcarplay_hook.so
LISTE=$SRC_DIR/stufe5.lst
KS=$SRC_DIR/sicherung_geraet_stufe5
SUM=${SUM:-}
SCHALTER="altscreen_toggle_key rgd_phone_off altscreen_inject rgd_cancel_native rgd_keep_bap_symbol .mhi2_trace"
say() { echo "$@"; echo "$@" >> "$LOG" 2>/dev/null; }
soll() { SOLL_G=""; SOLL_H=""; while read -r n g h; do if [ "$n" = "$1" ]; then SOLL_G=$g; SOLL_H=$h; fi; done < "$LISTE"; [ -n "$SOLL_H" ]; }
sha() { [ -f "$1" ] || { echo ""; return; }; set -- $("$SUM" "$1" 2>/dev/null); echo "${1:-}"; }
ist() { soll "$2" && [ "$(sha "$1")" = "$SOLL_H" ]; }
lsdstand() {
    if ist "$LSD" lsd.sh.stock; then echo ORIGINAL
    elif ist "$LSD" lsd.sh.wcp; then echo ZUSATZ
    else echo UNBEKANNT; fi
}
abbruch() { say "!! $*"; say "!! ABBRUCH. Startskript der Oberflaeche: $(lsdstand)"; exit 1; }
schreibbar() { [ -n "$R" ] || mount -uw /mnt/app 2>/dev/null; : > "$APP/.wcp_probe" 2>/dev/null; [ -f "$APP/.wcp_probe" ] || return 1; rm -f "$APP/.wcp_probe"; [ ! -f "$APP/.wcp_probe" ]; }
legen() {   # legen <quelle> <ziel> <name> <rechte>: ueber eine Zwischendatei, geprueft
    ist "$2" "$3" && return 0
    rm -f "$2.wcp5-neu" 2>/dev/null
    cp "$1" "$2.wcp5-neu" && chmod "$4" "$2.wcp5-neu" && ist "$2.wcp5-neu" "$3" && mv "$2.wcp5-neu" "$2" && ist "$2" "$3" && return 0
    rm -f "$2.wcp5-neu" 2>/dev/null
    return 1
}
lsd_original() {   # stellt das Startskript aus einer geprueften Quelle wieder her
    ist "$LSD" lsd.sh.stock && return 0
    for q in "$Z/lsd.sh.stock" "$KS/lsd.sh.stock" "$SRC_DIR/lsd.sh.stock"; do
        ist "$q" lsd.sh.stock || continue
        legen "$q" "$LSD" lsd.sh.stock 777 && sync && return 0
    done
    return 1
}
ENG=$APP/eso/hmi/engdefs
menue() {   # Seite im gruenen Menue erneuern (Fehler sind nicht schlimm)
    [ -f "$Z/menue/auswahl.sh" ] || return 0
    Z=$ZMENUE PERS=$PERS sh "$Z/menue/auswahl.sh" schreiben >/dev/null 2>&1 || say "Hinweis: Menueseite liess sich nicht schreiben"
}
ZMENUE=/mnt/app/root/hmi-zusatz
lage() {
    say "Startskript der Oberflaeche: $(lsdstand)"
    if [ -f "$PERS/hmi_dauer" ]; then say "Freigabe der Zusaetze: gesetzt"; else say "Freigabe der Zusaetze: nicht gesetzt"; fi
    V=""; [ -f "$PERS/hmi_versuche" ] && IFS= read -r V < "$PERS/hmi_versuche"
    if [ -f "$PERS/karte_aus" ] || [ ! -f "$APP/altscreen_inject" ]; then say "CarPlay-Karte im Kombi: aus"; else say "CarPlay-Karte im Kombi: ein"; fi
    if [ -f "$PERS/karte_gleich" ]; then say "Ansicht im Kombi: gleich wie im MMI"; else say "Ansicht im Kombi: ergaenzend"; fi
    say "Zaehler misslungener Starts: ${V:-keiner}"
    B=""; [ -f "$PERS/breitbild" ] && IFS= read -r B < "$PERS/breitbild"; say "Breitbild: ${B:-aus}"
    for t in pfeile zeiger tasten cover pdc klima; do [ -f "$PERS/aus_$t" ] && say "Abgewaehlt im Menue: $t"; done
    if [ -f "$PERS/hmi_bewaehrt" ]; then say "Zusaetze schon erfolgreich gelaufen: ja"; else say "Zusaetze schon erfolgreich gelaufen: nein"; fi
    while read -r n g h; do
        case "$n" in zusatz/*) f=$Z/${n#zusatz/}
            if [ ! -f "$f" ]; then say "    fehlt:  ${n#zusatz/}"; elif [ "$(sha "$f")" = "$h" ]; then say "    gleich: ${n#zusatz/}"; else say "    ANDERS: ${n#zusatz/}"; fi ;; esac
    done < "$LISTE"
}
tasten() {
    [ -f "$SRC_DIR/tasten.conf" ] || { say "keine tasten.conf auf der Karte - Belegung unveraendert"; return 0; }
    cp "$SRC_DIR/tasten.conf" "$PERS/tasten.conf.neu" && mv "$PERS/tasten.conf.neu" "$PERS/tasten.conf" || return 1
    n=0; while IFS= read -r z; do case "$z" in [1-8]=*) n=$((n+1)) ;; esac; done < "$PERS/tasten.conf"
    say "Tastenbelegung uebernommen: $n Tasten"; sync
}
: > "$LOG" 2>/dev/null
say "=== Wireless CarPlay MHI2 - Stufe 5: Zusaetze der Oberflaeche, Aktion: $AKTION ==="
case "$AKTION" in einbau|rueckweg|tasten|karte_aus|karte_an|breitbild_an|breitbild_aus|status) ;; *) say "!! unbekannte Aktion"; exit 1 ;; esac
[ -f "$LISTE" ] || { say "!! stufe5.lst fehlt"; exit 1; }
if [ -z "$SUM" ]; then
    SUM=/tmp/wcp_sum5
    cp "$SRC_DIR/wcp_sum" "$SUM" && chmod 755 "$SUM" || { say "!! Pruefprogramm nicht kopierbar"; exit 1; }
fi
_x=$(sha "$LISTE"); [ "${#_x}" = 64 ] || { say "!! Pruefprogramm laeuft nicht"; exit 1; }

if [ "$AKTION" = status ]; then lage; say ""; say "Nur gelesen, nichts geaendert."; exit 0; fi
if [ "$AKTION" = tasten ]; then
    [ -d "$PERS" ] || abbruch "$PERS fehlt"
    tasten || abbruch "Belegung liess sich nicht schreiben"
    say "Wirksam beim naechsten Tastendruck."; exit 0
fi

if [ "$AKTION" = karte_aus ]; then
    [ -d "$PERS" ] || abbruch "$PERS fehlt"
    : > "$PERS/karte_aus" 2>/dev/null; sync; [ -f "$PERS/karte_aus" ] || abbruch "Schalter laesst sich nicht setzen"
    menue; say "Die CarPlay-Karte im Kombi ist AUS. Wirksam nach einem Neustart des MMI."; exit 0
fi
if [ "$AKTION" = karte_an ]; then
    rm -f "$PERS/karte_aus" 2>/dev/null; sync; [ -f "$PERS/karte_aus" ] && abbruch "Schalter laesst sich nicht entfernen"
    [ -f "$PERS/aus_pfeile" ] && { rm -f "$PERS/aus_pfeile"; say "Die Abbiegehinweise gehoeren dazu und sind mit angewaehlt."; }
    menue; say "Die CarPlay-Karte im Kombi ist EIN. Wirksam nach einem Neustart des MMI."; exit 0
fi

if [ "$AKTION" = breitbild_aus ]; then
    rm -f "$PERS/breitbild" 2>/dev/null; sync; [ -f "$PERS/breitbild" ] && abbruch "Schalter laesst sich nicht entfernen"
    menue; say "Breitbild ist AUS. Wirksam nach einem Neustart des MMI."; exit 0
fi
if [ "$AKTION" = breitbild_an ]; then
    [ -d "$PERS" ] || abbruch "$PERS fehlt"
    ist "$MODUL" modul || abbruch "das CarPlay-Modul auf dem Geraet kennt das Breitbild noch nicht (erst STUFE_5_EINBAU) - nichts geaendert"
    B=""
    if [ -f "$SRC_DIR/breitbild.conf" ]; then
        while IFS= read -r z || [ -n "$z" ]; do case "$z" in bild=*) [ -z "$B" ] && B=${z#bild=} ;; esac; done < "$SRC_DIR/breitbild.conf"
    fi
    case "$B" in
        "1280x480 292x110"|"1536x576 292x110"|"1920x720 292x110") ;;
        *) abbruch "breitbild.conf fehlt oder enthaelt keine bekannte Groesse - nichts geaendert" ;;
    esac
    echo "$B" > "$PERS/breitbild.neu" 2>/dev/null && mv "$PERS/breitbild.neu" "$PERS/breitbild"; sync
    V=""; [ -f "$PERS/breitbild" ] && IFS= read -r V < "$PERS/breitbild"
    [ "$V" = "$B" ] || { rm -f "$PERS/breitbild" 2>/dev/null; abbruch "Schalter laesst sich nicht setzen"; }
    menue; say "Breitbild ist EIN: $B mm. Wirksam nach einem Neustart des MMI."; exit 0
fi

if [ "$AKTION" = rueckweg ]; then
    # Zuerst die Freigabe weg: schon damit startet die Oberflaeche wie ab Werk
    rm -f "$PERS/hmi_dauer" 2>/dev/null; sync
    [ -f "$PERS/hmi_dauer" ] && say "!! Freigabe liess sich nicht entfernen"
    schreibbar || abbruch "/mnt/app ist nicht beschreibbar"
    [ "$(lsdstand)" = UNBEKANNT ] && say "Achtung: Startskript ist keine bekannte Fassung; es wird durch das Original ersetzt."
    lsd_original || abbruch "Startskript liess sich nicht zurueckstellen - Zusatzdateien bleiben, die Freigabe ist entfernt"
    say "Startskript ist wieder das Original (geprueft)"
    if [ -d "$Z" ]; then
        for s in $SCHALTER; do [ -f "$Z/eigen_$s" ] && rm -f "$APP/$s"; rm -f "$Z/eigen_$s"; done
        rm -f "$APP/altscreen_cluster_off"   # legt die Oberflaeche beim langen Druck auf das linke Lenkradrad an
        for b in rgd_blank.png flag_atlas.rgba; do [ -f "$LIB/$b" ] && ist "$LIB/$b" "zusatz/bin/$b" && rm -f "$LIB/$b"; done
        [ -f "$Z/eigen_lib" ] && { rmdir "$LIB" 2>/dev/null; rm -f "$Z/eigen_lib"; }
        [ -f "$Z/eigen_menue" ] && rm -f "$ENG/z_wcp.esd"
        rm -f "$Z/jars"/* "$Z/bin"/* "$Z/menue"/* "$Z"/* 2>/dev/null
        rmdir "$Z/jars" "$Z/bin" "$Z/menue" 2>/dev/null; rmdir "$Z" 2>/dev/null
    fi
    rm -f "$PERS/hmi_versuche" "$PERS/hmi_bewaehrt" "$PERS/tasten.conf" "$PERS/karte_aus" "$PERS/karte_gleich" "$PERS/breitbild" "$PERS/aus_pfeile" "$PERS/aus_zeiger" "$PERS/aus_tasten" "$PERS/aus_cover" "$PERS/aus_pdc" "$PERS/aus_klima" "$PERS/menue.esd" "$PERS/protokoll.txt" 2>/dev/null
    sync
    [ -d "$Z" ] && say "Hinweis: $Z ist nicht leer und bleibt stehen (wird nicht mehr benutzt)."
    say ""; say "ZURUECKGESTELLT. Wirksam nach einem Neustart des MMI."
    exit 0
fi

# ---- einbau ----
while read -r n g h; do [ "$n" = modul ] && continue; [ "$(sha "$SRC_DIR/$n")" = "$h" ] || { say "!! Datei auf der Karte beschaedigt: $n - nichts geaendert"; exit 1; }; done < "$LISTE"
[ -d "$PERS" ] || abbruch "$PERS fehlt - nichts geaendert"
ist "$MODUL" modul || abbruch "das CarPlay-Modul auf dem Geraet ist nicht die passende Fassung (erst die Korrektur aus Stufe 4 einbauen) - nichts geaendert"
L=$(lsdstand); [ "$L" = UNBEKANNT ] && abbruch "das Startskript der Oberflaeche ist nicht das bekannte Original - nichts geaendert"
for f in "$JARS"/*.jar "$JARS"/*.zip; do
    [ -f "$f" ] || continue
    case "${f##*/}" in
        AppDevelopment.jar|DevelopmentStubEvo.jar|RemoteHMI-Libs-Ext.jar|diag.jar|lang_data.zip|locale.zip|xEventRecorder.jar|xEventRecorderEvo.jar|xTcpKeyPanel.jar|xTcpLog.jar|NavActiveIgnore.jar) ;;
        *) abbruch "unbekannter Zusatz in der Oberflaeche: ${f##*/} - nichts geaendert" ;;
    esac
done
FREIKB=0
if [ -n "$R" ]; then FREIKB=99999; else
    df -k /mnt/app 2>/dev/null > /tmp/wcp_df5.txt
    while read -r a b c d e; do case "$d" in ''|*[!0-9]*) ;; *) FREIKB=$d ;; esac; done < /tmp/wcp_df5.txt; rm -f /tmp/wcp_df5.txt
fi
[ "$FREIKB" -ge 8000 ] || abbruch "zu wenig Platz auf /mnt/app ($FREIKB KB) - nichts geaendert"
# Sicherung des Startskripts auf der Karte
[ -n "$KARTE" ] && [ -z "$R" ] && mount -uw "$KARTE" 2>/dev/null
mkdir -p "$KS" 2>/dev/null
if [ "$L" = ORIGINAL ] && ! ist "$KS/lsd.sh.stock" lsd.sh.stock; then cp "$LSD" "$KS/lsd.sh.stock" 2>/dev/null; sync; fi
ist "$KS/lsd.sh.stock" lsd.sh.stock || ist "$SRC_DIR/lsd.sh.stock" lsd.sh.stock || abbruch "keine Sicherung des Startskripts moeglich - nichts geaendert"
rm -f "$PERS/hmi_dauer" 2>/dev/null
[ -f "$PERS/hmi_dauer" ] && abbruch "alte Freigabe laesst sich nicht entfernen - nichts geaendert"
schreibbar || abbruch "/mnt/app ist nicht beschreibbar - nichts geaendert"
mkdir -p "$Z/jars" "$Z/bin" "$Z/menue" 2>/dev/null
[ -d "$Z/jars" ] && [ -d "$Z/bin" ] && [ -d "$Z/menue" ] || abbruch "Ordner $Z laesst sich nicht anlegen"
chmod 755 "$Z" "$Z/jars" "$Z/bin" "$Z/menue"
[ -d "$LIB" ] || { mkdir -p "$LIB" && chmod 755 "$LIB" && : > "$Z/eigen_lib"; }
legen "$SRC_DIR/lsd.sh.stock" "$Z/lsd.sh.stock" lsd.sh.stock 644 || abbruch "Sicherung auf dem Geraet fehlgeschlagen"
while read -r n g h; do
    case "$n" in zusatz/*) legen "$SRC_DIR/$n" "$Z/${n#zusatz/}" "$n" 755 || abbruch "Kopieren fehlgeschlagen: $n - Oberflaeche unveraendert" ;; esac
done < "$LISTE"
for b in rgd_blank.png flag_atlas.rgba; do legen "$SRC_DIR/zusatz/bin/$b" "$LIB/$b" "zusatz/bin/$b" 644 || abbruch "Kopieren fehlgeschlagen: $b"; done
say "Zusatzdateien angelegt (geprueft)"
for s in $SCHALTER; do [ -f "$APP/$s" ] || { : > "$APP/$s" && : > "$Z/eigen_$s"; }; [ -f "$APP/$s" ] || abbruch "Schalter $s laesst sich nicht anlegen"; done
# Langer Druck auf die linke Lenkradwalze soll nicht mehr auf die Audi-Karte umschalten: eine Taste
# eintragen, die es nicht gibt (nur in der eigenen Datei). Eine fruehere Umschaltung aufheben.
if [ -f "$Z/eigen_altscreen_toggle_key" ]; then
    echo "-1 -1" > "$APP/altscreen_toggle_key"
    V=""; IFS= read -r V < "$APP/altscreen_toggle_key"; [ "$V" = "-1 -1" ] || abbruch "Schalter altscreen_toggle_key laesst sich nicht schreiben"
fi
rm -f "$APP/altscreen_cluster_off"
tasten || abbruch "Tastenbelegung laesst sich nicht schreiben"
# Auswahlseite im gruenen Menue: Verknuepfung wie bei M.I.B., die Seite selbst liegt in persist
menue
if [ -d "$ENG" ]; then
    if [ ! -f "$ENG/z_wcp.esd" ] || [ -f "$Z/eigen_menue" ]; then
        rm -f "$ENG/z_wcp.esd" 2>/dev/null; ln -s "$PERS/menue.esd" "$ENG/z_wcp.esd" 2>/dev/null && : > "$Z/eigen_menue"
    fi
    if [ -s "$ENG/z_wcp.esd" ]; then say "Auswahlseite im gruenen Menue: carplay_drahtlos"; else say "Hinweis: Auswahlseite im gruenen Menue liess sich nicht anlegen"; fi
fi
rm -f "$PERS/hmi_bewaehrt" 2>/dev/null; echo 0 > "$PERS/hmi_versuche" 2>/dev/null
V=""; [ -f "$PERS/hmi_versuche" ] && IFS= read -r V < "$PERS/hmi_versuche"
[ "$V" = 0 ] && [ ! -f "$PERS/hmi_bewaehrt" ] || abbruch "Startzaehler laesst sich nicht schreiben - Oberflaeche unveraendert"
sync
if ! legen "$SRC_DIR/lsd.sh.wcp" "$LSD" lsd.sh.wcp 777; then
    if lsd_original; then abbruch "Startskript liess sich nicht tauschen - es ist das Original"; fi
    abbruch "Startskript ist beschaedigt. MMI NICHT ausschalten, Markierung STUFE_5_RUECKWEG setzen und das Skript erneut starten"
fi
sync
: > "$PERS/hmi_dauer" 2>/dev/null; sync
[ -f "$PERS/hmi_dauer" ] || abbruch "Freigabe laesst sich nicht setzen - die Oberflaeche startet wie ab Werk"
echo 1 2>/dev/null > "${TMPD:-${R:-}/tmp}/wcp_neustart"   # fluechtig: STATUS weist bis zum Neustart darauf hin
say "Nachher:"
lage
say ""
say "ZUSAETZE EINGEBAUT. Wirksam nach einem Neustart des MMI."
say "Bleibt der Bildschirm danach schwarz: MMI noch einmal neu starten, dann startet von selbst das Original."
exit 0
