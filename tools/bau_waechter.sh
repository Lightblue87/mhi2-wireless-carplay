#!/bin/bash
# Bau-Wächter: wartet auf eine Bauanfrage und startet dann bauen_mhi2.sh.
# Einmal im Terminal starten und offen lassen. Beenden mit Ctrl+C.
# Er führt nur das feste Bauskript aus, keine anderen Befehle.
# Anfrage:  /Volumes/Lexar/qnx-dev/logs/bau_anfrage.txt  (Inhalt = beliebige neue Kennung)
# Status:   /Volumes/Lexar/qnx-dev/logs/bau_status.txt
# Ändert nichts am MMI.
set -u
ROOT="${BAU_ROOT:-/Volumes/Lexar/qnx-dev}"
BAU="${BAU_SKRIPT:-/Volumes/Lexar/KI/Audi MMI/bauen_mhi2.sh}"
ANFRAGE="$ROOT/logs/bau_anfrage.txt"
STATUS="$ROOT/logs/bau_status.txt"
PAUSE="${BAU_PAUSE:-5}"
[ -x "$BAU" ] || { echo "Bauskript fehlt: $BAU" >&2; exit 1; }
# Mac wach halten, solange der Wächter läuft (nur wenn vorhanden)
command -v caffeinate >/dev/null 2>&1 && caffeinate -i -w $$ &
letzte=""
[ -f "$ANFRAGE" ] && letzte="$(cat "$ANFRAGE" 2>/dev/null)"
echo "bereit $(date '+%Y-%m-%d %H:%M:%S') letzte=$letzte" > "$STATUS"
echo "Bau-Wächter läuft. Warte auf Anfragen in $ANFRAGE (Ctrl+C beendet)."
while :; do
    if [ -f "$ANFRAGE" ]; then
        neu="$(cat "$ANFRAGE" 2>/dev/null)"
        if [ -n "$neu" ] && [ "$neu" != "$letzte" ]; then
            letzte="$neu"
            echo "laeuft $(date '+%Y-%m-%d %H:%M:%S') anfrage=$neu" > "$STATUS"
            echo "=== Bauanfrage $neu, Start $(date '+%H:%M:%S') ==="
            "$BAU" > "$ROOT/logs/bau_waechter_letzter_lauf.txt" 2>&1
            rc=$?
            echo "fertig $(date '+%Y-%m-%d %H:%M:%S') anfrage=$neu rueckgabe=$rc" > "$STATUS"
            echo "=== fertig, Rückgabewert $rc ==="
        fi
    fi
    sleep "$PAUSE"
done
