# MMI im Audi S4 B9: alle Erkenntnisse

Stand: 24.12.2026. Ziel: kabelloses CarPlay (WLAN und Bluetooth, ohne Adapter).
Grundlage: lesende Inventur am MMI und statische Analyse am Mac. **Am MMI wurde nichts verändert, nichts wurde gebaut oder zur Laufzeit getestet.**

## 1. Kurzstand

| Baustein | Stand |
| --- | --- |
| Hardware/Software-Basis | passt nach bisheriger Sicht zu Lukas Ansatz |
| AirPlay (libairplay.so) | Adressen und wichtigste Offsets bestimmt, Patch-Entwurf |
| Bluetooth (btstack) | alle 21 Stellen gefunden, BD-Adresse belegt, Patch-Entwurf |
| smartphone_integrator | 17 von 17 Stellen zugeordnet (eine wahrscheinlich); abgeleitete Adressen berechnet; USB-Re-Arm nur Kandidat |
| WLAN-Treiber | Lukas Latenz-Patch passt nicht |
| Bauen | erledigt, siehe BAUANLEITUNG_MHI2.md |
| Test im Auto | noch nicht vertretbar |

## 2. Gerät und Firmware

| Eigenschaft | Wert |
| --- | --- |
| Fahrzeug | Audi S4 B9, Modelljahr 2017 |
| Infotainment | MHI2 (nicht MHI2Q) |
| Firmware | MHI2_ER_AUG22_K3346, MU-Software 1438, Variante FM2-P-TNDL-EU-AU-MLE |
| System | QNX 6.5.0, ARMv7, Nvidia Tegra 3 (T30), 4x Cortex-A9 900 MHz, 2 GB RAM |
| WLAN/Bluetooth | Marvell 88W8787 (SDIO), mlan0 (Client) und uap0 (Hotspot) |
| MFi-Chip | I2C-Bus 8, Adresse 0x11 |
| Mod-Stand | GEM 4.5s; M.I.B. V3.8.0 "CarPlay Maps VC" auf SD-Karte |
| Display | Nachrüstbildschirm 12,3" mit eigenem Linux und eigenem Wireless CarPlay/Android Auto (Mirko, 24.12., Produktbild); 1920×720 ist seine Auflösung |

Firmware von MHI2 und MHI2Q ist nicht austauschbar. Ein Fremdflash kann das Gerät unbrauchbar machen.

## 3. Messungen am MMI

### Relevante Programme
| Datei | Ort | Größe (Byte) | Bemerkung |
| --- | --- | --- | --- |
| dio_manager | /mnt/app/eso/bin/apps | 657337 | läuft mit angestecktem iPhone |
| btstack | /mnt/app/eso/bin/apps | 1912417 | registriert bereits iAP über RFCOMM |
| libairplay.so | /mnt/app/eso/lib | 857735 | AirPlay 210.81 wie bei Luka, anderes Layout |
| smartphone_integrator | /mnt/app/eso/bin/apps | 808938 | kennt WIRELESS und WIRELESS_HANDSET |
| ipod-drvr-iap2.so | /mnt/app/armle/lib/dll | 739925 | Texte zu WLAN und BluetoothiAP2Link |
| mm-ipod | /mnt/app/armle/usr/sbin | 40297 | iAP2 über USB-OTG, MFi an /dev/i2c8 |
| mdnsd | /mnt/app/armle/usr/sbin | 460548 | Bonjour |
| devnp-mrvl_wlan-sdiorm.so | WLAN-Treiber | 367788 | bei Luka 418361 |

SHA-256 libairplay.so: `34503a9f18799420005d7bd40c3cbf84634c8c9030bb0dcba79d519f0227e949`

### Netzwerk und Konfiguration
- Schnittstellen: lo0, mmx0 (intern), mlan0, uap0, ecm0, carplay0 (bei kabelgebundenem CarPlay).
- Die Firewall (pf) öffnet auf uap0 mehrere Ports, die zu Streaming passen.
- /etc/mm/iap2.cfg: nur Transport "Lightning Connector" aktiv, Bluetooth-Abschnitt auskommentiert.
- Konfigurationen: dio_manager.json und smartphone_integrator.json unter /mnt/system/etc/eso/production.

## 4. AirPlay (libairplay.so)

16 von 23 Vorlagen sind identisch, 7 weichen ab. Die frühere Annahme "nur Adressen verschoben" gilt **nicht**: Teilweise ist der Code oder die Datenstruktur anders.

| Funktion | Luka | MHI2 | Einordnung |
| --- | --- | --- | --- |
| SessionSetup | 0x272b8 | 0x22fe0 | anders übersetzt |
| SessionTearDown | 0x26b60 | 0x22b24 | anders übersetzt |
| SessionStart | 0x25278 | 0x21368 | nur Abstände/Register |
| Screen_SetSecurityInfo | 0x2a9d8 | 0x26468 | Struktur anders (0x1ec statt 0x1e4) |
| Screen_ProcessFrames | 0x2b154 | 0x26a60 | Stackrahmen anders |
| WriteAudio | 0x23948 | 0x1fcd4 | nur Literal-Abstände |
| _ScreenSetup (intern) | 0x26f9c | keine eigene Funktion | in SessionSetup eingebaut, Aufruf bei 0x23324 |

srcvers-Aufrufstelle: BL 0x1d654, callsite_srcvers = **0x1d658**. Eigene Suchbytes nötig: davor `10339fe50620a0e3011084e0033084e0`, danach `006050e21a00001a`.
Zwei Vorlagen (0x31764, 0x6c094) sind als reine 16 Byte nicht eindeutig; über den Symbolnamen unkritisch.

