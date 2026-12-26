#!/bin/sh
# auswahl.sh - Auswahl der CarPlay-Zusaetze aus dem gruenen Menue (Seite carplay_drahtlos).
#   zeigen            Stand anzeigen            schreiben        nur die Menueseite neu erzeugen
#   um <teil>         Teil an- oder abwaehlen   alle_an / alle_aus
#   bild <groesse>    aus, 1280, 1536 oder 1920
# Aendert nur kleine Schalterdateien in /mnt/persist/carplay. Wirksam nach einem Neustart des MMI.
trap '' 1 2
PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/usr/bin:${PATH:-}
export PATH
Z=${Z:-/mnt/app/root/hmi-zusatz}
PERS=${PERS:-/mnt/persist/carplay}
M=$PERS/menue.esd
TEILE="pfeile karte zeiger tasten cover"
FEHLER=0
datei() { case "$1" in karte) D=$PERS/karte_aus ;; *) D=$PERS/aus_$1 ;; esac; }
an() { datei "$1"; [ ! -f "$D" ] || return 1; [ "$1" != karte ] || [ ! -f "$PERS/aus_pfeile" ]; }
setze() {   # setze <teil> an|aus
    datei "$1"
    if [ "$2" = an ]; then rm -f "$D" 2>/dev/null; [ ! -f "$D" ] || FEHLER=1
    else echo aus 2>/dev/null > "$D"; [ -f "$D" ] || FEHLER=1; fi
}
name() {
    case "$1" in
        pfeile) N="Abbiegehinweise im VC und HUD" ;;
        karte)  N="CarPlay-Karte im VC, Zoom mit der Lenkradwalze" ;;
        zeiger) N="Zeiger und Gesten ueber die Touch-Flaeche" ;;
        tasten) N="CarPlay-Apps auf den Tasten 1-8" ;;
        cover)  N="Album-Cover im VC" ;;
    esac
}
haken() { if an "$1"; then H="[X]"; else H="[  ]"; fi; }
bild() { B=aus; V=""; [ -f "$PERS/breitbild" ] && IFS= read -r V < "$PERS/breitbild"; case "$V" in 1280x480*) B=1280 ;; 1536x576*) B=1536 ;; 1920x720*) B=1920 ;; esac; }
punkt() { if [ "$B" = "$1" ]; then H="(X)"; else H="(  )"; fi; }
zeigen() {
    for t in $TEILE; do haken $t; name $t; echo "  $H $N"; done
    bild; case "$B" in aus) echo "  [  ] Breitbild (Bildgroesse wie ab Werk)" ;; *) echo "  [X] Breitbild $B" ;; esac
}
text() { echo "keyValue"; echo "    value   String sys 0x00000000 0"; echo "    label   \"$1\""; echo "    poll    0"; echo ""; }
knopf() { echo "script"; echo "    value   sys 1 0x0100 \"$Z/menue/$1\""; echo "    label   \"$2\""; echo ""; }
schreiben() {
    {
        echo "# erzeugt von auswahl.sh - nicht von Hand aendern"
        echo "screen carplay_drahtlos main"; echo ""
        text "Wireless CarPlay: Teile an- und abwaehlen. Wirksam nach einem Neustart des MMI."
        text "Die Haken hier stimmen, sobald das gruene Menue neu geoeffnet wurde."
        for t in $TEILE; do haken $t; name $t; knopf "um_$t.sh" "$H $N"; done
        text "________________________________________________________________"
        text "CarPlay-Bild fuer einen breiten Nachruestbildschirm (1920x720):"
        bild
        punkt aus;  knopf bild_aus.sh  "$H aus, wie ab Werk"
        punkt 1280; knopf bild_1280.sh "$H 1280 x 480 (empfohlen)"
        punkt 1536; knopf bild_1536.sh "$H 1536 x 576"
        punkt 1920; knopf bild_1920.sh "$H 1920 x 720"
        text "________________________________________________________________"
        knopf alle_an.sh  "Alle Zusaetze anwaehlen"
        knopf alle_aus.sh "Alle Zusaetze abwaehlen (CarPlay selbst bleibt)"
        knopf zeigen.sh   "Aktuellen Stand anzeigen"
    } > "$M.neu" 2>/dev/null && mv "$M.neu" "$M" 2>/dev/null && [ -s "$M" ]
}
neuerstart() {   # andere Zusammenstellung: der Startschutz faengt wieder streng an (ein Fehlstart genuegt)
    rm -f "$PERS/hmi_bewaehrt" 2>/dev/null; [ -f "$PERS/hmi_versuche" ] && echo 0 > "$PERS/hmi_versuche" 2>/dev/null
}
schluss() {
    schreiben || echo "Hinweis: Die Menueseite liess sich nicht erneuern."
    sync
    echo ""; echo "Auswahl jetzt:"; zeigen; echo ""
    if [ "$FEHLER" = 0 ]; then echo "GESPEICHERT. Wirksam nach einem Neustart des MMI."; else echo "!! Die Auswahl liess sich nicht vollstaendig speichern."; fi
    echo "Jetzt mit der Back-Taste zurueck."
    exit "$FEHLER"
}
[ -d "$PERS" ] || { echo "!! $PERS fehlt - Wireless CarPlay ist nicht eingebaut."; exit 1; }
case "${1:-zeigen}" in
    zeigen) echo "Wireless CarPlay - Auswahl:"; zeigen; exit 0 ;;
    schreiben) schreiben; exit $? ;;
    um)
        case " $TEILE " in *" ${2:-} "*) ;; *) echo "!! unbekannter Teil"; exit 1 ;; esac
        name "$2"
        if an "$2"; then
            setze "$2" aus; echo "Abgewaehlt: $N"
            if [ "$2" = pfeile ]; then setze karte aus; echo "Die CarPlay-Karte im VC braucht die Abbiegehinweise und ist mit abgewaehlt."; fi
        else
            setze "$2" an; echo "Angewaehlt: $N"
            if [ "$2" = karte ] && ! an pfeile; then setze pfeile an; echo "Die Abbiegehinweise gehoeren dazu und sind mit angewaehlt."; fi
        fi
        neuerstart; schluss ;;
    alle_an)  for t in $TEILE; do setze $t an; done;  neuerstart; schluss ;;
    alle_aus) for t in $TEILE; do setze $t aus; done; neuerstart; schluss ;;
    bild)
        case "${2:-}" in
            aus)  rm -f "$PERS/breitbild" 2>/dev/null; [ ! -f "$PERS/breitbild" ] || FEHLER=1; schluss ;;
            1280) G="1280x480 292x110" ;; 1536) G="1536x576 292x110" ;; 1920) G="1920x720 292x110" ;;
            *) echo "!! unbekannte Groesse"; exit 1 ;;
        esac
        echo "$G" > "$PERS/breitbild.neu" 2>/dev/null && mv "$PERS/breitbild.neu" "$PERS/breitbild" 2>/dev/null
        bild; [ "$B" = "$2" ] || FEHLER=1
        schluss ;;
    *) echo "!! unbekannte Aktion"; exit 1 ;;
esac
