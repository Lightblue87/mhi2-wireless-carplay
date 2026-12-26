# Stationstasten (CarPlay-Apps auf 1–8): Entwurf für MHI2 (MU1438, K3346)

Stand 24.12.2026. Nur Entwurf: übersetzt und verknüpft geprüft, **nicht am Gerät gelaufen**.
Grundlage: luka-dev/mib2q-carplay-rgi, Commit ac6817a (GPL-3.0).

## Inhalt
- `PresetPatchMHI2.java` – Variante von `tools/java/PresetPatch.java`. Setzt dieselben Eingriffe in
  Preset, PresetManager und PresetController, lässt PresetManagerNAR weg (fehlt auf dieser Firmware)
  und prüft die Hashes der MU1438-Klassen (aus lsd.jxe mit jxe2jar 367e99b umgewandelt).
- `src/.../CarPlayPresetHandler.java` – eine Zeile geändert: `getNoEntryStoredPresetPopupData()` ist auf MHI2 private, Aufruf per Reflection.
- `src/.../AppLinksManager.java` – `TMDevice.getUniqueID()` liefert auf MHI2 einen String.
- `*.diff` – Unterschiede zu Lukas Original.

## Geprüft
1. PresetPatchMHI2 läuft auf `MU1438-base.jar` durch; alle erwarteten Eingriffsstellen wurden gefunden (Zählungen wie im Original).
2. Lokale Variablen an den Eingriffsstellen (handleExecution, sendDefinitionRequest: Variable 4) stimmen mit MU1316 überein (javap).
3. Die zwei Quelldateien übersetzen gegen MU1438 (Ziel Java 1.4).
4. Linkage: 8 eigene + 3 geänderte Klassen, 454 Verweise, 0 nicht auflösbar (tools/java_linkage.py).

## Nicht erledigt
- Die Dateien hängen an Lukas übrigem Code (CarPlayApp, CarplayBus, ConsoleKeyCarPlay, Log). Der ist für MHI2 noch nicht portiert; für Prüfschritt 3/4 wurden dessen gegen MU1316 gebaute Klassen verwendet.
- Der native Teil (hook/applinks, App-Liste und Icons vom iPhone) muss für QNX 6.5 gebaut werden.
- Verhalten ungeprüft: Speichern, Icons, Zusammenspiel mit Radio-Stationstasten.
