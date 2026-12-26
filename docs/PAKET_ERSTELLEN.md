# Ein vollständiges SD-Paket vorbereiten

Dieser Abschnitt ist für den Ersteller eines Installationspakets. Benutzer eines fertigen Pakets beginnen bei [SD_KARTE.md](SD_KARTE.md).

Liegt die vollständige CarPlay-Ergänzung bereits auf der M.I.B.-Karte, entfällt die Paketerstellung. [Vorbereitete Karte direkt verwenden](SD_KARTE.md#bereits-vorbereitete-mib-karte)

## Eingaben

1. Ein zusammengehöriger Stand dieses Repositorys.
2. Ein **vollständiger vorbereiteter Installer-Ordner** im Aufbau `installer/`: Skripte aus diesem Repository plus passende gebaute Programme, Jars, Originaldateien und vorbereitete Konfigurationen. Der reine GitHub-Download enthält diese Nutzdateien nicht vollständig.
3. Die vorhandene M.I.B.-SD-Karte mit `esd/Launcher-sda0.esd` und `esd/Launcher-MHIG-sda0.esd`. Die Dateien werden nur gelesen. Der CarPlay-Menüblock wird im neuen Paket eingefügt bzw. genau einmal aktualisiert; die übrigen Seiten bleiben erhalten.
4. Python 3 am Rechner. Der Paketbau führt keine QNX-Dateien aus und lädt nichts herunter.

Die Dateinamen und Zielpfade stehen in [DATEIEN_SD.md](DATEIEN_SD.md). Originaldateien müssen aus einer eigenen passenden Firmware-/Gerätesicherung stammen. Gebaute Dateien und Jars müssen zu den eingecheckten Prüflisten passen. Gleichnamige Dateien anderer Versionen sind keine Ersatzquelle.

Bei einem neuen Entwicklungsstand werden die Prüflisten im vollständigen Arbeitsordner bewusst neu erzeugt und geprüft. `sd_paket.py` **ändert keine Prüfliste**, baut keine fehlende Datei und akzeptiert keine abweichende Datei.

## 1. Vollständigkeit prüfen

```sh
python3 tools/sd_paket.py pruefen \
  --installer "/Pfad/zum/vollstaendigen/installer" \
  --karte "/Pfad/zur/MIB-Karte"
```

Eine erfolgreiche Prüfung nennt die Zahl der Paketdateien. Bei fehlenden oder abweichenden Dateien erscheint eine Liste mit Quell- und Zielpfad; es wird kein Paket erstellt. Dass der reine Quellcode-Download hier scheitert, ist zu erwarten, solange die Nutzdateien nicht ergänzt sind.

## 2. Neues Paket bauen

Der Zielordner darf noch nicht existieren. Er muss außerhalb von Installer und SD-Karte liegen; vorhandene Dateien werden nicht überschrieben.

```sh
python3 tools/sd_paket.py bauen \
  --installer "/Pfad/zum/vollstaendigen/installer" \
  --karte "/Pfad/zur/MIB-Karte" \
  --ziel "/Pfad/zur/Ausgabe/CarPlay-SD-Paket"
```

Ausgabe: `CarPlay-SD-Ergaenzung.zip`, ZIP-Prüfsumme, identischer entpackter Ordner `SD-Karte/` und `paket-inhalt.json`. Die Pfade im ZIP beginnen direkt mit `mod/` und `esd/`; es gibt keinen zusätzlichen Projektordner.

Kopiert wird ausschließlich die explizite Nutzdateiliste für Einbau, Alltag, Diagnose und Rückweg. Keine Arbeitsverzeichnisse, alten Teststufen, Markierungsdateien, Geräteprotokolle, Kopplungen oder Sicherungsordner. Die Standard-Dateien `tasten.conf` und `breitbild.conf` werden mitgeliefert; es werden keine Einstellungen aus dem MMI ausgelesen.

## 3. Ausgabe und kopierte Karte prüfen

```sh
python3 tools/sd_paket.py kartenpruefung \
  --karte "/Pfad/zur/Ausgabe/CarPlay-SD-Paket/SD-Karte"
```

Nach dem Kopieren denselben Befehl mit dem echten Kartenpfad ausführen. Die Prüfung kontrolliert die Paketdateien, nicht die gesamte M.I.B.-Installation, die Firmware des angeschlossenen MMI oder eine erfolgreiche Ausführung am Gerät.

Die erzeugte SD-Ergänzung enthält lokale Originaldateien und ist für die eigene Karte gedacht. Sie wird **nicht automatisch veröffentlicht**. Für GitHub nur eigene geeignete Quelltexte, die Anleitung und dieses Prüfwerkzeug verwenden; keine vollständige Karte oder personenbezogene Daten hochladen.

## Fertiges ZIP ohne QNX an eine andere Karte anpassen

Du brauchst ein vollständiges `CarPlay-SD-Ergaenzung.zip` aus einer vertrauenswürdigen Quelle, dessen separat erhaltene SHA-256-Prüfsumme, eine eingerichtete M.I.B.-SD-Karte und Python 3 am Rechner. Der Repository-Stand muss zum Paket passen. Die GitHub-Quellen allein stellen das ZIP nicht bereit.

```sh
python3 tools/sd_paket.py anpassen \
  --paket "/Pfad/CarPlay-SD-Ergaenzung.zip" \
  --sha256 "<64-stellige Prüfsumme des ZIPs>" \
  --karte "/Pfad/zur/MIB-Karte" \
  --ziel "/Pfad/zur/Ausgabe/CarPlay-SD-Paket"
```

Der Befehl überprüft das ZIP und übernimmt die vorhandenen Installationsdateien. Er erzeugt die beiden Launcher für die angegebene Karte sowie Offline-Hilfe und neue Prüfsummen. Der Zielordner muss neu sein. Danach den Inhalt von `SD-Karte/` wie in der [Kopieranleitung](SD_KARTE.md) zusammenführen. QNX und Docker werden bei diesem Ablauf nicht gebraucht.

## Quellcode bauen

Die MHI2-Anpassungen liegen in `patches/0001-mhi2-k3346.patch` gegen den in der README genannten Upstream-Commit. Die aktuellen projektspezifischen Bauaufrufe liegen in `tools/bauen_mhi2.sh` und `java/hmi_zusatz/`. Dafür sind die separat eingerichtete QNX-ARMv7-Toolchain und eigene passende Firmwaredateien erforderlich. Der historische Entwurf in `BAUANLEITUNG_MHI2.md` dokumentiert frühere Analysestände und ist keine aktuelle Endbenutzeranleitung.

Ein erfolgreicher Paketbau belegt Dateivollständigkeit und Konsistenz. Er ersetzt weder die Laufzeitprüfung neuer Binärdateien noch einen Geräteeinbau mit geprüftem Rückweg.
