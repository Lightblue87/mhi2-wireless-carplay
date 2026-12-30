# Anleitung: Wireless CarPlay im Audi MMI (MHI2, K3346)

Stand 26.12.2026. Gilt nur für das MMI mit Firmware **MHI2_ER_AUG22_K3346** (MU1438), für das dieses Projekt gebaut wurde.
Was am Auto bestätigt ist und was nicht, steht in Abschnitt 9.

## Vor dem ersten Einbau: die Karte vorbereiten

Die vollständige Anleitung zum Kopieren, zur Ordnerstruktur und zur Kartenprüfung steht in **[SD_KARTE.md](SD_KARTE.md)**. Erst danach mit Abschnitt 3 fortfahren. Der GitHub-Quellcode-Download enthält kein vollständiges SD-Installationspaket. Fehlende Programme, Jars und Originaldateien müssen vorab ergänzt und geprüft werden; dazu [PAKET_ERSTELLEN.md](PAKET_ERSTELLEN.md).

Wenn deine M.I.B.-Karte die vollständige CarPlay-Ergänzung und die Seite `carplay_drahtlos_karte` bereits enthält, kannst du mit Abschnitt 3 beginnen. Auf einer M.I.B.-Grundkarte sind zunächst nur die M.I.B.-Dateien vorhanden. [Vorbereitete Karte erkennen und prüfen](SD_KARTE.md#bereits-vorbereitete-mib-karte)

## 1. Das Wichtigste vorab

- Einbauen, einstellen und prüfen geht über das **grüne Menü (GEM)** des MMI. Eine Konsole ist nicht nötig.
- Während ein Skript läuft: **nicht „Zurück“ drücken, Karte nicht ziehen, Zündung nicht ausschalten.**
- Den Hinweis „Fahrbereitschaft herstellen“ vor dem Start wegdrücken.
- Nach jedem Einbau und jeder Änderung das **MMI neu starten**, vorher wirkt sie nicht.
- Bleibt der Bildschirm danach schwarz: **MMI noch einmal neu starten.** Dann startet von selbst die originale Audi-Oberfläche.
- Einrichten und Testen nur im Stand.

### Es gibt zwei Seiten im grünen Menü

| Seite | Wo | Wofür | SD-Karte nötig? |
| --- | --- | --- | --- |
| **`carplay_drahtlos_karte`** | unter M.I.B. | einbauen, aktualisieren, entfernen | ja |
| **`carplay_drahtlos`** | auf der ersten Ebene, neben dem M.I.B.-Eintrag | Teile an- und abwählen, Bildgröße, Status, Protokoll | nur zum Speichern des Protokolls |

Die zweite Seite gibt es erst **nach** dem Einbau der Zusätze. Das grüne Menü liest seine Seiten nur beim Öffnen: Nach dem Einbau das
Menü ganz verlassen und neu öffnen.

## 2. Voraussetzungen

- M.I.B. ist auf dem MMI eingerichtet, die SD-Karte enthält M.I.B. und den Ordner `mod` dieses Projekts.
- Der WLAN-Hotspot des MMI ist **eingeschaltet**. Ohne ihn gibt es kein drahtloses CarPlay.
- Das iPhone ist per Bluetooth mit dem MMI gekoppelt, Bluetooth, WLAN und Siri sind am iPhone an.
- Das iPhone ist nicht gleichzeitig mit einem anderen drahtlosen CarPlay-Gerät verbunden (zum Beispiel einem Nachrüst-Display).

Dieses Repo enthält nur Skripte und eigenen Quellcode. Die Audi-Dateien, die gebauten Programme und die Teile von top11r fehlen
absichtlich; ohne sie brechen die Skripte ab. Die `*.lst`-Dateien nennen Größe und Prüfsumme jeder fehlenden Datei.

Das neue Paketwerkzeug `tools/sd_paket.py` erstellt die passenden Menüdateien bereits aus der eigenen M.I.B.-Karte. Bei einem fertigen Paket ist kein zusätzlicher Aufruf von `einfuegen.py` nötig.

## 3. Einbauen und aktualisieren

SD-Karte ins MMI stecken, Zündung an, warten, bis das MMI vollständig hochgefahren ist. Dann im grünen Menü
**M.I.B. → `carplay_drahtlos_karte`** öffnen. Einen Eintrag startet man mit einem Druck auf den Drehregler.

### Erster Einbau

1. **„WIRELESS CARPLAY einbauen – nächster Schritt“** wählen und die Ausgabe prüfen. Bei `ABBRUCH` oder einer Fehlermeldung stoppen; die Schlusszeile „FERTIG“ des Menü-Starters allein ist keine Erfolgsbestätigung.
2. MMI neu starten.
3. Beides wiederholen, bis **„VOLLSTAENDIG“** erscheint. Es sind vier Schritte, der richtige wird von selbst erkannt.
4. **„Zusaetze einbauen oder aktualisieren“** wählen, auf „FERTIG“ warten, MMI neu starten.
5. Die CarPlay-Frage des MMI einmal bestätigen.

Bei einer anderen oder nicht lesbaren Firmware wird nichts geändert.

### Aktualisieren

Neue Dateien auf die Karte kopieren, **„Zusaetze einbauen oder aktualisieren“** wählen, auf „FERTIG“ warten, MMI neu starten. Die
Auswahl der Teile und die Bildgröße bleiben erhalten.

## 4. Benutzung

- **Verbinden:** Zündung an, iPhone in der Nähe. Beim ersten Mal fragt das MMI, ob CarPlay benutzt werden soll. Danach startet CarPlay
  von selbst. Direkt nach dem Hochfahren kann das über eine halbe Minute dauern.
- **Startet es nicht von selbst:** das iPhone im MMI in der Geräteverwaltung (Smartphone-Verbindung) antippen.
- **Ton:** CarPlay ist eine eigene Quelle. Musik, Navi-Ansagen und Siri laufen getrennt, wie per Kabel.

Mit den Zusätzen kommen dazu:

| Funktion | Bedienung |
| --- | --- |
| Karte im Virtual Cockpit | Navi-Ansicht wählen. Apple Karten oder Google Maps, je nachdem, was auf dem iPhone aktiv ist |
| Karte zoomen | linkes Lenkradrädchen drehen. Falsche Richtung: in `tasten.conf` den Wert `zoom_umkehren` zwischen 1 und 0 wechseln (Abschnitt 6), danach MMI neu starten |
| Zurück zur Audi-Karte | „CarPlay-Karte im VC“ im Menü abwählen; am Lenkrad geht das absichtlich nicht mehr |
| Abbiegehinweise | Zielführung auf dem iPhone starten; Pfeil und Entfernung der nächsten Abbiegung im Virtual Cockpit und im HUD. Der Abbiegepfeil erscheint je nach Geschwindigkeit: bis 60 km/h ab 500 m, bis 100 km/h ab 1000 m, darüber ab 2000 m. Vorher steht dort „geradeaus“. Mit Apple Karten und Google Maps |
| Zeiger | mit dem Finger über die Touch-Fläche des Drehreglers; geklickt wird mit **Druck auf den Drehregler**, nicht durch Antippen |
| Zoomen und Schieben in CarPlay | zwei Finger auf der Touch-Fläche |
| Tasten 1–8 | öffnen die hinterlegte App, solange CarPlay auf dem Bildschirm ist. Sonst behalten sie ihre Audi-Funktion |
| Album-Cover | erscheint bei der Wiedergabe im Virtual Cockpit |
| Einparkanzeige (PDC) | erscheint rechts neben CarPlay statt darüber. Solange sie offen ist, bedient der Drehregler die Einparkanzeige. Rückwärtsgang und Kamera nutzen weiter den ganzen Bildschirm |

## 5. Teile an- und abwählen, Bildgröße

Im grünen Menü die Seite **`carplay_drahtlos`** öffnen. `[X]` heißt angewählt. Oben stehen das passende MMI, die passende Firmware und
die Firmware des eigenen Geräts mit „passt“ oder „PASST NICHT“.

| Teil | Hinweis |
| --- | --- |
| **WIRELESS CARPLAY (Hauptschalter)** | aus: nach dem Neustart läuft der Original-Dienst von Audi, alle Dateien und die Auswahl der Zusätze bleiben |
| Abbiegehinweise im VC und HUD | |
| CarPlay-Karte im VC, Zoom | braucht die Abbiegehinweise; sie werden mit an- und abgewählt |
| Zeiger und Gesten über die Touch-Fläche | |
| CarPlay-Apps auf den Tasten 1–8 | |
| Album-Cover im VC | |
| Einparkanzeige (PDC) neben CarPlay | abgewählt: Verhalten wie ab Werk |
| Klimadaten mitlesen, nur für das Protokoll | schreibt auf, welche Klimadaten das Auto liefert; schaltet nichts. Nach der Auswertung abwählbar |
| CarPlay-Bild für einen breiten Nachrüstbildschirm | aus, 1280 × 480, 1536 × 576 oder 1920 × 720 |

1. Eintrag drücken und die Meldung **„GESPEICHERT“** abwarten, dann mit Back zurück.
2. Am Ende das MMI neu starten.

Die Meldung zeigt den neuen Stand sofort. Die Haken auf der Seite stimmen erst, wenn das grüne Menü neu geöffnet wurde.

### Ansicht der CarPlay-Karte im Virtual Cockpit

| Auswahl | Wirkung |
|---|---|
| ergänzend (Vorgabe) | zeigt das MMI die Detailansicht, zeigt das VC die Übersicht, und umgekehrt |
| gleich | das VC zeigt dieselbe Ansicht wie das MMI |

Wirksam nach einem Neustart des MMI. Ob das iPhone die gleiche Ansicht in jeder Karten-App übernimmt, muss am Auto geprüft werden.

### Breitbild für einen Nachrüstbildschirm mit 1920×720

Der Nachrüstbildschirm zieht das MMI-Bild in die Breite, dadurch wirkt CarPlay ab Werk verzerrt. Mit Breitbild liefert das iPhone ein
passend breiteres Bild: Die Proportionen stimmen, es gibt eine App-Spalte mehr, und das Bild wirkt am Auto sichtbar schärfer. Der Zeiger
wird passend schmaler gezeichnet und soll dadurch rund erscheinen.

**1280 × 480 und 1920 × 720 sind am Auto bestätigt**, 1920 läuft dort flüssig. 1536 ist nicht getestet. Ruckelt etwas, 1280 wählen. Mit dem
originalen Audi-Bildschirm das Breitbild ausgeschaltet lassen.

## 6. Tasten 1–8 belegen

1. Auf der SD-Karte `mod/wcp/stufe5/tasten.conf` am Rechner ändern.
2. Im MMI unter M.I.B. → `carplay_drahtlos_karte` **„Tastenbelegung 1-8 von der Karte uebernehmen“** wählen.

Die Belegung gilt ab dem nächsten Tastendruck.

```
1=com.apple.Maps
2=com.apple.Music
3=com.apple.mobilephone
4=com.apple.MobileSMS
5=net.whatsapp.WhatsApp
6=com.spotify.client
7=com.google.Maps
8=com.apple.podcasts
ueberall=0
zoom_umkehren=1
```

Eine Taste ohne Eintrag behält ihre Audi-Funktion. Mit `ueberall=1` wechseln belegte Tasten auch aus der Audi-Oberfläche zu CarPlay.

## 7. Status, Protokoll und Hilfe

Unten auf der Seite `carplay_drahtlos`:

- **STATUS anzeigen:** zeigt, ob Dienst, Hotspot, Netzregeln und die angewählten Zusätze laufen. `OK` in Ordnung, `--` Hinweis,
  `!!` Auffälligkeit. Nach dem Hochfahren zwei Minuten warten. Direkt nach einem Einbau steht dort nur, dass ein Neustart fehlt.
- **PROTOKOLL erstellen:** gleich nach dem Problem und **vor einem Neustart**, SD-Karte oder USB-Stick eingesteckt. Die Datei liegt danach in
  `CarPlay_Protokolle/protokoll_<Nr>.txt`. Ohne Datenträger bleibt sie auf dem MMI und wird beim nächsten Mal mitkopiert.
  Zugangsdaten, Adressen, Namen, Straßen und Titel werden entfernt; vor dem Weitergeben trotzdem kurz durchsehen.
- **Fehlerspeicher:** Fehlstarts, abgestürzte Teile und Fehler beim Laden der Netzregeln werden mit Uhrzeit gemerkt und überstehen einen
  Neustart (`/mnt/persist/carplay/fehler.log`, höchstens 150 Zeilen, nur feste Texte ohne persönliche Daten). Er erscheint in STATUS und
  Protokoll und lässt sich im Menü leeren.

STATUS und ein Protokoll gibt es auch auf `carplay_drahtlos_karte`; dieses Protokoll liegt in `mod/wcp/stufe4_status_letzter_lauf.log`.

| Problem | Was tun |
| --- | --- |
| Schwarzer Bildschirm nach einem Einbau oder einer Änderung der Auswahl | MMI noch einmal neu starten. Liefen die Zusätze in dieser Zusammenstellung schon einmal, greift der Schutz erst nach drei misslungenen Starts in Folge |
| Seite `carplay_drahtlos` fehlt | Zusätze eingebaut? Grünes Menü ganz verlassen und neu öffnen |
| Auf `carplay_drahtlos_karte` gibt es keine Haken | richtig so, die Auswahl steht auf der Seite `carplay_drahtlos` |
| CarPlay erscheint nicht | Hotspot im MMI an? iPhone mit einem anderen CarPlay-Gerät verbunden? Sonst iPhone in der Geräteverwaltung antippen |
| Ton nur über Bluetooth | CarPlay ist nicht zustande gekommen: iPhone in der Geräteverwaltung antippen |
| MMI fragt jedes Mal neu | Zusätze einbauen, damit ist es behoben |
| CarPlay ist auf dem Nachrüstbildschirm in die Breite gezogen | Breitbild 1280 × 480 wählen (Abschnitt 5) |
| iPhone öffnet eine Anmeldeseite für das WLAN | Seite schließen, das WLAN aber nicht trennen |
| Karte im Virtual Cockpit ruckelt oder stört CarPlay | „CarPlay-Karte im VC“ abwählen |
| Virtual Cockpit springt auf die Audi-Karte zurück | aktuelle Fassung einbauen; kommt es wieder vor, gleich danach ein Protokoll erstellen |
| Skript meldet „!!“ oder „ABBRUCH“ | nichts wiederholen, Meldung fotografieren, Protokoll auf der Karte ansehen |

## 8. Ausschalten und ausbauen

| Ziel | Weg |
| --- | --- |
| nur ausschalten | Seite `carplay_drahtlos` → Hauptschalter abwählen, MMI neu starten |
| nur die Zusätze entfernen | M.I.B. → `carplay_drahtlos_karte` → „Nur die Zusaetze entfernen“, MMI neu starten |
| alles entfernen | M.I.B. → `carplay_drahtlos_karte` → „WIRELESS CARPLAY komplett entfernen – nächster Schritt“, MMI neu starten, wiederholen bis „VOLLSTAENDIG“ |

Die Rückwege sind im Prüfstand am Rechner getestet, der vollständige Ausbau am Auto noch nicht.

## 9. Was ist bestätigt?

| Funktion | Stand |
| --- | --- |
| Bild, Musik, Navi-Ansagen, Siri, Quellenwechsel | am Auto bestätigt |
| Start von selbst, ohne SD-Karte und ohne Nachfrage | am Auto bestätigt, zuverlässig (26.12.2026) |
| CarPlay-Karte im Virtual Cockpit (große und kleine Ansicht), Album-Cover, Tasten 1–8 | am Auto bestätigt (26.12.2026) |
| Abbiegehinweise im MMI, Virtual Cockpit und HUD | am Auto bestätigt, aber unzuverlässig; Korrektur vom 30.12.2026 noch nicht am Auto |
| Zeiger und Zwei-Finger-Gesten auf der Touch-Fläche | am Auto bestätigt (26.12.2026) |
| Zoom mit dem Lenkradrädchen | am Auto bestätigt, zuverlässig (26.12.2026) |
| Breitbild 1280 × 480 und 1920 × 720 auf einem Nachrüstbildschirm mit 1920×720 | am Auto bestätigt (26. und 30.12.2026) |
| Zusätze über das Menü einbauen, Bildgröße wählen | am Auto bestätigt (26.12.2026) |
| Einparkanzeige neben CarPlay, Klimadaten mitlesen | am Rechner geprüft, noch nicht am Auto |
| Runder Zeiger bei Breitbild | am Rechner geprüft, noch nicht am Auto |
| Gleiche Kartenansicht in MMI und VC, wählbar | am Rechner geprüft, noch nicht am Auto |
| VC springt nicht mehr zum Audi-Navi zurück | am Rechner geprüft, noch nicht am Auto |
| Erster Einbau über das Menü (vier Schritte am Stück) | am Rechner geprüft; am Auto liefen die Schritte einzeln über Markierungen |
| Einzelne Teile abwählen, Hauptschalter, alles entfernen | am Rechner geprüft, noch nicht am Auto |
| Breitbild 1536 × 576 | am Rechner geprüft, noch nicht am Auto |
| CarPlay per Kabel nach dem Einbau, zweites iPhone, Verhalten nach längerem Stehen | nicht getestet |

## 10. Anhang: Bedienung über Markierungsdateien

Der ältere Weg, falls die Menüseite fehlt oder nur ein bestimmter Schritt laufen soll.

1. Am Rechner in `mod/wcp/` auf der Karte eine **leere Datei** mit genau dem Namen aus der Tabelle anlegen, ohne Endung wie `.txt`. Immer nur eine.
2. Im MMI: grünes Menü → M.I.B. → Advanced Settings → **Run Custom Script** (ältere M.I.B.-Fassungen: „Run individual script“).
3. Auf „Fertig“ oder „!! Abgebrochen“ warten. Das Protokoll liegt danach in `mod/wcp/…_letzter_lauf.log`. MMI neu starten.

Einbau-Markierungen heißen nach einem erfolgreichen Lauf `….erledigt`; Rückweg- und Status-Markierungen bleiben liegen und müssen
danach von Hand entfernt werden.

| Markierung | Wirkung |
| --- | --- |
| `STUFE_1B_EINBAU` | Einbau 1: Bluetooth-Programm kann CarPlay ankündigen |
| `STUFE_3A_EINBAU` | Einbau 2: Starter für den Smartphone-Dienst; Verhalten bleibt noch wie ab Werk |
| `STUFE_3B_EINBAU` | Einbau 3: Startkette, Dienst und CarPlay-Modul |
| `STUFE_4_EINBAU` / `STUFE_4_AUS` | Einbau 4: CarPlay startet bei jedem Hochfahren / ausschalten, Dateien bleiben |
| `STUFE_5_EINBAU` | Zusätze einbauen oder aktualisieren |
| `STUFE_5_TASTEN` | Tastenbelegung übernehmen |
| `STUFE_5_KARTE_AUS` / `STUFE_5_KARTE_AN` | nur die CarPlay-Karte im Virtual Cockpit ab- oder einschalten |
| `STUFE_5_BREITBILD_AN` / `STUFE_5_BREITBILD_AUS` | Breitbild ein- oder ausschalten, Größe in `mod/wcp/stufe5/breitbild.conf` |
| `STUFE_4_STATUS` | liest nur: Zustand und Protokolle sammeln, vor einem Neustart |
| keine Markierung | allgemeine Zustandsprüfung, ändert nichts |

Vollständig ausbauen, **in dieser Reihenfolge** und mit Neustart nach jedem Schritt: `STUFE_5_RUECKWEG`, `STUFE_3A_RUECKWEG`,
`STUFE_3B_RUECKWEG`, `STUFE_1B_RUECKWEG`.

Liegen mehrere Markierungen auf der Karte, läuft pro Skriptstart nur eine. Vorrang haben `STUFE_5_RUECKWEG`, `STUFE_3B_RUECKWEG`,
`STUFE_4_AUS`, `STUFE_4_EINBAU`, `STUFE_5_EINBAU` (in dieser Reihenfolge); `STUFE_4_STATUS` kommt danach.
