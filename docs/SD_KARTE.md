# Start hier: Dateien auf die SD-Karte kopieren und CarPlay benutzen

Für **Audi MMI MHI2, Firmware MHI2_ER_AUG22_K3346, MU1438**. Andere Firmwarestände werden von diesem Paket nicht unterstützt. Die Firmware steht im MMI unter Versionsinformationen. MHI2Q ist ein anderes System.

## 1. Was du brauchst

- Eine beschreibbare FAT32-SD-Karte mit eingerichteter **M.I.B.**-Umgebung; die Karte kommt in **SD1**. Die verwendeten Menüpfade setzen SD1 voraus.
- CarPlay per Kabel muss vor dem Einbau am MMI funktionieren.
- M.I.B. muss im grünen Menü des MMI bereits funktionieren. Diese CarPlay-Ergänzung ersetzt weder M.I.B. noch dessen Einrichtung.
- Die vollständige CarPlay-Ergänzung für diese Firmware. Sie kann bereits auf der M.I.B.-Karte liegen. Für eine M.I.B.-Grundkarte brauchst du ein geprüftes ZIP oder den entsprechenden entpackten Ordner aus `tools/sd_paket.py`.
- Ein per Bluetooth mit dem MMI gekoppeltes iPhone; WLAN, Bluetooth und Siri sind an. Im MMI ist der WLAN-Hotspot eingeschaltet. Das iPhone darf nicht gleichzeitig mit einem anderen drahtlosen CarPlay-Gerät verbunden sein.
- Eine Sicherung der vorhandenen SD-Karte und der unveränderten MMI-Dateien. Die Einbauskripte legen zusätzlich Sicherungen auf Karte und Gerät an; diese müssen für den Rückweg erhalten bleiben.

**GitHub → Code → Download ZIP ist der Quellcode, kein vollständiges Installationspaket.** Darin fehlen unter anderem die gebauten Programme und die Dateien der originalen Firmware. Fehlen diese Dateien, erst [das vollständige Paket vorbereiten](PAKET_ERSTELLEN.md). Keine Prüfsummen entfernen, keine leeren Ersatzdateien einsetzen.

Mit einem fertigen Paket braucht der Benutzer weder QNX, Docker, Java noch Python auf dem MMI. Python 3 wird nur für die optionale Kartenprüfung am Rechner und zum Erstellen eines Pakets gebraucht.

### Bereits vorbereitete M.I.B.-Karte

Eine Karte, auf die die vollständige CarPlay-Ergänzung schon kopiert wurde, kannst du direkt verwenden. Das M.I.B.-Grundarchiv liefert unter anderem `start`, `mod/custom.sh` und die Launcher. Die CarPlay-Ergänzung liefert `mod/wcp/` mit den vorbereiteten Programmen, Bibliotheken und JARs sowie die Menüseite `carplay_drahtlos_karte`.

