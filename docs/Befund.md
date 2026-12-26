# Befund AirPlay-Vergleich, 24.12.2026

Grundlage: libairplay.so aus dem MMI (SHA-256 34503a9f…, stimmt mit der Übergabe überein), Lukas Stand ac6817a (20.12.2026). Alles statisch und nur lesend; am MMI und im Auto nichts geprüft. Rohdaten: airplay_vergleich.txt

## Ergebnis
16 von 23 Vorlagen identisch, 7 abweichend. Die Aussage der Übergabe "nur Adresszahlen verschoben, Prüfung zu streng" gilt **nicht für alle**.

| Funktion | Abweichung in den ersten 16 Bytes | Einordnung |
| --- | --- | --- |
| SessionStart, WriteAudio | nur Literal-Abstände (WriteAudio), Abstände und ein Register (Start) | harmlos am Anfang |
| SessionSetup, TearDown | anderer Prolog (Literale werden früher geladen) | anders übersetzt |
| ScreenProcessFrames | Stackrahmen 0xec statt 0xdc | Code/Struktur anders |
| ScreenSetSecurityInfo | anderer Prolog, Feld 0x1ec statt 0x1e4 | **Struktur anders** |
| _ScreenSetup (intern) | keine eigene Funktion | in SessionSetup eingebaut (Stream-Typ 110): streamConnectionID -> DeriveAESKey -> SetSecurityInfo bei 0x23324 |

## Wichtig: feste Feld-Offsets in Lukas Hook (hook/wireless/media.c)
| Feld | Luka | MHI2 (Disassembly) |
| --- | --- | --- |
| S_EVENT_CLIENT | 704 | 696 |
| S_MAIN | 720 | 712 |
| S_ALT | 2896 | 2888 |
| S_SCREEN | 5140 | 5132 |
| S_SCREEN_LISTEN | 5144 | 5136 (wahrscheinlich) |
| SCREEN_AES_VALID | 484 | 492 |
| AES-Kontext Screen | 200 | 208 |
| SCREEN_HEADER | 72 | 80 (ProcessFrames: screen+0x50) |
| session+702 (wireless_hook.c) | 702 | 694 (abgeleitet aus Byte-Zugriffen 0x2b4/0x2b6) |
| NET_READ, AirTunes-Kontext +244, Verbindung +8 | 20 / 244 / 8 | unverändert |
| NET_MAGIC/NET_FD, Audio-Kontext intern (+4, +16, +32) | | nicht geprüft |

Entwurf: airplay_offsets_mhi2.patch (nicht angewendet, nie gelaufen).

Lockern der Prüfung allein reicht nicht; nötig ist ein MHI2-Profil mit Vorlagen UND Offsets.
Neue Vorlagen: mhi2_airplay_profil.txt. srcvers gefunden: BL 0x1d654, callsite_srcvers=0x1d658. Lukas Muster weicht nur in Literal-Abstand und Sprungweite ab; locate_airplay braucht für MHI2 eigene PRE/POST-Bytes (10339fe50620a0e3011084e0033084e0 / 006050e21a00001a). Zwei Vorlagen (0x31764, 0x6c094) sind als reine 16 Byte nicht eindeutig (per Symbolname unkritisch).