### Feld-Offsets
| Feld | Luka | MHI2 |
| --- | --- | --- |
| S_EVENT_CLIENT | 704 | 696 |
| S_MAIN | 720 | 712 |
| S_ALT | 2896 | 2888 |
| S_SCREEN | 5140 | 5132 |
| S_SCREEN_LISTEN | 5144 | 5136 (wahrscheinlich) |
| SCREEN_AES_VALID | 484 | 492 |
| AES-Kontext Screen | 200 | 208 |
| SCREEN_HEADER | 72 | 80 |
| session+702 | 702 | 694 (abgeleitet) |
| NET_READ / AirTunes +244 / Verbindung +8 | 20 / 244 / 8 | unverändert |

Belegt: NET_MAGIC bei +0 (0x6e736f63) und NET_FD bei +4 wie bei Luka (NetSocket_ReadInternal 0x77854).
Audio-Kontext (Sitzung +712 bzw. +2888), wie bei Luka: Daten-Socket +16 (sendto in WriteAudio 0x1fe60), Jitter-Puffer +32 (RTPJitterBufferFree in 0x2292c), Bytes je Frame +1600 (Teiler in WriteAudio).
Offen: Feld +4 (in media.c durch einfache Suche nicht als Zugriff gefunden).

## 5. Bluetooth (btstack)

Mit zwei angepassten Befehlen findet Lukas Prüfer alle 21 Stellen und 13 PLT-Einträge.

| Stelle | MHI2 | Luka |
| --- | --- | --- |
| HOOK 0x120e4c | `ldrb r3,[r5,#0x6d0]` | #0x764 |
| EIR_HOOK 0x12e568 | `strb r0,[r6,#0x3f8]` | #0x40c |
| bt_ctx (GOT) | 0x2d1974 | |
| Struktur `bt` | 0x2e5a64 | |

- **Lokale Bluetooth-Adresse: bt+0x1B4C, wie bei Luka.** Beleg: HandleCompleteTaskRadioParms (um 0x1d8c44) kopiert bei "RadioParms storing BD_ADDR" 6 Byte dorthin.
- Stichprobe passt: RFCOMM-Kanal +8/+0xc/+0xe, Zustand +0x5c, Paket +8/+0xc, SDP-Abfrage +8/+0xc.
- Ungeprüft: remDev +0x0c/+0x0d/+0x26, SDP-Antwort +0x30/+0x34, Strukturgrößen.

## 6. smartphone_integrator

Lukas exakte Signaturen treffen nur 2 von 17. Alle 17 sind jetzt nach Inhalt zugeordnet (statisch, nichts zur Laufzeit geprüft).

| Stelle | Adresse | Sicherheit / Beleg |
| --- | --- | --- |
| enum_conv | 0x16ebac | exakter Treffer |
| handler_event | 0x12af5c | exakter Treffer |
| connect | 0x16546c | belegt (Log "connect") |
| listener_dispatch | 0x165604 | belegt (Thunk -0xdc auf connect) |
| get_state | 0x163ae8 | belegt (Zustand bei +0xf50; früher um 4 Byte falsch: 0x163ae4) |
| chk_app_dev | 0x167a10 | belegt (in onJob_connect: "not granted by Coding") |
| chk_app_ok | 0x167b80 | belegt ("not granted by FEC") |
| chk_dev_app | 0x16774c | belegt ("Connection method not supported") |
| carplay_device | 0x167da4 | belegt (Aufruf in onJob_connect) |
| prepare | 0x182284 | belegt |
| cleanup | 0x182610 | belegt |
| publish | 0x185b44 | belegt |
| remove_phone | 0x1682e0 | belegt |
| job_enqueue | 0x142fb4 | belegt |
| record_ctor | 0x1680c0 | belegt |
| upsert_commit | 0x16bae8 | belegt |
| upsert | 0x17e178 | wahrscheinlich |

onJob_connect beginnt bei 0x189838 und prüft: Coding, FEC, Gerät vorhanden, Verbindungsart, CarPlay-Gerät.

Unterschiede, die beim Anpassen zählen:
- Aktive App impl+0x3f8, aktives Gerät impl+0x408 (Luka 0x4d8 und 0x4e8). Geräteliste +0x180/+0x188 statt +0x1b8/+0x1c0.
- chk_app_dev nutzt nur zwei Argumente; Lukas drittes wird ignoriert.
- connect hat bei MHI2 eine zusätzliche Bedingung "Decoder not ready": Die Anfrage wird dann zurückgestellt (controller+0xf7c/+0xf80). Lukas Ablauf rechnet damit nicht.
- chk_dev_app liest die Verbindungsmethoden bei Datensatz+28; laut Lukas Doku liegt bei MHI2Q dort der Verbindungstyp und die Methoden bei +32. Datensatz-Aufbau prüfen.
- Hooks: Lukas Trampolin verschiebt überall 12 Byte. prepare, cleanup, connect und carplay_device bestehen seine Prüfung. Eine frühere Angabe ("cleanup braucht 16 Byte, PC-relativer Befehl") war falsch.

### Gerätedatensatz (statisch belegt)
| Feld | Luka (MHI2Q) | MHI2 |
| --- | --- | --- |
| Verbindungstyp | +28 | +24 |
| Verbindungsarten (Bitmaske) | +32 | +28 |
| Name (erster Text) | +36 | +32 |
| Anzahl Texte | 4 | 3 |
| Status | +200 | +156 |
| Größe | nicht geprüft | 168 Byte (0xa8) |

