#!/bin/bash
# Gleicht den Repo-Ordner repos/mhi2-wireless-carplay mit dem Projekt ab. Nur Quelltext, Skripte und Texte:
# keine Programme, Audi-Dateien, Sicherungen oder Geraeteprotokolle. Aufruf: repo_abgleich.sh <Projektordner>
# Der Patch gegen Lukas Quellcode wird gesondert erzeugt und hier nicht angefasst.
set -eu
cd "${1:?Projektordner}"; W=repos/mhi2-wireless-carplay; I=arbeit/installer_mhi2
(cd "$I" && find . -type f) | grep -vE '/\._|DS_Store|__pycache__|\.bak$|\.tmp$|\.tgz$|\.original\.json|stufe3b\.json|dio_manager\.json|lsd\.sh\.(stock|wcp)|CODEX|SHA256SUMS|payload\.json|\.alt1$|^\./LIESMICH\.md$' | while IFS= read -r f; do
    case "$(file -b "$I/$f")" in *ELF*|*archive*|*Zip*|data|*PNG*) continue ;; esac
    [ "$(stat -c%s "$I/$f")" -lt 200000 ] || continue
    mkdir -p "$W/installer/$(dirname "$f")"; cp "$I/$f" "$W/installer/$f"
done
diff -U0 "$I/paket/stufe5/lsd.sh.stock" "$I/paket/stufe5/lsd.sh.wcp" | sed '1s#.*#--- lsd.sh.stock#;2s#.*#+++ lsd.sh.wcp#' > "$W/installer/paket/stufe5/lsd.sh.patch" || true
sed -e 's/10\.173\.189\.1/<MMI-Adresse>/g' -e 's#(../../repos/mhi2-wireless-carplay/docs/#(#g' "$I/LIESMICH.md" > "$W/docs/Installer_und_Testprotokoll.md"
(cd arbeit/java/hmi_zusatz && find . -type f \( -name '*.java' -o -name '*.py' -o -name '*.sh' -o -name LICENSE \) ! -name '._*') | while IFS= read -r f; do mkdir -p "$W/java/hmi_zusatz/$(dirname "$f")"; cp "arbeit/java/hmi_zusatz/$f" "$W/java/hmi_zusatz/$f"; done
cp tools/repo_abgleich.sh "$W/tools/"
cp arbeit/repo_texte/README.md "$W/README.md"
for doc in Anleitung.md Funktionsweise.md SD_KARTE.md PAKET_ERSTELLEN.md DATEIEN_SD.md; do
    cp "arbeit/repo_texte/$doc" "$W/docs/"
done
echo "--- Suche nach Daten, die nicht hinein duerfen (Beispieladresse AA:BB:... ist erlaubt)"
grep -rnIE '\b([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}\b|\b(WAU|WUA)[A-Z0-9]{14}\b|BEGIN [A-Z ]*PRIVATE|\b(10|172|192)\.[0-9]+\.[0-9]+\.[0-9]+\b' "$W" --exclude-dir=.git | grep -v 'AA:BB:CC:DD:EE:FF' || echo nichts
find "$W" -type f ! -path '*/.git/*' | while IFS= read -r f; do case "$(file -b "$f")" in *ELF*|*Zip*|*archive*) echo "PROGRAMM: $f" ;; esac; done
