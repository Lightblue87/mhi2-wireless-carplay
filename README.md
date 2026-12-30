# Wireless CarPlay im originalen Audi MMI (MHI2, K3346)

Kabelloses CarPlay im originalen Audi MMI MHI2 mit Firmware **MHI2_ER_AUG22_K3346 (MU1438)**, ohne externen CarPlay-Adapter.
Grundlage ist [luka-dev/mib2q-carplay-rgi](https://github.com/luka-dev/mib2q-carplay-rgi) (für MHI2Q);
dieses Repo enthält die Anpassungen für das ältere MHI2.

> **Entwicklungsprojekt für den angegebenen Firmwarestand.** Eingriffe ins Steuergerät können es unbrauchbar machen.
> Keine Gewähr, keine Freigabe für andere Firmware-Stände.

## Auf die SD-Karte kopieren und benutzen

**[Hier anfangen: SD-Karte vorbereiten, einbauen und benutzen](docs/SD_KARTE.md)**

**M.I.B.-Karte mit fertiger CarPlay-Ergänzung:** Wenn die Dateien unter `mod/wcp/` vollständig sind und die Kartenseite `carplay_drahtlos_karte` vorhanden ist, kannst du die Karte direkt verwenden. Dafür brauchst du weder ein zusätzliches ZIP noch QNX. [Vorbereitete Karte prüfen](docs/SD_KARTE.md#bereits-vorbereitete-mib-karte)

**M.I.B.-Grundkarte:** Das M.I.B.-Grundarchiv liefert die Menüumgebung, den Starter und die Launcher. Ergänze für dieses Projekt die CarPlay-Dateien wie folgt.

1. Passende Firmware prüfen; M.I.B. muss im grünen Menü bereits funktionieren.
2. Ein vollständiges, geprüftes `CarPlay-SD-Ergaenzung.zip` verwenden. **GitHub „Download ZIP“ enthält den Quellcode und ist allein nicht installationsfähig.**
3. Die Ordner `mod/` und `esd/` aus dem fertigen Paket auf der obersten Ebene einer beschreibbaren FAT32-M.I.B.-Karte zusammenführen. Vorher sichern; die übrigen M.I.B.-Dateien und Sicherungen behalten.
4. Karte in **SD1**, grünes Menü → **M.I.B. → carplay_drahtlos_karte**. „WIRELESS CARPLAY einbauen – naechster Schritt“ wählen, nach jedem erfolgreichen Schritt neu starten, bis „VOLLSTAENDIG“ erscheint. Danach die Zusätze einbauen und erneut starten.

Wer bereits ein vollständiges ZIP aus einer vertrauenswürdigen Quelle hat, kann es mit `sd_paket.py anpassen` ohne QNX für die eigene M.I.B.-Karte vorbereiten. [Fertiges Paket anpassen](docs/PAKET_ERSTELLEN.md#fertiges-zip-ohne-qnx-an-eine-andere-karte-anpassen)

Wer nur den Quellcode hat: [Paket erstellen und fehlende Dateien prüfen](docs/PAKET_ERSTELLEN.md). [Dateien und ihre Zielpfade](docs/DATEIEN_SD.md).

**Bedienung:** [Anleitung](docs/Anleitung.md) · **Technik:** [Funktionsweise](docs/Funktionsweise.md)

Das Paket ergänzt eine bestehende M.I.B.-Karte; es richtet M.I.B. selbst nicht ein. Für den Gerätebetrieb wird keine Entwicklungsumgebung auf dem MMI benötigt.

## Stand 26.12.2026

| Teil | Stand |
| --- | --- |
| Bild, Musik, Navi-Ansagen, Siri, Quellenwechsel (drahtlos) | am Auto bestätigt |
| Selbststart ohne SD-Karte (Stufe 4) | am Auto bestätigt: startet mit der Korrektur aus Stufe 5 zuverlässig |
| CarPlay-Karte im Virtual Cockpit, Album-Cover, Tasten 1–8 (Stufe 5) | am Auto bestätigt |
| Abbiegehinweise im VC und HUD (Stufe 5) | am Auto bestätigt, aber unzuverlässig; Korrektur noch nicht am Auto |
| Zeiger über die Touch-Fläche (Stufe 5) | am Auto bestätigt, auch Zwei-Finger-Gesten |
| Zoom mit dem Lenkradrädchen (Stufe 5) | am Auto bestätigt, mit der Korrektur zuverlässig |
| Längere Wartezeit und bleibende Zustimmung (Stufe 5) | am Auto bestätigt |
| Teile einzeln wählbar (Seite im grünen Menü) | Seite am Auto benutzt (Breitbild gewählt); Abwählen einzelner Teile nur am Rechner geprüft |
| Breitbild für Nachrüst-Bildschirm 1920×720, abschaltbar | am Auto bestätigt: richtige Proportionen, eine App-Spalte mehr |

## Inhalt

| Ordner | Inhalt |
| --- | --- |
| `patches/` | alle Änderungen gegen Lukas Commit `ac6817a38d68e34a8e8d38f08e84f2a08644af89` |
| `installer/` | Skripte für M.I.B. („Run Custom Script“), Einbau und Rückweg je Stufe, Startschutz, Prüflisten |
| `java/` | Zusätze für die Audi-Oberfläche (Stationstasten, Wartezeiten) |
| `tools/`, `tests/` | Analyse- und Prüfwerkzeuge |
| `docs/` | Anleitung, Funktionsweise, Erkenntnisse, Bauanleitung, Testprotokoll, Konzepte |

Der Verlauf aller Tests steht in `docs/Installer_und_Testprotokoll.md` (neueste Abschnitte unten).
Ältere Abschnitte in `docs/` können überholt sein.

## Bauen

```sh
git clone https://github.com/luka-dev/mib2q-carplay-rgi port_mhi2
cd port_mhi2
git checkout ac6817a38d68e34a8e8d38f08e84f2a08644af89
git apply ../patches/0001-mhi2-k3346.patch
```

Die aktuellen Bauaufrufe stehen in `tools/bauen_mhi2.sh` und `java/hmi_zusatz/`; benötigt werden eine separat eingerichtete QNX-6.5-ARMv7-Toolchain und eigene passende Firmwaredateien. Der ältere Text `docs/BAUANLEITUNG_MHI2.md` ist als historischer Entwurf gekennzeichnet. Für das Zusammenstellen eines SD-Pakets: [PAKET_ERSTELLEN.md](docs/PAKET_ERSTELLEN.md).

## GitHub-Download und fertiges SD-Paket

GitHub liefert Quellcode, Installationsskripte, Vorlagen und Prüflisten. Für die SD-Karte müssen außerdem die passenden gebauten Programme und Bibliotheken, die JARs und Zeichenprogramme für Stufe 5 sowie benötigte Dateien aus der eigenen Audi/Harman-Firmware ergänzt werden. Dazu gehören die vorgesehenen Fassungen von `btstack`, `smartphone_integrator` und `lsd.sh` sowie die passende SI-Konfiguration. Der vorhandene `dio_manager` bleibt auf dem MMI und muss nicht auf die SD-Karte kopiert werden.

Das **lokal erstellte `CarPlay-SD-Ergaenzung.zip`** enthält die geprüften Installationsdateien und die Menüdateien für die jeweilige M.I.B.-Karte. Wenn das Paket bereits vollständig vorliegt, kannst du seinen Inhalt nach der SD-Karten-Anleitung auf eine bestehende M.I.B.-Karte kopieren. Für diesen Schritt brauchst du keine QNX-Entwicklungsumgebung. [SD-Karten-Anleitung](docs/SD_KARTE.md)

Wer mit dem GitHub-Download beginnt, kann die benötigten Dateien und ihre Zielpfade nachschlagen. Das Paketwerkzeug prüft die in den `*.lst` erfassten Dateien anhand von Größe und SHA-256 und meldet fehlende oder abweichende Dateien. [Dateiliste](docs/DATEIEN_SD.md) · [Paket erstellen](docs/PAKET_ERSTELLEN.md)

QNX-SDK, MFi-Schlüssel, Gerätesicherungen, Protokolle und persönliche Daten gehören nicht in den GitHub-Download. Das vollständige SD-Paket wird lokal erstellt.

## Lizenz

GPL-3.0 (siehe `LICENSE`), wie die Vorlage von LuKa (@LuKa_dev). Vor einer Veröffentlichung müssen die Abschnitte
geprüft werden, die auf der Untersuchung fremder Programme beruhen.

## Persönliche Daten

Auf GitHub keine vollständigen SD-Karten, Originaldateien aus Gerätesicherungen, FIN, Kennzeichen, Zugangsdaten, Kopplungen, Gerätekennungen oder ungeprüften Protokolle hochladen. Das Paketwerkzeug arbeitet lokal und veröffentlicht nichts. Kompatibilitätsangaben beziehen sich auf die Firmware, nicht auf ein einzelnes Fahrzeug.