1. Prüfe, dass `mod/wcp/btstack.neu`, `mod/wcp/smartphone_integrator.wcp`, `mod/wcp/stufe3b/hooks/libcarplay_hook.so` und der Ordner `mod/wcp/stufe5/zusatz/jars/` vorhanden sind. Das sind Erkennungsmerkmale. Für die Vollständigkeit gilt die [Dateiliste](DATEIEN_SD.md).
2. Liegt `CARPLAY-SHA256SUMS.txt` auf der Karte, führe die Kartenprüfung aus Abschnitt 3 aus. Prüfe vor dem Start außerdem, ob alte Aufgabenmarkierungen unter `mod/wcp/` liegen.
3. Stecke die Karte in SD1 und geh direkt zu [Einbau und Menü](#4-am-mmi-einbauen). Läuft CarPlay bereits am MMI, nutze den Status oder die Anleitung zur Aktualisierung.

Für diesen Weg sind weder ein ZIP noch QNX oder Docker erforderlich.

## 2. Das fertige Paket erkennen

Der Paketordner enthält:

```text
CarPlay-SD-Ergaenzung.zip         zum Entpacken auf eine vorhandene M.I.B.-Karte
CarPlay-SD-Ergaenzung.zip.sha256  Prüfsumme des ZIPs
SD-Karte/                       derselbe Inhalt bereits entpackt
paket-inhalt.json               Liste aller Paketdateien, Größen und SHA-256
```

Das ZIP enthält direkt `mod/`, `esd/`, `CARPLAY-START-HIER.md` und `CARPLAY-SHA256SUMS.txt` sowie `CarPlay-Hilfe/` mit der Offline-Anleitung. Es darf kein zusätzlicher Ordner wie `mhi2-wireless-carplay-main` dazwischenliegen.

Die beiden `Launcher-*.esd` werden aus der eigenen M.I.B.-Karte abgeleitet. Ein für eine andere M.I.B.-Fassung gepacktes ZIP nicht ungeprüft zum Ersetzen dieser Dateien verwenden.

Wenn das vollständige ZIP für eine andere M.I.B.-Karte vorbereitet wurde, kannst du die Menüdateien mit Python 3 für deine Karte neu erstellen. [Fertiges ZIP anpassen](PAKET_ERSTELLEN.md#fertiges-zip-ohne-qnx-an-eine-andere-karte-anpassen)

## 3. Auf die Karte kopieren

1. Die bisherige SD-Karte vollständig an einen sicheren Ort kopieren. Die Karte **nicht formatieren** und die vorhandene M.I.B.-Installation nicht löschen.
2. `CarPlay-SD-Ergaenzung.zip` am Rechner entpacken. Alternativ den fertigen Ordner `SD-Karte` öffnen.
3. **Den Inhalt**, also `mod`, `esd` und die zwei `CARPLAY-*`-Dateien, auf die oberste Ebene der M.I.B.-SD-Karte kopieren.
4. Ordner **zusammenführen**. Bestehende Ordner nicht als Ganzes ersetzen: Die übrigen M.I.B.-Dateien und Sicherungen müssen bleiben. Nur die gleichnamigen Dateien dieser CarPlay-Ergänzung werden nach der Sicherung aktualisiert.
5. Unter `mod/wcp/` dürfen keine alten aktiven Aufgaben liegen. Vorhandene Dateien ohne Endung wie `STUFE_5_EINBAU`, `STUFE_3B_RUECKWEG`, `KERNKOPIE` oder `ABSTURZINFO` am Rechner außerhalb der Karte aufbewahren. `.erledigt`-Dateien sind keine aktiven Aufgaben. Das neu erstellte Paket setzt selbst keine Markierung.
6. Nach Möglichkeit die Dateien am Rechner prüfen:

   ```sh
   python3 tools/sd_paket.py kartenpruefung --karte "/Pfad/zur/SD-Karte"
   ```

   Der Befehl stammt aus dem Quellcode-Repository. Auf macOS ist der Kartenpfad ein Ordner unter `/Volumes`, unter Windows beispielsweise `E:/`. Erwartete Meldung: `OK: ... Paketdateien auf der Karte stimmen.`
7. Die Karte am Rechner sicher auswerfen. Den mechanischen Schreibschutz der SD-Karte offen lassen: Die Skripte müssen Sicherungen und Protokolle speichern können.

### So muss die Karte danach aussehen

```text
SD-Karte/
├── start, metainfo2.txt, Launcher/, apps/, config/, ...  vorhandenes M.I.B.
├── CARPLAY-START-HIER.md
├── CARPLAY-SHA256SUMS.txt
├── CarPlay-Hilfe/                Anleitung und Dateiliste auch ohne Internet
├── esd/
│   ├── Launcher-sda0.esd
│   ├── Launcher-MHIG-sda0.esd
│   └── scripts/wcp_*.sh
└── mod/
    ├── custom.sh
    ├── command.sh
    └── wcp/
        ├── grund.sh, status.sh, stufe1b.sh, stufe3a.sh, stufe4.sh, ...
        ├── stock.lst, stufe1a.lst, stufe3.lst, wcp_sum
        ├── btstack.neu, btstack.stock
        ├── si_startup, libsi_adapter.so
        ├── smartphone_integrator.stock, smartphone_integrator.wcp
        ├── stufe3b/  vollständiges Paket samt hooks/ und Prüfliste
        └── stufe5/   vollständiges Paket samt zusatz/, Jars und Zeichnern
```

Die vollständige Zuordnung steht in [DATEIEN_SD.md](DATEIEN_SD.md). Das Paket-Prüfwerkzeug kontrolliert Größen und SHA-256 der Nutzdateien, einschließlich der Übereinstimmung des CarPlay-Moduls zwischen Stufe 3b und 5.

## 4. Am MMI einbauen

Nur im Stand einrichten. Während eines Skriptlaufs die Karte stecken lassen, keine Taste „Zurück“ drücken und die Stromversorgung nicht unterbrechen. Den Hinweis „Fahrbereitschaft herstellen“ vor dem Start wegdrücken.

1. SD-Karte in **SD1** stecken, MMI vollständig hochfahren lassen und das grüne Menü öffnen.
2. **M.I.B. → `carplay_drahtlos_karte` → „WIRELESS CARPLAY einbauen – naechster Schritt“** wählen.
3. Ausgabe lesen. Bei `ABBRUCH`, einer unpassenden Prüfsumme oder einer Fehlermeldung **nicht fortfahren**. Die abschließende Anzeige `FERTIG` des Menü-Starters allein bestätigt keinen erfolgreichen Einbau.
4. Nach einem erfolgreichen Schritt das MMI neu starten und denselben Eintrag erneut wählen. Die Reihenfolge wird erkannt:

   | Schritt | Änderung |
   | --- | --- |
   | 1 | Bluetooth-Programm für die CarPlay-Ankündigung |
   | 2 | Starter des Smartphone-Dienstes mit gesichertem Original |
   | 3 | CarPlay-Modul und Startkette |
   | 4 | Dauerbetrieb einschalten |

5. Wiederholen, bis `VOLLSTAENDIG` erscheint.
6. **„Zusaetze einbauen oder aktualisieren“** wählen, die Ausgabe prüfen und das MMI neu starten.
7. Die CarPlay-Frage im MMI einmal bestätigen. Danach das grüne Menü ganz verlassen und neu öffnen. Die Seite **`carplay_drahtlos`** auf der ersten Menüebene dient zur Auswahl der Zusätze, zum Status und zur Bildgröße.

Bleibt die Oberfläche schwarz, das MMI erneut starten; der vorhandene Startschutz fällt nach den dokumentierten Fehlstartgrenzen auf die originale Oberfläche zurück. Keine weiteren Einbauschritte versuchen, solange der Zustand unklar ist. Details und Grenzen des Startschutzes: [Anleitung, Hilfe](Anleitung.md#7-status-protokoll-und-hilfe).

Fehlt die Kartenseite, zuerst prüfen, ob `esd/scripts/wcp_*.sh` und die beiden vorbereiteten Launcher-Dateien wirklich auf der Karte liegen. Der alternative Weg über Markierungsdateien steht im [Anhang der Anleitung](Anleitung.md#10-anhang-bedienung-über-markierungsdateien).

## 5. Benutzen, einstellen und aktualisieren

- **Verbinden:** Hotspot an, iPhone in Reichweite. Direkt nach dem Hochfahren kann die Verbindung über eine halbe Minute dauern. Andernfalls das iPhone in der Smartphone-Geräteverwaltung des MMI antippen.
- **Ton:** Die Quelle muss „Apple CarPlay“ sein; „Bluetooth“ allein bedeutet noch keine CarPlay-Sitzung.
- **Zusätze wählen:** Auf `carplay_drahtlos` Teile an- oder abwählen, Meldung `GESPEICHERT` abwarten, MMI neu starten. Die Haken stimmen nach erneutem Öffnen des grünen Menüs.
- **Originalbildschirm:** Breitbild ausgeschaltet lassen. Für einen passenden Nachrüstbildschirm ist **1280 × 480** die am Gerät bestätigte Einstellung. 1536 und 1920 sind nicht am Gerät bestätigt.
- **Tasten 1–8:** `mod/wcp/stufe5/tasten.conf` auf der Karte ändern, dann „Tastenbelegung 1-8 von der Karte uebernehmen“ wählen.
- **Aktualisieren:** Vorhandene Karte sichern, ein neu geprüftes Paket auf dieselbe Weise zusammenführen, „Zusaetze einbauen oder aktualisieren“ wählen und MMI neu starten. Sicherungen aus vorherigen Läufen nicht durch eine leere Karte ersetzen.

Bedienung von Touch-Fläche, Lenkradrad, Karte, HUD und Stationstasten: [Anleitung](Anleitung.md).

## 6. Prüfen, Protokoll und Rückweg

Nach dem Neustart zwei Minuten warten, dann auf `carplay_drahtlos` **STATUS anzeigen** wählen. Direkt nach einem Einbau kann zunächst ein nötiger Neustart angezeigt werden.

Bei einem Fehler vor dem nächsten Neustart **PROTOKOLL erstellen** wählen, SD-Karte oder USB-Stick eingesteckt lassen. Das Protokoll liegt in `CarPlay_Protokolle/`. Ohne Datenträger bleibt eine Kopie zunächst auf dem MMI. Die Filter ersetzen keine Durchsicht vor dem Weitergeben.

- **Nur ausschalten:** Hauptschalter auf `carplay_drahtlos` abwählen, MMI neu starten.
- **Nur Zusätze entfernen:** Auf der Kartenseite „Nur die Zusaetze entfernen“, anschließend Neustart.
- **Vollständig entfernen:** Auf der Kartenseite „WIRELESS CARPLAY komplett entfernen – naechster Schritt“ wählen und nach jedem Schritt neu starten, bis `VOLLSTAENDIG` erscheint. Reihenfolge: Zusätze → Original-Smartphone-Dienst → Startkette → Original-Bluetooth-Programm.

Die Einzelschritte des Rückwegs sind am Rechner geprüft; der vollständige Ausbau über die Menükette ist noch nicht am Fahrzeug bestätigt.

## 7. Was nicht in ein veröffentlichtes Paket gehört

SD-Karte, fertiges Privatpaket, `backup/`, `inventory_*`, Geräteprotokolle, `sicherung_geraet*`, Kopplungen und Zugangsdaten nicht auf GitHub hochladen. Für öffentliche Berichte keine FIN, Kennzeichen, Namen, E-Mail-Adressen, Gerätekennungen, Netznamen, Passwörter oder Bilder mit solchen Angaben verwenden. Die Kompatibilitätsangaben oben bezeichnen eine Firmwarefamilie, kein einzelnes Fahrzeug.