Beleg: record_ctor 0x1680c0, upsert_commit 0x16bae8, updateDiscoveredDevices 0x185b44 (zeigt Status 0, 2 und 4; bei Luka 0 und 2). Lukas si_native.c (upsert, get(r,28)) muss darauf angepasst werden. Welcher Text was enthält, ist noch zu klären.

### Abgeleitete Adressen (mit tools/si_mhi2_pruefen.py)
Lukas resolve_si läuft mit diesen Adressen durch, wenn zwei Suchschritte angepasst und die USB-Stelle ausgeklammert werden: controller_ptr 0x1c5e58, registration_array 0x1c54f8, job_alloc 0x12eac0, job_vtable 0x1c0d68, job_delete 0x12e6d0, handler_kick 0x181950, string_set_plt 0x1170c0, string_dtor_plt 0x11721c, Event-Konstruktoren 0x12c6c4/0x12c654/0x12c5e4/0x12c574/0x12c504 (aus relativen Abständen, inhaltlich nicht einzeln geprüft).
Das zeigt, dass die Ableitung aufgeht, nicht dass die Funktionen im Betrieb richtig sind.

### Controller-Abstände (aus den Aufrufstellen)
| Wert | Luka (MHI2Q) | MHI2 |
| --- | --- | --- |
| Controller → impl (SI_CONTROLLER_IMPL_OFF) | 0xcc4 | 0xa6c |
| Listener im Controller | +0xd8 | +0xdc |
| DataProxy im Controller (DP_OFF) | +0x108 | +0x108 (passt zu beiden Aufrufarten) |
| publish, zweites Argument | DP+0xe8 | DP+0xd8 |

Belege: 0x163e54, 0x163e64, 0x189878, 0x18c1f4, Thunk 0x165604.
Offen: SI_IMPL_STATE_OFF (bei Luka 0x90). si_runtime_guard.c und si_native.c müssen diese Werte übernehmen.

### USB-Re-Arm
Stelle: 0x18285c (`mov r3,#0` in cleanup).

Lukas Befehl `and r3, sb, lr, lsr #6`: lr ist CONNECTION_FLAG_REPORT_CARPLAY_SUPPORTED (0x40), also r3 = 1, wenn das erste Argument von cleanup gesetzt ist. r3 landet im Job bei +0x1b.

MHI2: Der Aufbau ist gleich, das Argument liegt in r8, das Flag in r7. Es ist aber LAUNCH_IAP_NORMAL (Wert 1); ein REPORT_CARPLAY_SUPPORTED gibt es in dieser Firmware nicht.
Kandidat: `and r3, r8, r7` (0xe0083007, Bytes 07 30 08 e0).
Nicht belegt: ob das Job-Feld +0x1b auf MHI2 dasselbe bewirkt und ob der Patch hier überhaupt nötig ist. Nicht angewendet.

Noch offen: Wirkung des Re-Arm-Kandidaten, Vtable-Offsets, SI_IMPL_STATE_OFF, Textfelder im Datensatz.

## 7. WLAN-Treiber und iAP2

- Lukas WLAN-Patch ist ein Latenz-Patch. Der MHI2-Treiber hat keine Symboltabelle, der Patcher lehnt ab. /sbin/io-pkt-v6-hc fehlt in den Kopien. Für einen ersten Test vermutlich nicht nötig.
- Lukas iAP2-Dienst ist ein eigener Rust-Daemon (127.0.0.1:57342), gespeist vom btstack-Eingriff. Ein Eingriff in ipod-drvr-iap2.so wurde in den gelesenen Dokumenten nicht gefunden (nicht vollständig geprüft).
- MFi: Der Daemon nutzt standardmäßig /dev/i2c8, Adresse 0x11. Das passt zum Aufruf von mm-ipod auf deinem Gerät. Ob sich beide beim Zugriff stören, zeigt erst ein Laufzeittest.

## 8. Bauen und Labor

- Lukas Repo enthält in der geladenen Teilkopie keine fertigen Dateien für btstack-Graft, iAP2-Daemon, AirPlay-Hook und smartphone_integrator. Alles muss gebaut werden.
- Benötigt: QNX 6.5.0 für ARMv7. Die freie QNX-8.0-Lizenz reicht nicht (nur x86_64 und AArch64).
- github.com/luka-dev/qnx65-armv7-toolchain ist die passende Toolchain, bringt aber QNX-Dateien in `sdp/` mit. Eine Lizenz dafür war auf der gelesenen Seite nicht angegeben. Nicht verwenden, solange weder eine eigene 6.5-Lizenz noch eine belegte Erlaubnis vorliegt.
- Weg: Anfrage an licensing@qnx.com (SDP 6.5.0 SP1, armle-v7), ggf. Nachfrage bei Luka.
- Mac: macOS 27.2.1, Apple Silicon, 16 GB RAM, 94 GiB frei, SIP aktiv, kein Docker. vphone-Labor verlangt gelockerte SIP/AMFI; vorerst nicht aufbauen.

## 9. Risiken vor einem Test im Auto

- btstack und smartphone_integrator starten mit dem Gerät. Ein Fehler kann Funktionen oder den Start stören.
- Vorher Sicherung ziehen: GEM `backup_restore` → `advanced_backup`, nur `app.img` und `system folder`, nicht "ALL". Ladegerät oder Motor an, nicht abbrechen. Die Sicherung hilft nur, solange das Gerät noch erreichbar ist.
- Danach zuerst reine Prüfläufe ohne Schreiben, dann kleinste Schritte mit Rückweg.
- Einträge mit "activation", "patch", "install" oder "flash" nur nach bewusster Entscheidung starten.

## 10. Praktisches zu M.I.B. und SD-Karte

