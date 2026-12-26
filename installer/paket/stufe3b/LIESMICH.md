# Stufe 3b – Startkette und CarPlay-Modul

Dieser Ordner ist ein Teil des vollständigen SD-Pakets für MHI2_ER_AUG22_K3346 (MU1438). Die frühere Bezeichnung als reines Prüfstandspaket und der Verweis auf eine lokale Bericht.md sind überholt. Der aktuelle Stand steht in der README des Projekts.

Auf der SD-Karte gehört der vollständige Inhalt nach `mod/wcp/stufe3b/`. Die Skripte werden über M.I.B. mit dem Starter `mod/custom.sh` aufgerufen. Keine einzelne Datei direkt am MMI starten und keine Prüfliste verändern, um fehlende Dateien zu umgehen.

Der Quellcode-Download enthält die gebauten Programme und Original-Konfigurationen nicht vollständig. `tools/sd_paket.py` prüft den ergänzten Installer und erzeugt die korrekte Kartenstruktur.

Anleitungen im Repository: `docs/SD_KARTE.md`, `docs/PAKET_ERSTELLEN.md` und `docs/Anleitung.md`.
