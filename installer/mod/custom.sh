#!/bin/sh
# Wireless CarPlay MHI2 (K3346) - Starter fuer M.I.B.
#
# Ohne Markierungsdatei laeuft die Zustandspruefung (status.sh). Sie liest und aendert
# nichts am Geraet; sie schreibt ein Protokoll nach /tmp und eine Kopie auf die
# SD-Karte (mod/wcp/status_letzter_lauf.log).
#
# Aufbau auf der Karte:  /mod/custom.sh, /mod/command.sh, /mod/wcp/status.sh,
# /mod/wcp/stock.lst
set -u
echo "=== Wireless CarPlay MHI2 (K3346) - Starter ==="

case $0 in
    */*) SELF_DIR=${0%/*} ;;
    *)   SELF_DIR=. ;;
esac

PAYLOAD=""
for d in "$SELF_DIR/wcp" /fs/*/mod/wcp /mnt/*/mod/wcp /net/*/fs/*/mod/wcp; do
    if [ -f "$d/status.sh" ] && [ -f "$d/stock.lst" ]; then
        PAYLOAD=$d
        break
    fi
done
if [ -z "$PAYLOAD" ]; then
    echo "!! Dateien nicht gefunden: erwartet /mod/wcp/status.sh und /mod/wcp/stock.lst"
    exit 1
fi
echo "Dateien: $PAYLOAD"

# Aufruf aus dem M.I.B.-Menue (esd/scripts/wcp_*.sh) mit WCP_NUR=<Markierung>: genau diese Aufgabe laeuft.
# Andere gesetzte Markierungen ruhen solange und stehen danach wieder da.
if [ -n "${WCP_NUR:-}" ]; then
    NUR=$WCP_NUR; unset WCP_NUR
    WEITER=""
    case "$NUR" in
        CARPLAY_EINBAU|CARPLAY_ENTFERNEN)
            G=einbau; [ "$NUR" = CARPLAY_ENTFERNEN ] && G=entfernen
            SRC_DIR="$PAYLOAD" sh "$PAYLOAD/grund.sh" "$G" > /tmp/wcp_grund.txt 2>&1 || { cat /tmp/wcp_grund.txt; exit 1; }
            NUR=""
            while IFS= read -r z; do case "$z" in "SCHRITT "*) NUR=${z#SCHRITT } ;; ENDE) ;; *) echo "$z" ;; esac; done < /tmp/wcp_grund.txt
            [ -n "$NUR" ] || exit 0
            WEITER="Jetzt das MMI neu starten und denselben Eintrag noch einmal waehlen, bis VOLLSTAENDIG erscheint." ;;
    esac
    case "$NUR" in
        STUFE_5_EINBAU|STUFE_5_RUECKWEG|STUFE_5_TASTEN|STUFE_4_STATUS) ;;
        STUFE_1B_EINBAU|STUFE_3A_EINBAU|STUFE_3B_EINBAU|STUFE_4_EINBAU|STUFE_3A_RUECKWEG|STUFE_3B_RUECKWEG|STUFE_1B_RUECKWEG) [ -n "$WEITER" ] || { echo "!! unbekannte Aufgabe $NUR"; exit 1; } ;;
        *) echo "!! unbekannte Aufgabe $NUR"; exit 1 ;;
    esac
    K=${PAYLOAD%/mod/*}; [ "$K" = "$PAYLOAD" ] || mount -uw "$K" 2>/dev/null
    for f in "$PAYLOAD"/STUFE_*; do
        case "${f##*/}" in *.*) ;; *) [ -f "$f" ] && mv "$f" "$f.wartet" ;; esac
    done
    echo menue 2>/dev/null > "$PAYLOAD/$NUR"
    RC=1
    if [ -f "$PAYLOAD/$NUR" ]; then sh "$PAYLOAD/../custom.sh"; RC=$?
    else echo "!! Die Karte ist schreibgeschuetzt - nichts geaendert."; fi
    rm -f "$PAYLOAD/$NUR" 2>/dev/null
    for f in "$PAYLOAD"/STUFE_*.wartet; do [ -f "$f" ] && mv "$f" "${f%.wartet}"; done
    sync
    if [ "$RC" = 0 ] && [ -n "$WEITER" ]; then echo ""; echo "$WEITER"; fi
    exit "$RC"
fi