- SD-Karte FAT32 (Slot 1); NTFS funktioniert nicht. Ab 32 GB per `diskpart` eine Partition mit 32000 MB anlegen.
- Navi-Daten auf eigene Karte in Slot 2 (Konflikt bei metainfo2.txt).
- "Thread is already started": MMI neu starten (Ein/Aus etwa 10 s), nicht "Reboot unit" im GEM.
- Nach Skriptstart nie mit "Zurück" abbrechen oder die Karte ziehen.

## 11. Offene Punkte

1. QNX-6.5-Lizenz klären.
2. Sicherung vom MMI: erledigt (24.12.), siehe oben.
3. smartphone_integrator: Wirkung des Re-Arm-Kandidaten, SI_IMPL_STATE_OFF, Textfelder.
4. remDev- und SDP-Felder in btstack; Audio-Feld +4 in libairplay.
5. Foto vom originalen CarPlay auf dem Nachrüstbildschirm (Breite, Ränder, Verzerrung). Klären, welches Signal das MMI an den Bildschirm liefert.

### CarPlay-Bildgröße
dio_manager kennt in seiner Tabelle nur 800×480, 960×540 und 1024×480 (Datei-Offset 0x914f4, gleiche Stufen wie bei Luka). Ein 1920×720-Modus fehlt dort. Ob das Bild hochskaliert wird oder die Java-HMI (app.img) etwas anderes vorgibt, ist offen.

Wunsch Mirko: eine App-Spalte mehr. Denkbar über andere gemeldete Pixel- und mm-Maße (START_CARPLAY in dio_manager meldet beides). Ungeprüft: Decoder, Fensterfläche, HMI. Erst nach Wireless CarPlay.

Der Nachrüstbildschirm zeigt das MMI-Bild nur an; 1920×720 sagt nichts darüber, was das MMI ausgibt. Vermutlich ist dessen Ausgabe die Grenze (nicht geprüft). Beim Test das eigene CarPlay/Bluetooth des Bildschirms vom iPhone trennen, damit sich beide nicht stören.
6. Entscheidung über einen öffentlichen Fork (GPL-3.0).
7. Später: zusammen mit top11r/mhi2-aug22-carplay (kabelgebunden, Karte im Kombiinstrument, v1.8.0) installieren.

### Ziele aus Nutzersicht (Mirko, 24.12.)
Nachteile des Nachrüstbildschirms: Ton nur über Aux oder Bluetooth (keine getrennten Kanäle für Musik und Navi), keine Anzeige in VC und HUD.
- Ton: CarPlay im MMI nutzt die Audiowege des MMI. Mit Kabel sofort prüfbar.
- VC: top11r/mhi2-aug22-carplay unterstützt laut Projektseite K3346, Karte und Abbiegehinweise im VC (kabelgebunden getestet; Abbiegehinweise mit Apple und Google Maps).
- HUD: auf der Projektseite nicht erwähnt, offen.

Weitere Wünsche (24.12.): Wireless CarPlay und CarPlay-Apps auf den 8 Stationstasten.
- Tasten: in Lukas Projekt für MHI2Q vorhanden. Java-HMI (java_patch/com/luka/carplay/applinks/CarPlayPresetHandler.java, nutzt Audis Preset-Schnittstellen de.audi.atip.preset) plus nativer Hook (hook/applinks).
- Für MHI2: Preset-Klassennamen sind in lsd.jxe von MU1438 vorhanden (Signaturen offen). Der native Teil muss gebaut werden (QNX-Lizenz).
- Fundstück: docs/sources/research/mhi2-port/ im Repo enthält Java-Vergleiche MU1316/MU1439.

### Sicherung (24.12., 23 Uhr)
In sicherung/sd_2026-12-24/: app.img (1.019.183.104 Byte), app.img als Ordner, system, lsd.jxe, fs0-Abbilder, FEC, EEPROM. 12.309 Dateien, SHA-256 gegen die SD-Karte geprüft (sicherung/SHA256_sd_2026-12-24.txt). Laut M.I.B.-Log "done". Ein Zurückspielen ist nicht erprobt. Enthält persönliche und Audi-Daten: nicht weitergeben, nicht ins Repo.

### Java-Prüfung gegen lsd.jxe (tools/jxe_pruefen.py)
101 Dateien in java_patch importieren 417 Audi-/DSI-Klassen; die Namen von 398 kommen in lsd.jxe vor, 19 nicht (u. a. terminalmode.events.*, atip.utils.reactive.*, TMDeviceID, RgiButtonAccess, AbstractPartialPopupManager). Alle Preset-Namen für die Stationstasten kommen vor. Das war nur eine Namensprüfung; die genaue Prüfung steht unter "Java-Seite".

### Abgleich Analyse-Dateien mit der Sicherung
Alle 32 Programme und Konfigurationen aus `mmi_dateien/` sind byte-gleich mit der Sicherung (SHA-256), darunter dio_manager, btstack, libairplay.so, smartphone_integrator. Zwei Netzwerktreiber (devnp-*) liegen nicht in app.img/system und sind nicht verglichen.

### Java-Seite (HMI), Stand 24.12. spät
Werkzeuge: `repos/jxe2jar` (nur src/, Commit 367e99b), `tools/java_linkage.py`. `arbeit/java/MU1438-base.jar` = umgewandelte lsd.jxe (29.067 Klassen), nur lokal.

Prüfung von Lukas `carplay_hook.jar` (Release MHI2Q-2026-12-19, 398 Klassen, 7.306 Verweise auf Stock-Klassen):
| | MHI2Q (MU1316) | MHI2 (MU1438) |
| --- | --- | --- |
| nicht auflösbare Verweise | 0 | 469 |
| ersetzte Stock-Klassen vorhanden | 78 | 70 |
| davon gleiche Schnittstelle | | 36 |
| davon andere Schnittstelle | | 34 |

