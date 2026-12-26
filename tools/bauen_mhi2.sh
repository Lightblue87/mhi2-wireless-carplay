#!/bin/bash
# Baut die baufertigen Teile für MHI2 (K3346) in der Arbeitskopie.
# Ändert nichts am MMI und nichts an den Originaldateien. Ausgabe: logs/bau_mhi2_<Zeit>.log
set -uo pipefail
ROOT=/Volumes/Lexar/qnx-dev
WORK="$ROOT/sources/port_mhi2"
LOG="$ROOT/logs/bau_mhi2_$(date +%Y%m%d_%H%M%S).log"
[ -d "$WORK" ] || { echo "Arbeitskopie fehlt: $WORK" >&2; exit 1; }
"$ROOT/bin/start-dev" || { echo "start-dev fehlgeschlagen" >&2; exit 1; }
source "$ROOT/env.sh" || exit 1
cd "$WORK" || exit 1
export QNX_TOOLCHAIN_VARIANT=rust
export SI_EXTRA_CFLAGS="-DSI_TARGET_MHI2_K3346 -DSI_MHI2_STATIC_ONLY_ACK"
export HOOK_EXTRA_CFLAGS="-DCARPLAY_TARGET_MHI2_K3346 -DDIO_TARGET_MHI2_K3346 -DDIO_MHI2_STATIC_ONLY_ACK"
echo "Protokoll: $LOG"
./scripts/build_wireless.sh 2>&1 | tee "$LOG"
rc=${PIPESTATUS[0]}
# Pruefprogramm fuer das Geraet (SHA-256), weil dem MMI cksum und cmp fehlen.
# Docker darf nur unter qnx-dev schreiben; die Quelle wird deshalb dorthin kopiert.
QUELLE="/Volumes/Lexar/KI/Audi MMI/arbeit/installer_mhi2/werkzeug/wcp_sum.c"
WZ="$WORK/build/wcp_werkzeug"
if [ "$rc" = 0 ] && [ -f "$QUELLE" ]; then
    mkdir -p "$WZ" && cp "$QUELLE" "$WZ/wcp_sum.c"
    cp "$(dirname "$QUELLE")/nvaac_probe.c" "$(dirname "$QUELLE")/nvaac_daten.h" "$WZ/" 2>/dev/null
    echo "--- Zusatz: wcp_sum fuer QNX ---" | tee -a "$LOG"
    docker run --rm --platform=linux/amd64 -v "$WZ":/w "qnx65-armv7-toolchain:$QNX_TOOLCHAIN_VARIANT" bash -c '
        set -e
        export PATH=/opt/qnx650/host/linux/x86/usr/bin:$PATH
        export QNX_HOST=/opt/qnx650/host/linux/x86 QNX_TARGET=/opt/qnx650/target/qnx6
        arm-unknown-nto-qnx6.5.0eabi-gcc -O2 -Wall -o /w/wcp_sum.qnx /w/wcp_sum.c
        arm-unknown-nto-qnx6.5.0eabi-readelf -d /w/wcp_sum.qnx | grep NEEDED
        if [ -f /w/nvaac_probe.c ]; then arm-unknown-nto-qnx6.5.0eabi-gcc -O2 -Wall -o /w/nvaac_probe.qnx /w/nvaac_probe.c; arm-unknown-nto-qnx6.5.0eabi-readelf -d /w/nvaac_probe.qnx | grep NEEDED; fi' 2>&1 | tee -a "$LOG"
    rc=${PIPESTATUS[0]}
fi
# Zusatz Stufe 2: derselbe Hook noch einmal mit eingeschalteter Empfaenger-Bruecke
# und Profilpfad im fluechtigen Speicher, in einen eigenen Ordner. Der Hauptbau
# (build/wireless) bleibt die gesperrte Fassung.
if [ "$rc" = 0 ]; then
    echo "--- Zusatz: Hook fuer Stufe 2 (Bruecke aktiv) ---" | tee -a "$LOG"
    HOOK_EXTRA_CFLAGS="$HOOK_EXTRA_CFLAGS -DDIO_MHI2_BRIDGE_ACTIVE -DCP210_PROFILE_VOLATILE" \
        OUTDIR_REL=build/wireless_stufe2 bash ./scripts/build_hook.sh 2>&1 | tee -a "$LOG"
    rc=${PIPESTATUS[0]}
fi
# Zusatz Stufe 3: Hook fuer den Betrieb ueber den Smartphone-Dienst - Bruecke an,
# Profil am festen Ort (/mnt/app/root/hooks/airplay210.profile).
if [ "$rc" = 0 ]; then
    echo "--- Zusatz: Hook fuer Stufe 3 (Bruecke aktiv, fester Profilpfad) ---" | tee -a "$LOG"
    HOOK_EXTRA_CFLAGS="$HOOK_EXTRA_CFLAGS -DDIO_MHI2_BRIDGE_ACTIVE" \
        OUTDIR_REL=build/wireless_si bash ./scripts/build_hook.sh 2>&1 | tee -a "$LOG"
    rc=${PIPESTATUS[0]}
fi
echo "Ende, Rückgabewert: $rc" | tee -a "$LOG"
exit "$rc"
