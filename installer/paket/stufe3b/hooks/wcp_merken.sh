# wcp_merken.sh - Fehlerspeicher fuer Wireless CarPlay (wird mit "." eingebunden).
# merk <quelle> <text>: haengt eine Zeile an /mnt/persist/carplay/fehler.log an. Uebersteht den Neustart.
# Hoechstens 12 Eintraege je Skriptlauf, gleiche Meldung nicht zweimal hintereinander, hoechstens 150 Zeilen
# (danach bleiben die letzten 80). Nur feste eigene Texte, keine Namen, Adressen oder Strassen. Gibt nie etwas aus.
MERK_N=0
merk_zeit() {
    MZ=""
    for MK_d in /net/rcc/usr/bin/date /bin/date /usr/bin/date /mnt/app/armle/usr/bin/date; do
        [ -x "$MK_d" ] || continue
        MZ=$("$MK_d" "+%d.%m.%Y %H:%M" 2>/dev/null)
        case "$MZ" in [0-3][0-9].[01][0-9].20[0-9][0-9]\ *) return 0 ;; esac
    done
    MZ="Zeit unbekannt"
}
merk() {
    [ "$MERK_N" -lt 12 ] || return 0
    MK_f=${PERS:-/mnt/persist/carplay}/fehler.log
    [ -d "${MK_f%/*}" ] || return 0
    MK_l=""; MK_c=0
    if [ -f "$MK_f" ]; then while IFS= read -r MK_z; do MK_l=$MK_z; MK_c=$((MK_c+1)); done < "$MK_f"; fi
    case "$MK_l" in *" | $1: $2") return 0 ;; esac
    if [ "$MK_c" -ge 150 ]; then
        MK_s=$((MK_c-80)); MK_k=0
        while IFS= read -r MK_z; do MK_k=$((MK_k+1)); [ "$MK_k" -gt "$MK_s" ] && echo "$MK_z"; done < "$MK_f" 2>/dev/null > "$MK_f.neu" && mv "$MK_f.neu" "$MK_f" 2>/dev/null
    fi
    merk_zeit
    echo "$MZ | $1: $2" 2>/dev/null >> "$MK_f"
    MERK_N=$((MERK_N+1))
    return 0
}