- Lukas eigene 320 Klassen (com/luka) passen fast ganz: nur 5 haben offene Verweise.
- Das Problem sind die 78 ersetzten Audi-Klassen, vor allem de.audi.app.terminalmode (CarPlay-Kern der HMI). MHI2 hat dort eine ältere Bauart (ohne atip.utils.reactive, statemachine, TMDeviceID). Der Jar ist auf MHI2 so nicht lauffähig; die Eingriffe müssen auf den MHI2-Klassen neu gesetzt werden. Auch bei gleicher Schnittstelle kann der Inhalt abweichen.
- Stationstasten: CarPlayPresetHandler scheitert nur an zwei Methoden von PresetStorageProvider (MHI2 nimmt PresetPopupData statt IPresetPopupData). PresetManager und PresetController weichen leicht ab, PresetManagerNAR fehlt. Kleiner Umbau.
- Gegenprobe: Die Jars von top11r/mhi2-aug22-carplay v1.8.0 lösen gegen MU1438 vollständig auf (nur Verweise untereinander offen). Sein Java passt also zu dieser Firmware und setzt kleine Hooks statt ganze Klassen zu ersetzen.
- Folgerung: Java-Basis für MHI2 = top11r, Lukas eigene Klassen (Wireless, Tasten) darauf übertragen.
- HUD: Luka zeigt auf MHI2Q Abbiegepfeile im HUD über die Zielführung des Autos. top11r hat dafür `rgd_hook.jar`; ob das HUD damit auf MHI2 mitläuft, ist nicht belegt.
- Details: ergebnisse/java_linkage_MU1438.txt

Hinweis: Ein fehlgeschlagener Klonversuch liegt in `repos/_to_delete/jxe2jar_git_defekt` und kann gelöscht werden.

### Java: Übersetzungsprobe und Stationstasten-Entwurf (24.12., gegen Mitternacht)
Werkzeug: javac 11 aus der Laufzeit der Arbeitsumgebung (`--release 8`), ecj 3.26 in `tools/java/ecj.jar` für Ziel 1.4.

Lukas `java_patch` (101 Quelldateien):
| | gegen MU1316 | gegen MU1438 |
| --- | --- | --- |
| Fehler | 0 | 192 |
| Dateien mit Fehlern | 0 | 19 |

