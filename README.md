# Wireless CarPlay im originalen Audi MMI (MHI2, K3346)

Kabelloses CarPlay im Werks-MMI eines Audi S4 B9 (Firmware MHI2_ER_AUG22_K3346, MU1438), ohne Adapter.
Grundlage ist [luka-dev/mib2q-carplay-rgi](https://github.com/luka-dev/mib2q-carplay-rgi) (für MHI2Q);
dieses Repo enthält die Anpassungen für das ältere MHI2.

> **Privates Projekt für ein einzelnes Fahrzeug.** Eingriffe ins Steuergerät können es unbrauchbar machen.
> Keine Gewähr, keine Freigabe für andere Firmware-Stände.

**Benutzen:** [docs/Anleitung.md](docs/Anleitung.md) · **Technik:** [docs/Funktionsweise.md](docs/Funktionsweise.md)

## Stand 26.12.2026

| Teil | Stand |
| --- | --- |
| Bild, Musik, Navi-Ansagen, Siri, Quellenwechsel (drahtlos) | am Auto bestätigt |
| Selbststart ohne SD-Karte (Stufe 4) | eingebaut, startete nicht zuverlässig. Korrektur mit Stufe 5 eingebaut, noch nicht bestätigt |
| CarPlay-Karte im Virtual Cockpit, Abbiegehinweise im VC und HUD, Album-Cover, Tasten 1–8 (Stufe 5) | am Auto bestätigt |
| Zeiger über die Touch-Fläche (Stufe 5) | am Auto bestätigt, auch Zwei-Finger-Gesten |
| Zoom mit dem Lenkradrädchen (Stufe 5) | am Auto bestätigt; Korrektur für den Sprung zum Audi-Navi noch nicht am Auto |
| Längere Wartezeit und bleibende Zustimmung (Stufe 5) | am Auto bestätigt, bisher ein Start |
| Teile einzeln wählbar (Seite im grünen Menü) | am Rechner geprüft, noch nicht am Auto |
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

Danach wie in `docs/BAUANLEITUNG_MHI2.md`. Nötig ist eine eigene QNX-6.5-Lizenz samt Toolchain.

## Was absichtlich fehlt

Das Repo ist allein nicht lauffähig. Nicht enthalten sind:

- Programme, Startskripte und Konfigurationen von Audi/Harman, auch in geänderter Form
  (`btstack`, `smartphone_integrator`, `dio_manager`, `lsd.sh`, …; von `lsd.sh` nur die eigene Änderung als Patch)
- Programme und Jars aus [top11r/mhi2-aug22-carplay](https://github.com/top11r/mhi2-aug22-carplay), die Stufe 5 mitbenutzt.
  Deren Lizenz erlaubt die Weitergabe nur vollständig und unverändert.
- gebaute Binärdateien, QNX-Dateien, MFi-Schlüssel
- Sicherungen, Geräteprotokolle und persönliche Daten

Die Prüflisten (`*.lst`) nennen Größe und SHA-256 der fehlenden Dateien.

## Lizenz

GPL-3.0 (siehe `LICENSE`), wie die Vorlage von LuKa (@LuKa_dev). Vor einer Veröffentlichung müssen die Abschnitte
geprüft werden, die auf der Untersuchung fremder Programme beruhen.
