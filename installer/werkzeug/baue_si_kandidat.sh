#!/bin/bash
# Erzeugt am Rechner den angepassten Smartphone-Dienst fuer MHI2 (K3346) aus der Sicherung.
# Aendert nichts am MMI. Ausgabe: paket/stufe3/smartphone_integrator.wcp
set -euo pipefail
P="/Volumes/Lexar/KI/Audi MMI"; [ -d "$P" ] || P="$HOME/mnt/Audi MMI"
SI=$(ls -d "$P"/sicherung/sd_2026-12-24/MU1438*/advanced/MU1438-appimg)/eso/bin/apps/smartphone_integrator
T=$(mktemp -d); echo "SI_PROFILE = 'mhi2-k3346'" > "$T/si_profile.py"
OUT="$P/arbeit/installer_mhi2/paket/stufe3"; mkdir -p "$OUT"
cd "$P/arbeit/port_mhi2"
PYTHONPATH="$T" python3 deploy/binpatch/si_wireless_patcher.py check "$SI"
PYTHONPATH="$T" python3 deploy/binpatch/si_wireless_patcher.py patch "$SI" "$OUT/smartphone_integrator.wcp"
shasum -a 256 "$SI" "$OUT/smartphone_integrator.wcp"