Schwerpunkte: CarplayDSILifecycleController (47), PartialPopupManagerEvoHigh (32), TransportDevicePolicy (23), HighPriorityResourceTracker (15), CombiMapController (14), KombiListenerBase (13). javac meldet nicht alles im ersten Durchlauf; die Zahl ist eine Untergrenze. Liste: ergebnisse/java_compile_MU1438.txt.
Lukas Patch-Werkzeuge (tools/java/*Patch.java) prüfen Hashes der Stock-Klassen und brechen auf MU1438 ab; jedes braucht eine MHI2-Variante.
Die CN-Variante des Jars passt nicht besser (448 offene Verweise).

Stationstasten-Entwurf in `arbeit/java/port/` (siehe LIESMICH.md dort):
- PresetPatchMHI2 findet alle Eingriffsstellen in Preset, PresetManager, PresetController von MU1438.
- Zwei Quelldateien mit je einer kleinen Änderung übersetzen gegen MU1438.
- Linkage dieses Teils: 454 Verweise, 0 offen.
- Nicht am Gerät erprobt; hängt an Lukas übrigem Code und am nativen Teil.

Hürde für den App-Start per Taste: Luka startet Apps mit `DSICarplay.requestUI2("app:<bundle>")`. Auf MU1438 gibt es nur `requestUI(int)` mit festen Zielen (Home, Telefon, Navigation, Medien, Now Playing); dio_manager kennt nur die Adressen `maps:`, `mobilephone:`, `music:`, `nowplaying:`. Für beliebige Apps braucht MHI2 einen zusätzlichen nativen Eingriff in dio_manager (AirPlayReceiverSessionRequestUI mit eigener Adresse). Den gibt es bei Luka nicht, er wäre neu zu schreiben.

Wireless, Java-Seite:
- Die DSI-Schnittstelle zwischen smartphone_integrator und HMI ist gleich: `Device` (deviceID, deviceName, connectionType, deviceAddress, connectionMethod) und alle 26 Konstanten, darunter CONNECTIONTYPE_WLAN = 2. Das passt zum Datensatz im nativen Teil.
- Die Stock-HMI von MU1438 kennt WLAN-Geräte bereits (`DeviceInfo.isWlanConnection()`).
- Auf MU1438 fehlt `requestAppConnectContextActive(boolean)` in DSISmartphoneIntegration.
- Lukas Geräte-Logik (TransportDevicePolicy, TransportDevicePatch) setzt PhysicalDevice, TMDeviceID und StateMachine voraus, die es auf MHI2 nicht gibt. Dieser Teil ist neu zu entwerfen.

### Arbeitsbaum und Bauanleitung (24.12., Mitternacht)
`arbeit/port_mhi2/` enthält Lukas Quellen mit den MHI2-Anpassungen, `arbeit/port_mhi2_patches/` den Patch dazu, `BAUANLEITUNG_MHI2.md` Status und Ablauf. Neu belegt dabei: Handler-Felder in cleanup (Ereignisobjekt +0xb8 statt +0xf8, Zustand +0x38 statt +0x30), DataProxy-Liste (+0x180/+0x188), 17 eindeutige MHI2-Signaturen für den SI-Patcher.

### SI-Adapter: restliche Werte (25.12., kurz nach Mitternacht)
Durch Spiegelvergleich mit Lukas Programm belegt:
| Wert | Luka (MHI2Q) | MHI2 |
| --- | --- | --- |
| Startzustand im Impl-Objekt | +0x90 | +0x88 |
| Zustands-Vtable "trennen" | +0x20 | +0x20 |
| Ereignisquelle im Controller | +0xcc8+8 | +0xa70+8 |
| Handler: Wartezustand | +0x30 | +0x38 |
| Handler: Auftragskennungen | +0x34 bis +0x4f | +0x3c bis +0x57 |
| Handler: Abschlussmerker | Wort +0x50 muss 0 sein | Byte +0x58 muss ungleich 0 sein, +0x5c muss -1 sein |
| DataProxy: Zustand / Vorbereitungsmerker | +0x4dc / +0x4f8 | +0x3fc / +0x418 |

Die Ereignis-Sender (0x12aea0 bis 0x12af5c) und handler_event sind mit Lukas Fassung strukturgleich; die Ereignisfelder +8, +16, +25, +26, +28 gelten unverändert.
Offline-Probe: Der Patcher im Profil mhi2-k3346 erzeugt aus einer Kopie von smartphone_integrator einen Kandidaten (nur in der Arbeitsumgebung, nicht gespeichert). Hooks an prepare, cleanup, connect, carplay_device und am Job-Einsprung; die Trampoline für cleanup und connect führen die verdrängten Befehle aus und springen korrekt zurück. Lukas `check_si` ist für die unveränderte Datei gedacht und lehnt den Kandidaten erwartungsgemäß ab (der Patch ersetzt den EXIDX-Eintrag der Programmtabelle durch das neue Code-Segment, wie bei MHI2Q).

### Wunsch: Grafiken anpassen (25.12.)
Ziel (Mirko): das eigene Auto als Bild, Rendering oder Animation. Nachrangig, erst nach der CarPlay-Software.
Mirko möchte Startgrafik, Fahrzeugbild im Menü und bei drive select sowie die PDC-/360°-Ansicht anpassen. Befund aus der Sicherung (nur gelesen):
- Startgrafik: `eso/hmi/splashscreen/` enthält 41 fertige Animationen (`*.canim`), Auswahl über einen Index in `StartupImageConfig.txt` (10 = S4, 11 = RS4, 36 = RS4 Avant, 37 = S4 Avant). Format: zlib-gepackt, Kopf `ANIM1`, 1024×480. Eigene Animation braucht einen Konverter (Format noch nicht entschlüsselt).
- Fahrzeugbilder: liegen in 62 Kanzi-Dateien `eso/hmi/lsd/kzbs/HMISystemEvoHigh/*.kzb`. Große Dateien (5 bis 7 MB) enthalten drive select, etwa 1 MB große die Fahrzeugvariante (z. B. 92.kzb mit `ara_car_backdrop_b9avant_g22.png`), etwa 750 kB große die Einparkhilfe (`ops_car_au491` bis `au495`, `au426`, `au736`, `au276`).
- Die Bilder stecken als normale PNG in den kzb (92.kzb: 9, eine OPS-Datei: 43, eine drive-select-Datei: 106). Werkzeug: `tools/kzb_png.py`; Beispiel in `arbeit/grafik/kzb92_avant/`.
- Offen: welche kzb für dieses Auto geladen wird, ob die kzb eine Prüfsumme hat, ob ein Bild gleicher Bytelänge genügt, ob das Auto in drive select ein Bild oder ein 3D-Modell ist, woher das Fahrzeugsymbol der 360°-Kamera kommt (MMI oder Kamerasteuergerät).

### AirPlay-Hook: restliche Werte und Empfänger-Brücke (25.12.)
libairplay.so ist auch auf MHI2 AirPlay 210.81. Aus der Debug-Ausgabe der Bibliothek (0x1f2f8 ff.) direkt abgelesen:
| Feld | Luka | MHI2 |
| --- | --- | --- |
| receiveCount | 488 | 480 |
| activityCount | 496 | 488 (über die Feldfolge) |
| rtcpTIResponseCount | 564 | 556 |
| rtcpTIClockRTTOutliers | 612 | 604 |
| timingSock | 5076 | 5068 (wird bei 0x228a0 als Socket geschlossen) |

Das Audio-Feld +4 nutzt der Hook nicht; der Punkt entfällt. Die Fingerabdruck-Tabelle ist für MHI2 neu erzeugt (Eintrag 8 ersatzweise 0x23328 in SessionSetup); Lukas `check_airplay` meldet "ready".

**Empfänger-Brücke:** Lukas Code in dio_manager (wireless/receiver_bridge) löst seine Ankerstellen zur Laufzeit über Signaturen auf. Auf dem MHI2-dio_manager treffen nur 6 von 22 eindeutig (KILL_STOP 0x15d608, DISPLAY_DIMS 0x14a1f8, START_AIRPLAY 0x13b1b4, PROP_WAIT_ENT 0x11bbf8, SI_SVC_INIT 0x147e68, SI_SVC_STATE 0x147460), 2 mehrfach, 14 gar nicht. Zwei benötigte Klassen fehlen (CSIService, CIAP2ServiceCinemo). MHI2 hat stattdessen CSmartphoneLauncherService, CBonjourController mit festem `MDNS_DIRECTLINK_IFACE=carplay0`, iAP2 über PPS (`/ramdisk/pps/iap2`) und einen CBluetoothController. Dieser Teil ist für MHI2 neu zu entwerfen und der größte offene Block.

### Stand 25.12., ca. 0:50 Uhr
**Empfänger-Brücke, zugeordnete Ankerstellen in dio_manager (MHI2):**
| Anker (Luka) | MHI2 | Beleg |
| --- | --- | --- |
| CDIOManager Vtable / Destruktor | 0x19c670 / 0x13d76c | Symbol |
| kill_stop_call | 0x15d608 | Signatur eindeutig |
| display_dims_fn | 0x14a1f8 | Signatur eindeutig |
| start_airplay_fn | 0x13b1b4 | Signatur eindeutig |
| stop_airplay_fn | 0x13813c | 12 von 16 Worten; Feld +0x1b0 statt +0x168 |
| interfaceName setzen | Aufruf 0x141730, Schlüssel 0x18cff0, Wert "carplay0" 0x18edb8 | Disassembly |
| SetDelegate-Aufruf | 0x14188c | einziger Aufrufer |
| delegate_slot 3/5/6 | 0x13bfc8 / 0x13b4f4 / 0x13897c | Symbole |
| prop_post_wait | 0x13c024 (= slot3+0x5c wie bei Luka) | Signatur |
| prop_wait_wrapper / entry | 0x13b1a8 / 0x11bbf8 | Feld +0x1d4 statt +0x190 |
| prop_worker / helper / signal | 0x13b3cc / 0x13b254 / 0x11ba60 | Felder +0x234/+0x238 statt +0x1f0/+0x1f4 |
| prop_dtor_release | 0x13d8c8 (Destruktor+0x15c statt +0x184) | Disassembly |
| SI-Dienst Zustand / init | 0x147460 / 0x147e68 | Signatur; Klasse heißt CSmartphoneLauncherService |

Wichtig: Das Original setzt die AirPlay-Geräte-ID bereits aus der Schnittstelle `uap0` (0x141600) und danach interfaceName auf `carplay0`. Der Umschaltpunkt für WLAN ist also der Aufruf bei 0x141730.
Offen: CDIOController::init (keine Entsprechung gefunden), SI-Dienst-Vtable/setup/notify, iAP2-Standort und Now Playing, alle Feldabstände im C-Code der Brücke.

**Bluetooth:** remDev-Adresse +0x0d und Zustand +0x26 belegt (0x1e20e8 bis 0x1e218c: Zustand lesen/schreiben, 6-Byte-Adresse kopieren). SDP-Ergebniszeiger +0x30 und Länge +0x34 belegt (0x1d4b10). remDev +0x0c und Strukturgrößen nur wahrscheinlich.

**SI, Berichtigung:** Die frühere Zuordnung `upsert` = 0x17e178 war falsch (das ist die Funktion, die Luka's upsert aufruft). Richtig ist 0x16bdbc: addUniqueID(dp, Schlüssel-Text, Name-Text), Aufruf bei 0x17e910. Sie hat andere Parameter als auf MHI2Q; Adapter und Patcher-Signatur sind angepasst. Der zweite Text im Datensatz ist der Schlüssel und wird als deviceAddress veröffentlicht (0x185ddc).
**"Decoder not ready":** connect (0x16546c) ruft 0x167c00(DataProxy, App). Diese sucht den App-Eintrag in der Liste DataProxy +0x3e8/+0x3f0; braucht die App den Decoder, gilt der Merker DataProxy +0x18. Ist er nicht gesetzt, merkt sich das Original die Anfrage (Controller +0xf7c/+0xf80) und wiederholt connect bei 0x16553c. Der Adapter bildet die Prüfung nach.

**Freier App-Start:** Die Routine 0x13a5a8 hat keinen direkten Aufrufer und keinen Datenverweis; der Aufrufweg ist noch offen.

### Freier App-Start und Hook-Rahmen (25.12., ca. 1:15 Uhr)
**Aufrufweg gefunden:** CDSI-Seite 0x14a938(obj, ui) → 0x14a25c wandelt die Zahl in eine Adresse (3 → `maps:`, 2 → `mobilephone:`, 4 → `music:`, 5 → `nowplaying:`, alles andere NULL = Home) → CDIOManager-Routine 0x13a5a4(manager, adresse, &status) → AirPlayReceiverSessionRequestUI. Der frühere Einsprung 0x13a5a8 war um einen Befehl versetzt.
**Entwurf:** Luka fängt AirPlayReceiverSessionRequestUI bereits per LD_PRELOAD ab (hook/media/media_nav_hook.c). Im Arbeitsbaum ist dort unter `CARPLAY_TARGET_MHI2_K3346` ergänzt: Die Java-Seite schickt die Adresse über den Bus (neu: CMD_REQUEST_UI_URL 0x0121) und löst danach requestUI(int) aus; der nächste Aufruf innerhalb von 2 Sekunden bekommt diese Adresse. Ohne den Schalter entsteht derselbe Maschinencode wie vorher (geprüft). Nicht gebaut, nicht erprobt. Die Java-Gegenseite fehlt noch.

**Neuer Befund zum Hook-Rahmen:** Lukas gemeinsamer Hook (libcarplay_hook.so) hängt sich in dio_manager an die Cinemo-iAP2-Schicht (CinemoCreateIAP, NmeIAP2Message, NmeTransport) und startet seine Module erst dort. Der MHI2-dio_manager hat keine Cinemo-Schicht: Er bindet libiap2client.so.1 und libpps und nutzt daraus nur iap2_connect, iap2_disconnect, iap2_eap_* und iap2_gps_data_send. Die iAP2-Steuernachrichten (App-Liste, Now Playing, Zielführung) laufen bei MHI2 in mm-ipod, nicht in dio_manager. Folgen:
- Der Startpunkt des Hook-Rahmens muss für MHI2 neu gewählt werden.
- Alles, was iAP2-Nachrichten mitliest oder einspeist (App-Liste mit Symbolen für die Stationstasten, Now Playing, Zielführung), braucht auf MHI2 einen Zugang über mm-ipod oder libiap2client.
- Ansatzpunkte in libiap2client.so.1 (65 Exporte): `iap2_raw_msg_send` (rohe iAP2-Nachricht senden), `iap2_app_launch` und `iap2_app_launch_ext`, `iap2_nowplay_*`, `iap2_vehicle_update`. Ob sich damit die App-Liste abfragen lässt und wo die Antworten ankommen, ist offen.

## 12. Dateien im Projektordner

| Pfad | Inhalt |
| --- | --- |
| ergebnisse/Befund.md | Arbeitsprotokoll der Analyse (teils überholt; dieses Dokument geht vor) |
| ergebnisse/*.patch | Entwürfe für btstack und AirPlay-Offsets, nicht angewendet |
| ergebnisse/mhi2_airplay_profil.txt | AirPlay-Adressen und Prolog-Bytes |
| tools/ | Prüfskripte |
| mmi_dateien/ | Kopien aus dem MMI (Audi-Eigentum, nie veröffentlichen) |

Keine Fahrgestellnummer, Seriennummern, MAC-Adressen oder Bluetooth-Kopplungen in Dokumente oder Chats übernehmen. Lukas `deploy/mfi/identity.pk8` (Schlüsseldatei) nicht verwenden oder weitergeben.

### Nachtrag 25.12., ca. 2:00 Uhr: Bau und Empfänger-Brücke
Erster vollständiger Bau der Arbeitskopie ist gelungen (Einzelheiten und Prüfsummen: BAUANLEITUNG_MHI2.md, Nachträge). Neue Ankerstellen in dio_manager: CDIOController::init 0x1248a0 (new 0x350 → 0x1248f8, new 0x70 → 0x124918), CDIOManager-Konstruktor 0x142550, Anzeigegröße manager+0x2c4/+0x2c8/+0x2cc/+0x2d0 (0x14d228 ff.), Warteobjekt manager+0x1d4, SI-Dienst-Vtable 0x19cc30 (setup 0x1491ac, notify 0x147bd0 in Platz 15, Thunk-Platz 0x19cc94), Dienstobjekt: Manager +0x74, Client +0x218, Gerät +0x248.
## Empfänger-Brücke, Stand 25.12.2026 ca. 2:00 Uhr (Nachtrag 2, ersetzt die Aussage "bleibt bei Stufe 9 stehen")
- **Gebaut:** Der Bau läuft jetzt über den Bau-Wächter (`bau_waechter.sh`, im Terminal gestartet; Anfrage über `/Volumes/Lexar/qnx-dev/logs/bau_anfrage.txt`, Status in `bau_status.txt`). Letzter Lauf 01:58 Uhr: alle 7 Schritte, Schlussprüfung bestanden, Rückgabewert 0. `bauen_mhi2.sh` gibt jetzt den echten Rückgabewert zurück (vorher immer 0).
- **Gruppe F (Smartphone-Dienst) zugeordnet:** Klasse `CSmartphoneLauncherService`, Vtable 0x19cc30. Platz 0 = init 0x147e68, Platz 1 = setup 0x1491ac, Benachrichtigung = Platz 15 (0x147bd0; bei Luka Platz 14), ihr Thunk `sub r0, r0, #44` in Platz 25 (0x19cc94 → 0x147bc8), Zustand 0x147460, SharedPtr-Zuweisung 0x1157e0. Felder im Dienstobjekt: Manager +0x74 (Luka +112), Client +0x218 und Gerät +0x248 wie bei Luka.
  Unsicher: Dass Platz 15 die Benachrichtigung ist, schließe ich aus dem gleichen Thunk-Abstand 44 und der Form (self, Ereignis 0..5). Was `setup` (Platz 1) auf MHI2 genau tut, ist nicht untersucht.
- **Gruppen G und H (Standort, Now Playing) gibt es auf MHI2 nicht** (kein CIAP2ServiceCinemo). `si_transport.c` hängt sie dort nicht ein; `build_hook.sh` verlangt `si_location_install` nur ohne MHI2-Schalter.
- **Sperre:** Der Resolver löst A bis F auf, meldet aber weiter "ungültig" (Stufe 12), solange nicht `-DDIO_MHI2_BRIDGE_ACTIVE` gesetzt ist. `bauen_mhi2.sh` setzt das nicht. Der gebaute Hook aktiviert die Brücke also nicht.
- **Eingriffe geprüft:** Die Abfänger (kill, interfaceName, operator new, SetDelegate) arbeiten über Aufrufparameter und Rücksprungadresse, nicht über Register. Angepasst: Objektgröße 0x350 statt 0x2f0 in der new-Prüfung. Die Kopierfolge am Anfang von `AirPlayReceiverServerSetDelegate`, die der Schutz vor dem Einhängen vergleicht, ist in Mirkos libairplay.so byte-gleich (0x1c6b8).
- **Test:** `test_dio_symbols_mhi2.c` prüft 33 Adressen (A bis F) auf Mirkos dio_manager: BESTANDEN, gesperrt wie vorgesehen; mit `-DDIO_MHI2_BRIDGE_ACTIVE` gültig.
- **Offen:** Bedeutung von setup/notify auf MHI2 im Detail, CPRX-Protokoll und Start/Stopp-Ablauf der Brücke gegen das MHI2-Programm, Ersatz für Standort und Now Playing, Hook-Rahmen, Java, Installer. Nichts am Gerät gelaufen.