## btstack (Stand 15:15: alle Stellen gefunden)
- Mit zwei angepassten Befehlen löst Lukas resolve_btstack alle 21 Stellen und 13 PLT-Einträge auf, inkl. seiner Gegenprüfung (tools/btstack_mhi2_pruefen.py).
- HOOK 0x120e4c: ldrb r3,[r5,#0x6d0] (Luka #0x764). Init-Funktion ab 0x120b98; alle Zweige laufen zurück auf 0x120e4c.
- EIR_HOOK 0x12e568: strb r0,[r6,#0x3f8] (Luka #0x40c).
- Entwurf: btstack_mhi2.patch (nicht angewendet; ersetzt MHI2Q, gehört in einen eigenen MHI2-Zweig).
- SDK-Felder stichprobenartig gegen die MHI2-Funktionen: Kanal +8/+0xc/+0xe (rf_register, rf_open), Zustand +0x5c, Paket +8/+0xc (rf_send), SDP-Abfrage +8/+0xc (sdp_query) passen. Keine Vollprüfung.
- BELEGT: LOCAL_BD_ADDR_OFFSET 0x1B4C stimmt auf MHI2. HandleCompleteTaskRadioParms (me.c, um 0x1d8c44) macht bei "RadioParms storing BD_ADDR" memcpy(bt+0x1b4c, param+4, 6). Das Symbol bt (0x2e5a64) ist die Struktur, auf die der GOT-Eintrag bt_ctx 0x2d1974 zeigt (GLOB_DAT "bt"). Statisch belegt, nicht zur Laufzeit geprüft.
- Ungeprüft: remDev +0x0c/+0x0d/+0x26, SDP-Antwort +0x30/+0x34, Strukturgrößen.
- Offen: Graft-Blob neu bauen (braucht QNX-Toolchain, Alternative ungeprüft); kein Laufzeittest.

## smartphone_integrator
- Exakte Signaturen (Lukas resolve_si): 2 von 17 (enum_conv 0x16ebac, handler_event 0x12af5c); USB-Re-Arm-Stelle fehlt.
- Zusätzlich mit Ghidra (REA) decompiliert und inhaltlich geprüft – diese Zuordnungen sind durch den erzeugten Code bestätigt, nicht nur durch Byte-Ähnlichkeit:
  - **chk_app_ok 0x167b80** – prüft genau die vier Flags (param+0x318/0x314/0x31c/0x328), passend zu „alle Coding/FEC/method checks“ aus Lukas Doku.
  - **remove_phone 0x1682e0** – entfernt einen Eintrag aus der Geräteliste (Feld +0x180 Anzahl, +0x188 Zeiger) und rückt die übrigen nach; spiegelbildlich zu addDevice.
  - **job_enqueue 0x142fb4** – ruft intern `enqueueJob` aus CMediaActiveObjectMediator auf (Log-String bestätigt), passt zur Namensgebung.
  - Gefunden, aber von Lukas Liste abweichend benannt: **addDevice/upsert 0x16bae8** – prüft vorhandene Geräte-ID, sonst neuer Eintrag (Felder +0x180/+0x184/+0x188 bei MHI2 statt +0x1B8/+0x1BC/+0x1C0 bei Lukas – wieder ein paar Byte versetzt, wie schon bei AirPlay und btstack).
  - **get_state (fuzzy-Kandidat 0x163ae4) verworfen** – an dieser Adresse beginnt laut Ghidra gar keine Funktion; der unscharfe Treffer war falsch. Bleibt offen.
  - carplay_device (0x167da4): Ghidra zeigt dieselbe Listensuche (Zähler +0x180, Zeiger +0x188) und denselben Aufbau wie Lukas Vorlage (`cmp r1,#0`, Rückgabe 1, Zähler/Zeiger bei +0x1b8/+0x1c0). Der Versatz 0x38 passt zu remove_phone, damit wahrscheinlich richtig.
  - **Abgelehnt: 0x16fb10** (unscharfer Kandidat für upsert_commit) – ist der Timer-Manager `startDownTimer`.
  - Offsets sind je Klasse verschieden: Geräteliste −0x38 gegenüber Luka, chk_app_ok-Flags 0x320 statt 0x404 (−0xe4).
  - **publish 0x185b44**: BESTÄTIGT (enthält `updateDiscoveredDevices`-Aufruf bei 0x185b8c; Prolog stimmt in 4 von 10 Wörtern mit Lukas Vorlage überein, Struktur gleich)
  - **prepare 0x182284** und **cleanup 0x182610**: als `CMediaConnectorHandler::prepare/cleanup` belegt (Logzeilen mit den Namen "prepare"/"cleanup" und "Execute %s"; Rolle passt zu Lukas Hook `0x1800B0`/`0x17FC48` bei MHI2Q). Der Anfang unterscheidet sich aber komplett von Lukas Vorlage (zusätzlicher `ldr r3,[r0,#0x38]` und Nullprüfung davor). WICHTIG: Lukas cleanup-Hook verschiebt 16 Byte. Bei MHI2 steht im vierten Befehl ein PC-relatives `ldr`, das sein `check_safe_prologue` ablehnen würde; die Hook-Länge muss für MHI2 geändert werden (prepare: 12 Byte reichen, dort ist es kein PC-relativer Befehl).
  - **record_ctor 0x1680c0**: BESTÄTIGT (Prolog wie Lukas Vorlage, Feldadresse `add r0,#0x20` statt `#0x24`; wird von upsert_commit aufgerufen)
  - **upsert_commit 0x16bae8**: BESTÄTIGT (Anfang `push {r4-sl,lr}; mov r8,r1; ldr r1,[r0,#0x180]` entspricht Lukas `…#0x1b8`; Aufrufer 0x17e178, Aufruf von record_ctor)
  - **upsert 0x17e178**: Kandidat (einziger Aufrufer von upsert_commit, 3600 Byte, in zwei Teilen), Prolog beginnt wie Lukas (push r4-fp,lr), dann zusätzlich vpush und größerer Stack-Rahmen; wahrscheinlich richtig
  - chk_app_dev: 0x167ac8 ABGELEHNT (prüft Bitmaske `tst r1,#8`, nicht den Schalter mit `cmp r1,#3`)
  - Noch ohne Beleg: chk_app_dev, chk_dev_app, listener_dispatch, get_state, USB-Re-Arm.
- Fazit: Die namentlich/strukturell sichersten 5 Stellen sind jetzt belegt (enum_conv, handler_event, chk_app_ok, remove_phone, job_enqueue, dazu addDevice). Für den Rest (prepare, cleanup, connect, publish, record_ctor, upsert_commit, chk_app_dev, chk_dev_app, listener_dispatch, USB-Re-Arm) reicht die Zeit in dieser Sitzung nicht; nötig wäre ein gezielter Blick je Funktion wie oben.
- Wichtig: Alle Struktur-Offsets in `b5_smartphone_integrator` liegen bei MHI2 durchgängig ein paar Byte anders als in Lukas Referenz (MHI2Q) – wie bei AirPlay und btstack. Ein reines Verschieben der Prüfadressen reicht nicht; jede Offset-Konstante muss einzeln nachgezogen werden.

## WLAN-Treiber
- Lukas Patch (deploy/binpatch/wifi_runtime.py) ist laut Kopfzeile ein Latenz-Patch; unbekannte Treiber werden übersprungen (Exit 4).
- MHI2-Treiber: keine .symtab, sein Patcher lehnt ab. Außerdem fehlt /sbin/io-pkt-v6-hc in den MMI-Dateien.
- Einordnung: für einen ersten Funktionstest vermutlich nicht nötig; Wirkung auf Bildruckler unbekannt.

## ipod-drvr-iap2.so
- Lukas iAP2-Dienst ist ein eigener Rust-Daemon (127.0.0.1:57342), gefüttert vom btstack-Graft. In den gelesenen Dokumenten kein Eingriff in den Treiber gefunden (nicht vollständig geprüft).
- iap2.cfg: nur Lightning aktiv, [bluetooth] auskommentiert. Treiber enthält BluetoothiAP2Link- und WiFi-Texte.
- MFi-Zugriff des Daemons über i2c8/0x11 auf der MHI2 noch nicht gegen den Daemon-Code geprüft.

## Labor auf dem Mac
| Voraussetzung | Stand |
| --- | --- |
| Apple Silicon | ja (arm64) |
| Xcode | installiert (Version ungeprüft) |
| Docker | nicht unter /Applications gefunden |
| vphone-launchpad 2.9.2 | nicht unter /Applications gefunden |
| >= 90 GiB frei auf dem Home-Volume, VM 6 Kerne / 6 GB | ungeprüft |
| macOS 15+ | ungeprüft |
| Research Guests (Recovery: csrutil allow-research-guests enable) | ungeprüft |
| Docker-Image qnx65-armv7-toolchain (:latest, :rust) | im durchsuchten Repo-Teil kein Dockerfile/Bezugsweg gefunden |

vphone-cli (Upstream) verlangt laut README zusätzlich gelockerte SIP/AMFI-Einstellungen. Das senkt den Schutz des ganzen Macs; vor jedem Schritt entscheiden, am besten nicht auf dem Alltagsrechner.
QNX-Lizenz: die kostenlose nichtkommerzielle "QNX Everywhere"-Lizenz gilt laut QNX für SDP 8.0, nicht für 6.5. Für 6.5 habe ich keinen freien Bezugsweg gefunden. Bei QNX anfragen (licensing@qnx.com); inoffizielle Sysroots aus dem Netz nicht verwenden.

## Mac-Stand (Ausgabe von Mirko, 24.12.2026 15:06)
- macOS 27.2.1 (26B131), 16 GB RAM, 94 GiB frei (Schwelle des Labors: 90 GiB), SIP aktiv, docker nicht im PATH.
- Research Guests: nicht geprüft.
- Empfehlung: Labor vorerst nicht aufbauen, solange QNX 6.5 ungeklärt ist; statische Analyse fortsetzen.

## Nachtrag 24.12. spät: smartphone_integrator
connect 0x16546c, listener_dispatch 0x165604, get_state 0x163ae8, chk_app_dev 0x167a10, chk_dev_app 0x16774c belegt. Aktueller Stand in MMI_Erkenntnisse.md Abschnitt 6 (ältere Angaben oben sind überholt).

## Nachtrag 24.12. 22:45
Stand in ../MMI_Erkenntnisse.md (Abschnitte 4 und 6). Berichtigung: Der cleanup-Hook braucht keine geänderte Länge (die 16 war der Slot-Abstand). Neu: Datensatz-Aufbau, Controller-Abstände, USB-Re-Arm-Kandidat, Audio-Felder.

## Nachtrag 24.12. Mitternacht
Sicherung vom MMI liegt vor und ist geprüft. Java-Seite untersucht (Linkage, Übersetzungsprobe, Stationstasten-Entwurf). Alles in ../MMI_Erkenntnisse.md, Abschnitt 11.