# Welche Stufe laeuft, bestimmt eine leere Markierungsdatei auf der Karte:
#   mod/wcp/STUFE_1A  -> Trockenprobe (stufe1a.sh), sonst die Zustandspruefung.
#   mod/wcp/STUFE_1B_RUECKWEG -> btstack zurueck auf das Original (hat Vorrang)
#   mod/wcp/STUFE_1B_EINBAU   -> btstack gegen die geaenderte Fassung tauschen
#   mod/wcp/STUFE_1C_START    -> Pruefung, dann Dienst auf Zeit (stufe1c.sh)
#   mod/wcp/STUFE_1C_PRUEFUNG -> nur die Pruefung der Geraetedaten (nur lesen)
CARD=${PAYLOAD%/mod/*}
S3B=$PAYLOAD/stufe3b
lauf3b() {   # lauf3b <aktion> <protokollname>: Paket mod/wcp/stufe3b, Ausgabe ins Protokoll und auf den Schirm
    RUN_LOG=/tmp/wcp_stufe3b.log
    KOPIE_NAME=$2
    [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
    echo "=== Wireless CarPlay MHI2 - Stufe 3b, Aktion: $1 ===" > "$RUN_LOG"
    AKTION=$1 SRC_DIR="$S3B" sh "$S3B/stufe3b.sh" >> "$RUN_LOG" 2>&1
    RC=$?
    cat "$RUN_LOG"
}
S5=$PAYLOAD/stufe5
lauf5() {   # lauf5 <aktion>: Zusaetze der Oberflaeche, Ausgabe wird an RUN_LOG angehaengt
    AKTION=$1 KARTE="$CARD" SRC_DIR="$S5" LOG=/tmp/wcp_stufe5.log sh "$S5/stufe5.sh"
    RC=$?
    cat /tmp/wcp_stufe5.log >> "$RUN_LOG"
}
if [ -f "$PAYLOAD/STUFE_5_RUECKWEG" ] && [ -f "$S5/stufe5.sh" ]; then
    echo "Markierung STUFE_5_RUECKWEG gefunden - Zusaetze der Oberflaeche entfernen"
    RUN_LOG=/tmp/wcp_stufe5l.log; : > "$RUN_LOG"
    KOPIE_NAME=stufe5_rueckweg_letzter_lauf.log
    lauf5 rueckweg
elif [ -f "$PAYLOAD/STUFE_3B_RUECKWEG" ] && [ -f "$S3B/stufe3b.sh" ]; then
    echo "Markierung STUFE_3B_RUECKWEG gefunden - Startkette zurueck auf den Werksstand"
    lauf3b rueckweg stufe3b_rueckweg_letzter_lauf.log
elif [ -f "$PAYLOAD/STUFE_4_AUS" ] && [ -f "$PAYLOAD/stufe3a.sh" ]; then
    echo "Markierung STUFE_4_AUS gefunden - Dauerbetrieb ausschalten"
    RUN_LOG=/tmp/wcp_stufe3a.log
    KOPIE_NAME=stufe4_aus_letzter_lauf.log
    AKTION=dauer_aus KARTE="$CARD" SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe3a.sh"
    RC=$?
elif [ -f "$PAYLOAD/STUFE_4_EINBAU" ] && [ -f "$PAYLOAD/stufe3a.sh" ] && [ -f "$S3B/stufe3b.sh" ]; then
    echo "Markierung STUFE_4_EINBAU gefunden - Dauerbetrieb ohne SD-Karte einschalten"
    lauf3b aktualisieren stufe4_einbau_letzter_lauf.log
    if [ "$RC" = "0" ]; then
        AKTION=dauer KARTE="$CARD" SRC_DIR="$PAYLOAD" LOG=/tmp/wcp_stufe3a.log sh "$PAYLOAD/stufe3a.sh"
        RC=$?
        cat /tmp/wcp_stufe3a.log >> "$RUN_LOG"
    fi
    if [ "$RC" = "0" ]; then mv "$PAYLOAD/STUFE_4_EINBAU" "$PAYLOAD/STUFE_4_EINBAU.erledigt" 2>/dev/null && sync; fi
elif [ -f "$PAYLOAD/STUFE_5_EINBAU" ] && [ -f "$S5/stufe5.sh" ] && [ -f "$S3B/stufe3b.sh" ]; then
    echo "Markierung STUFE_5_EINBAU gefunden - Zusaetze der Oberflaeche einbauen (Navi und Karte im VC, Zeiger, Tasten, Cover)"
    lauf3b aktualisieren stufe5_einbau_letzter_lauf.log
    if [ "$RC" = "0" ]; then lauf5 einbau; fi
    if [ "$RC" = "0" ]; then mv "$PAYLOAD/STUFE_5_EINBAU" "$PAYLOAD/STUFE_5_EINBAU.erledigt" 2>/dev/null && sync; fi
elif [ -f "$PAYLOAD/STUFE_5_TASTEN" ] && [ -f "$S5/stufe5.sh" ]; then
    echo "Markierung STUFE_5_TASTEN gefunden - Tastenbelegung uebernehmen"
    RUN_LOG=/tmp/wcp_stufe5l.log; : > "$RUN_LOG"
    KOPIE_NAME=stufe5_tasten_letzter_lauf.log
    [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
    lauf5 tasten
    if [ "$RC" = "0" ]; then mv "$PAYLOAD/STUFE_5_TASTEN" "$PAYLOAD/STUFE_5_TASTEN.erledigt" 2>/dev/null && sync; fi
elif [ -f "$PAYLOAD/STUFE_5_KARTE_AUS" ] && [ -f "$S5/stufe5.sh" ]; then
    echo "Markierung STUFE_5_KARTE_AUS gefunden - CarPlay-Karte im Kombi abschalten"
    RUN_LOG=/tmp/wcp_stufe5l.log; : > "$RUN_LOG"
    KOPIE_NAME=stufe5_karte_letzter_lauf.log
    [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
    lauf5 karte_aus
    if [ "$RC" = "0" ]; then mv "$PAYLOAD/STUFE_5_KARTE_AUS" "$PAYLOAD/STUFE_5_KARTE_AUS.erledigt" 2>/dev/null && sync; fi
elif [ -f "$PAYLOAD/STUFE_5_KARTE_AN" ] && [ -f "$S5/stufe5.sh" ]; then
    echo "Markierung STUFE_5_KARTE_AN gefunden - CarPlay-Karte im Kombi einschalten"
    RUN_LOG=/tmp/wcp_stufe5l.log; : > "$RUN_LOG"
    KOPIE_NAME=stufe5_karte_letzter_lauf.log
    [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
    lauf5 karte_an
    if [ "$RC" = "0" ]; then mv "$PAYLOAD/STUFE_5_KARTE_AN" "$PAYLOAD/STUFE_5_KARTE_AN.erledigt" 2>/dev/null && sync; fi
elif [ -f "$PAYLOAD/STUFE_5_BREITBILD_AUS" ] && [ -f "$S5/stufe5.sh" ]; then
    echo "Markierung STUFE_5_BREITBILD_AUS gefunden - CarPlay-Bild wieder wie ab Werk"
    RUN_LOG=/tmp/wcp_stufe5l.log; : > "$RUN_LOG"
    KOPIE_NAME=stufe5_breitbild_letzter_lauf.log
    [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
    lauf5 breitbild_aus
    if [ "$RC" = "0" ]; then mv "$PAYLOAD/STUFE_5_BREITBILD_AUS" "$PAYLOAD/STUFE_5_BREITBILD_AUS.erledigt" 2>/dev/null && sync; fi
elif [ -f "$PAYLOAD/STUFE_5_BREITBILD_AN" ] && [ -f "$S5/stufe5.sh" ]; then
    echo "Markierung STUFE_5_BREITBILD_AN gefunden - CarPlay-Bild fuer den breiten Bildschirm"
    RUN_LOG=/tmp/wcp_stufe5l.log; : > "$RUN_LOG"
    KOPIE_NAME=stufe5_breitbild_letzter_lauf.log
    [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
    lauf5 breitbild_an
    if [ "$RC" = "0" ]; then mv "$PAYLOAD/STUFE_5_BREITBILD_AN" "$PAYLOAD/STUFE_5_BREITBILD_AN.erledigt" 2>/dev/null && sync; fi
elif [ -f "$PAYLOAD/STUFE_4_STATUS" ] && [ -f "$PAYLOAD/stufe4.sh" ]; then
    echo "Markierung STUFE_4_STATUS gefunden - Zustand des Dauerbetriebs (nur lesen)"
    RUN_LOG=/tmp/wcp_stufe4.log
    KOPIE_NAME=stufe4_status_letzter_lauf.log
    SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe4.sh"
    RC=$?
elif [ -f "$PAYLOAD/STUFE_3B_EINBAU" ] && [ -f "$S3B/stufe3b.sh" ]; then
    echo "Markierung STUFE_3B_EINBAU gefunden - Startkette fuer den Smartphone-Dienst einbauen"
    lauf3b einbau stufe3b_einbau_letzter_lauf.log
    if [ "$RC" = "0" ]; then mv "$PAYLOAD/STUFE_3B_EINBAU" "$PAYLOAD/STUFE_3B_EINBAU.erledigt" 2>/dev/null && sync; fi
elif [ -f "$PAYLOAD/STUFE_3B_AKTUALISIEREN" ] && [ -f "$S3B/stufe3b.sh" ]; then
    echo "Markierung STUFE_3B_AKTUALISIEREN gefunden - geaenderte Dateien der Startkette austauschen"
    lauf3b aktualisieren stufe3b_aktualisieren_letzter_lauf.log
    if [ "$RC" = "0" ]; then mv "$PAYLOAD/STUFE_3B_AKTUALISIEREN" "$PAYLOAD/STUFE_3B_AKTUALISIEREN.erledigt" 2>/dev/null && sync; fi
elif [ -f "$PAYLOAD/STUFE_3B_PRUEFUNG" ] && [ -f "$S3B/stufe3b.sh" ]; then
    echo "Markierung STUFE_3B_PRUEFUNG gefunden - Paket und Ausgangszustand pruefen (nur lesen)"
    lauf3b pruefung stufe3b_pruefung_letzter_lauf.log
elif [ -f "$PAYLOAD/STUFE_3B_STATUS" ] && [ -f "$S3B/stufe3b.sh" ]; then
    echo "Markierung STUFE_3B_STATUS gefunden - Zustand der Startkette (nur lesen)"
    lauf3b status stufe3b_status_letzter_lauf.log
elif [ -f "$PAYLOAD/STUFE_3A_RUECKWEG" ] && [ -f "$PAYLOAD/stufe3a.sh" ]; then
    echo "Markierung STUFE_3A_RUECKWEG gefunden - Smartphone-Dienst zurueck auf das Original"
    RUN_LOG=/tmp/wcp_stufe3a.log
    KOPIE_NAME=stufe3a_rueckweg_letzter_lauf.log
    AKTION=rueckweg KARTE="$CARD" SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe3a.sh"
    RC=$?
elif [ -f "$PAYLOAD/STUFE_3A_EINBAU" ] && [ -f "$PAYLOAD/stufe3a.sh" ]; then
    echo "Markierung STUFE_3A_EINBAU gefunden - Starter fuer den Smartphone-Dienst einbauen"
    RUN_LOG=/tmp/wcp_stufe3a.log
    KOPIE_NAME=stufe3a_einbau_letzter_lauf.log
    AKTION=einbau KARTE="$CARD" SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe3a.sh"
    RC=$?
    if [ "$RC" = "0" ]; then
        [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
        mv "$PAYLOAD/STUFE_3A_EINBAU" "$PAYLOAD/STUFE_3A_EINBAU.erledigt" 2>/dev/null && sync
    fi
elif [ -f "$PAYLOAD/STUFE_3A_EINMAL" ] && [ -f "$PAYLOAD/stufe3a.sh" ]; then
    echo "Markierung STUFE_3A_EINMAL gefunden - Einmal-Freigabe fuer den angepassten Smartphone-Dienst"
    RUN_LOG=/tmp/wcp_stufe3a.log
    KOPIE_NAME=stufe3a_einmal_letzter_lauf.log
    AKTION=einmal KARTE="$CARD" SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe3a.sh"
    RC=$?
    if [ "$RC" = "0" ]; then
        [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
        mv "$PAYLOAD/STUFE_3A_EINMAL" "$PAYLOAD/STUFE_3A_EINMAL.erledigt" 2>/dev/null && sync
    fi
elif [ -f "$PAYLOAD/STUFE_3A_EINMAL_WLAN" ] && [ -f "$PAYLOAD/stufe3a.sh" ]; then
    echo "Markierung STUFE_3A_EINMAL_WLAN gefunden - Einmal-Freigabe fuer den angepassten Smartphone-Dienst mit WLAN-Geraeten"
    RUN_LOG=/tmp/wcp_stufe3a.log
    KOPIE_NAME=stufe3a_einmal_wlan_letzter_lauf.log
    AKTION=einmal_wlan KARTE="$CARD" SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe3a.sh"
    RC=$?
    if [ "$RC" = "0" ]; then
        [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
        mv "$PAYLOAD/STUFE_3A_EINMAL_WLAN" "$PAYLOAD/STUFE_3A_EINMAL_WLAN.erledigt" 2>/dev/null && sync
    fi
elif [ -f "$PAYLOAD/STUFE_3C" ] && [ -f "$PAYLOAD/stufe3c.sh" ]; then
    echo "Markierung STUFE_3C gefunden - Sitzung ueber den Smartphone-Dienst (Netzregeln und Dienst auf Zeit)"
    RUN_LOG=/tmp/wcp_stufe3c.log
    KOPIE_NAME=stufe3c_letzter_lauf.log
    [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
    # alte Protokolle weglegen, damit sie nicht mit dem neuen Lauf verwechselt werden
    [ -f "$PAYLOAD/stufe3c_letzter_lauf.log" ] && mv "$PAYLOAD/stufe3c_letzter_lauf.log" "$PAYLOAD/stufe3c_vorheriger_lauf.log" 2>/dev/null
    rm -f "$PAYLOAD/stufe3c_zwischenstand.log" 2>/dev/null
    AKTION=start SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe3c.sh"
    RC=$?
elif [ -f "$PAYLOAD/STUFE_3A_STATUS" ] && [ -f "$PAYLOAD/stufe3a.sh" ]; then
    echo "Markierung STUFE_3A_STATUS gefunden - Zustand des Smartphone-Dienstes (nur lesen)"
    RUN_LOG=/tmp/wcp_stufe3a.log
    KOPIE_NAME=stufe3a_status_letzter_lauf.log
    AKTION=status SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe3a.sh"
    RC=$?
elif [ -f "$PAYLOAD/STUFE_1B_RUECKWEG" ] && [ -f "$PAYLOAD/stufe1b.sh" ]; then
    echo "Markierung STUFE_1B_RUECKWEG gefunden - btstack zurueck auf das Original"
    RUN_LOG=/tmp/wcp_stufe1b.log
    KOPIE_NAME=stufe1b_rueckweg_letzter_lauf.log
    AKTION=rueckweg KARTE="$CARD" SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe1b.sh"
    RC=$?
elif [ -f "$PAYLOAD/STUFE_1B_EINBAU" ] && [ -f "$PAYLOAD/stufe1b.sh" ]; then
    echo "Markierung STUFE_1B_EINBAU gefunden - btstack wird getauscht"
    RUN_LOG=/tmp/wcp_stufe1b.log
    KOPIE_NAME=stufe1b_einbau_letzter_lauf.log
    AKTION=einbau KARTE="$CARD" SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe1b.sh"
    RC=$?
    # Nach gelungenem Einbau die Markierung zuruecknehmen, damit der naechste
    # Start (nach dem Neustart des MMI) die naechste Stufe ausfuehrt.
    if [ "$RC" = "0" ]; then
        [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
        mv "$PAYLOAD/STUFE_1B_EINBAU" "$PAYLOAD/STUFE_1B_EINBAU.erledigt2" 2>/dev/null && sync
    fi
elif [ -f "$PAYLOAD/STUFE_2D" ] && [ -f "$PAYLOAD/stufe2d.sh" ]; then
    echo "Markierung STUFE_2D gefunden - erste vollstaendige Sitzung (Empfaenger, Netzregeln, Dienst, Anwahl)"
    RUN_LOG=/tmp/wcp_stufe2d.log
    KOPIE_NAME=stufe2d_letzter_lauf.log
    [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
    AKTION=start SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe2d.sh"
    RC=$?
elif [ -f "$PAYLOAD/STUFE_2C" ] && [ -f "$PAYLOAD/stufe2c.sh" ]; then
    echo "Markierung STUFE_2C gefunden - Empfaenger, erster Start (dio_manager mit Zusatzmodul, auf Zeit)"
    RUN_LOG=/tmp/wcp_stufe2c.log
    KOPIE_NAME=stufe2c_letzter_lauf.log
    [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
    AKTION=start SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe2c.sh"
    RC=$?
elif [ -f "$PAYLOAD/STUFE_2B" ] && [ -f "$PAYLOAD/stufe2b.sh" ]; then
    echo "Markierung STUFE_2B gefunden - Bestandsaufnahme Empfaengerseite (nur lesen)"
    RUN_LOG=/tmp/wcp_stufe2b.log
    KOPIE_NAME=stufe2b_letzter_lauf.log
    SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe2b.sh"
    RC=$?
elif [ -f "$PAYLOAD/KERNKOPIE" ] && [ -f "$PAYLOAD/kern.sh" ]; then
    echo "Markierung KERNKOPIE gefunden - Speicherabbilder listen und auf die Karte kopieren"
    RUN_LOG=/tmp/wcp_kern.log
    KOPIE_NAME=kern_letzter_lauf.log
    [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
    ZIEL="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/kern.sh"
    RC=$?
elif [ -f "$PAYLOAD/ABSTURZINFO" ] && [ -f "$PAYLOAD/absturz.sh" ]; then
    echo "Markierung ABSTURZINFO gefunden - Absturzhinweise sammeln (nur lesen)"
    RUN_LOG=/tmp/wcp_absturz.log
    KOPIE_NAME=absturz_letzter_lauf.log
    LOG="$RUN_LOG" sh "$PAYLOAD/absturz.sh"
    RC=$?
elif [ -f "$PAYLOAD/STUFE_1C_START" ] && [ -f "$PAYLOAD/stufe1c.sh" ]; then
    echo "Markierung STUFE_1C_START gefunden - Pruefung, dann laeuft der Dienst auf Zeit"
    RUN_LOG=/tmp/wcp_stufe1c.log
    KOPIE_NAME=stufe1c_start_letzter_lauf.log
    AKTION=start SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe1c.sh"
    RC=$?
elif [ -f "$PAYLOAD/STUFE_1C_PRUEFUNG" ] && [ -f "$PAYLOAD/stufe1c.sh" ]; then
    echo "Markierung STUFE_1C_PRUEFUNG gefunden - Pruefung der Geraetedaten (nur lesen)"
    RUN_LOG=/tmp/wcp_stufe1c.log
    KOPIE_NAME=stufe1c_pruefung_letzter_lauf.log
    AKTION=pruefung SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe1c.sh"
    RC=$?
elif [ -f "$PAYLOAD/STUFE_1A" ] && [ -f "$PAYLOAD/stufe1a.sh" ]; then
    echo "Markierung STUFE_1A gefunden - Trockenprobe"
    RUN_LOG=/tmp/wcp_stufe1a.log
    KOPIE_NAME=stufe1a_letzter_lauf.log
    SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/stufe1a.sh"
    RC=$?
else
    RUN_LOG=/tmp/wcp_status.log
    KOPIE_NAME=status_letzter_lauf.log
    SRC_DIR="$PAYLOAD" LOG="$RUN_LOG" sh "$PAYLOAD/status.sh"
    RC=$?
fi

# Protokoll auf die Karte kopieren (die Karte ist sonst nur lesbar eingebunden).
CARD=${PAYLOAD%/mod/*}
KOPIE=""
if [ -f "$RUN_LOG" ]; then
    [ "$CARD" = "$PAYLOAD" ] || mount -uw "$CARD" 2>/dev/null
    if cp "$RUN_LOG" "$PAYLOAD/$KOPIE_NAME" 2>/dev/null; then
        sync
        KOPIE="$PAYLOAD/$KOPIE_NAME"
    fi
fi
echo ""
case "$KOPIE_NAME" in
    stufe1b_*|stufe1c_start*|stufe2c_*|stufe2d_*|stufe3c_*|stufe3a_einbau*|stufe3a_einmal*|stufe3a_rueckweg*|stufe3b_einbau*|stufe3b_rueckweg*|stufe3b_aktualisieren*|stufe4_einbau*|stufe4_aus*|stufe5_*)
        if [ "$RC" = "0" ]; then echo "Fertig (siehe Meldungen oben)."; else echo "!! Abgebrochen (Rueckgabewert $RC) - siehe Meldungen oben."; fi ;;
    *)
        if [ "$RC" = "0" ]; then echo "Fertig. Am Geraet wurde nichts geaendert."
        else echo "!! Die Pruefung wurde abgebrochen (Rueckgabewert $RC). Am Geraet wurde nichts geaendert."; fi ;;
esac
if [ -n "$KOPIE" ]; then
    echo "Protokoll auf der Karte: mod/wcp/$KOPIE_NAME"
else
    echo "Protokoll konnte nicht auf die Karte kopiert werden - bitte Bildschirm fotografieren."
fi
exit "$RC"
