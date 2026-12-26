#!/bin/sh
# kern.sh - listet die Speicherabbilder des MMI und kopiert die neuesten von
# btstack auf die Karte. Liest nur vom Geraet; geschrieben wird nur auf die Karte.
# Wireless CarPlay MHI2 (K3346).
set -u
PATH=/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/mnt/app/armle/bin:/mnt/app/armle/sbin:/mnt/app/armle/usr/bin:/mnt/app/armle/usr/sbin:${PATH:-}
export PATH
LOG=${LOG:-/tmp/wcp_kern.log}
T=${T:-/tmp/wcp_k}
KERN=${KERN:-/mnt/ota/system/core}
ZIEL=${ZIEL:-.}
ANZAHL=${ANZAHL:-2}
say() { echo "$@"; echo "$@" >> "$LOG" 2>/dev/null; }
have() { command -v "$1" >/dev/null 2>&1; }
: > "$LOG" 2>/dev/null
mkdir -p "$T" 2>/dev/null
say "=== Wireless CarPlay MHI2 - Speicherabbilder (nur lesen, Kopie auf die Karte) ==="
say ""
say "--- 1. Ordner $KERN ---"
if [ ! -d "$KERN" ]; then say "!! Ordner nicht vorhanden"; rm -f "$T"/* 2>/dev/null; rmdir "$T" 2>/dev/null; say ""; say "=== Ende. Am Geraet wurde nichts geaendert. ==="; exit 1; fi
ls -lt "$KERN" > "$T/l.txt" 2>&1
N=0
while IFS= read -r z; do N=$((N+1)); [ "$N" -le 60 ] && say "    $z"; done < "$T/l.txt"
say "    ($N Zeilen)"
if have df; then df -k "$KERN" > "$T/d.txt" 2>&1; while IFS= read -r z; do say "    $z"; done < "$T/d.txt"; fi
say ""
say "--- 2. Die neuesten $ANZAHL Abbilder von btstack auf die Karte ---"
ls -t "$KERN" > "$T/n.txt" 2>/dev/null
mkdir -p "$ZIEL/kern" 2>/dev/null
K=0
while IFS= read -r n; do
    case "$n" in *btstack*) ;; *) continue ;; esac
    [ "$K" -lt "$ANZAHL" ] || break
    K=$((K+1))
    if cp "$KERN/$n" "$ZIEL/kern/$n" 2>/dev/null; then
        ls -l "$ZIEL/kern/$n" > "$T/c.txt" 2>&1; IFS= read -r y < "$T/c.txt"
        say "kopiert: $y"
    else
        say "!! Kopieren fehlgeschlagen: $n"
    fi
done < "$T/n.txt"
[ "$K" = 0 ] && say "Kein Abbild von btstack gefunden."
sync
rm -f "$T"/* 2>/dev/null; rmdir "$T" 2>/dev/null
say ""
say "=== Ende. Am Geraet wurde nichts geaendert. ==="
exit 0
