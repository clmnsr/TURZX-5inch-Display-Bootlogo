# TURZX Bootlogo Tool – Windows

**Version 1.0 · Experimentell · Deutsch**

Dieses PowerShell-Tool ersetzt das erste, im SPI-Flash gespeicherte Bootlogo eines kompatiblen TURZX-5-Zoll-Displays. Es verändert nicht gezielt das spätere Album-Startbild. Der Zugang erfolgt über eine microSD-Karte und den Allwinner-FEL-Modus, ohne Löten, UART, SSH oder ADB.

## 1. Sicherheit und Kompatibilität

**Benutzung auf eigene Gefahr.** Ein Fehler beim Flashen, eine Stromunterbrechung oder ein falscher Datenträger kann Datenverlust oder ein unbrauchbares Display verursachen. Nur eigene Geräte bearbeiten. Die microSD-Karte wird überschrieben. Das vollständige Skript wurde noch nicht auf einem frisch installierten Windows durchgetestet; der manuelle FEL-Zugang und das Auslesen wurden am Referenzgerät erfolgreich erprobt.

| Merkmal | Unterstütztes Referenzlayout |
|---|---|
| Display | TURZX 5 Zoll, 800 × 480 |
| Referenzfirmware | chs_5inch.dev1_rom1.88 |
| SoC | Allwinner F1C100s/F1C200s, ID 00001663 |
| FEL USB-ID | 1F3A:EFE8 |
| Flash | Winbond SPI-NOR, Modell-ID 40h, 16 MiB |
| Bootlogo | Offset 0x080000, Länge 0x178000 (1.540.096 Byte) |
| Ende (exklusiv) | 0x1F8000 |
| Bildformat | BMP, 800 × 480, 32 Bit, unkomprimiert, Pixeloffset 54 |

Andere Modelle, NAND-Flash, andere Kapazitäten und abweichende Partitionslayouts sind nicht freigegeben. Die Firmwarebezeichnung allein garantiert keine Kompatibilität. Das Tool prüft konkrete Layoutmerkmale, aber nicht jede mögliche Hardwarevariante.

## 2. Voraussetzungen

- Windows 10 oder 11 x64, Windows PowerShell 5.1, Administratorrechte.
- Internetzugang, USB-Datenkabel, microSD-Karte ohne wichtige Daten (8 GB am Referenzgerät), Kartenleser.
- Zugriff auf den microSD-Steckplatz des Displays; gegebenenfalls Gehäuse vorsichtig öffnen.
- `TURZX_Bootlogo_Tool.ps1` und ein eigenes PNG-, JPG-, JPEG- oder BMP-Bild.
- Ausreichend freier Speicherplatz (mindestens 200 MB empfohlen).

Das Tool lädt FEL-Bootloader und sunxi-tools automatisch herunter. Win32 Disk Imager und Zadig werden bei Bedarf manuell installiert; das Skript öffnet die jeweiligen Webseiten. Keine TURZX-Software oder Python erforderlich.

## 3. Start

Speichere das Skript im Downloads-Ordner. Öffne **Windows PowerShell als Administrator** und führe aus:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
cd "$env:USERPROFILE\Downloads"
.\TURZX_Bootlogo_Tool.ps1
```

Die Richtlinienänderung gilt nur für diese Sitzung. Prüfe das Skript und seine Downloadquellen vor der Ausführung. Das Tool verwendet den tatsächlichen Windows-Desktop-Pfad, nicht einen fest codierten Benutzernamen.

## 4. Geführter Ablauf

1. `N` für ein neues Logo oder `R` für die Wiederherstellung wählen.
2. Das Tool erstellt Arbeitsordner, lädt Dateien herunter, prüft den Bootloader-Header `eGON.BT0` und erzeugt ein 16-MiB-SD-Image mit Bootloader an Byteoffset 8192.
3. Display und andere FEL-Geräte abziehen. Leere microSD am PC anschließen. ENTER drücken. Die Datenträgerliste dient zur Orientierung; das Skript wählt keinen Datenträger automatisch.
4. Bei bereits vorbereiteter FEL-Karte `JA` eingeben. Sonst Win32 Disk Imager installieren und als Administrator starten. Das angezeigte `TURZX_FEL.img` auswählen, ausschließlich die microSD anhand Größe und Laufwerksbuchstabe identifizieren und **Write** drücken. Alle Daten der Karte gehen verloren. Windows-Formatierungsaufforderungen danach abbrechen. Rufus kann dieses Image ablehnen.
5. Karte sicher entfernen, in das ausgeschaltete Display einsetzen, USB anschließen und ENTER drücken. Ein schwarzer Bildschirm ist im FEL-Modus normal.
6. Falls der Treiber fehlt: Zadig als Administrator starten, `Options > List All Devices` wählen. Ausschließlich USB-ID `1F3A EFE8` auswählen (eventuell Unknown Device #1), Zieltreiber WinUSB installieren. Keine anderen USB-Treiber ersetzen. ENTER drücken.
7. Das Tool verlangt genau ein FEL-Gerät, prüft SoC und Flashchip und liest den gesamten Flash zweimal aus. Beide Dateien müssen 16 MiB groß sein und dieselbe SHA256-Prüfsumme haben.
8. Partitionstabelle und BMP-Header werden geprüft. Bei Abweichungen bricht das Tool ab. Die bisherige Bootlogo-Partition wird separat gesichert.
9. Im Modus N Bild auswählen. Es wird proportional auf schwarzem Hintergrund zentriert, ohne Verzerrung; vorhandene Bildränder bleiben erhalten. Die Vorschau wird geöffnet. Im Modus R stattdessen das vollständige Original-Backup desselben Displays auswählen.
10. Vorschau und Backup kontrollieren. Nur wenn alles stimmt, exakt `FLASH` eingeben. Jede andere Eingabe beendet den Vorgang ohne Flash-Schreibbefehl. Das Tool liest die alte Partition nochmals und vergleicht sie vor dem Schreiben.
11. Während des Schreibens USB, Strom und microSD nicht trennen. Danach liest das Tool den gesamten Flash erneut aus und vergleicht ihn mit dem erwarteten Gesamtimage per SHA256.
12. Erst nach erfolgreicher Verifikation USB abziehen, microSD entfernen, USB wieder anschließen und das erste Bootlogo beobachten.

## 5. Dateien und Sicherungen

Arbeitsordner: `Desktop\TURZX_FEL_Tool`. Downloads liegen unter `tools`, jeder Lauf in einem eigenen `Run_YYYYMMDD_HHMMSS_fff`-Ordner.

| Datei | Bedeutung |
|---|---|
| log.txt | PowerShell-Protokoll |
| Flash_Original.bin | Vollständiger Flash vor dem jeweiligen Lauf |
| Flash_Verification.bin | Zweite Sicherung zur Kontrolle |
| Bootlogo_Original.bin | Bisherige Bootlogo-Partition |
| Preview.png | Bildvorschau (Modus N) |
| Bootlogo_New.bin | Vorbereitete Zielpartition |
| Before_Write.bin | Kontrollauslesung vor dem Schreiben |
| Flash_After.bin | Vollständiger Flash nach dem Schreiben |
| Flash_Expected.bin | Erwarteter vollständiger Flash |

Die Dateien entstehen schrittweise. Bewahre insbesondere das erste unveränderte vollständige Backup zusätzlich auf einem anderen Datenträger auf. Spätere Läufe sichern den dann aktuellen Zustand, nicht zwingend das Werkslogo. Backups können gerätespezifische Daten enthalten; nicht öffentlich teilen.

## 6. Wiederherstellung

Starte das Tool erneut, wähle `R` und verwende die FEL-Karte. Wähle das ursprüngliche vollständige `Flash_Original.bin` **dieses Displays**. Das Tool prüft Layout und den Bereich vor der Bootlogo-Partition sowie Header und Partitionsrest. Nach Bestätigung mit `FLASH` schreibt es nur die Bootlogo-Partition zurück und verifiziert den gesamten Flash.

Dies ist keine vollständige Firmware-Reparatur. Wenn das aktuelle Layout beschädigt ist, kann auch der Wiederherstellungsmodus abbrechen. Bei einem Fehler nach Schreibbeginn FEL-Karte eingesteckt lassen, Backup und Log sichern und keine weiteren Schreibbefehle auf Verdacht ausführen. Die Wiederherstellung wurde nicht praktisch validiert.

## 7. Fehlerbehebung

| Problem | Vorgehen |
|---|---|
| Skriptstart verweigert | Windows PowerShell 5.1 als Administrator öffnen; Prozessrichtlinie wie oben setzen. |
| Download fehlgeschlagen | Internet, Proxy und URLs prüfen; unvollständige `.partial`-Dateien im tools-Ordner entfernen und neu starten. |
| Rufus lehnt Image ab | Win32 Disk Imager verwenden. |
| Windows will SD formatieren | Abbrechen; die Karte enthält ein Rohimage. |
| Normales TURZX-Logo erscheint | SD-Image, Kartensitz und Kaltstart prüfen; SD-Boot ist nicht für jede Platine garantiert. |
| FEL-Gerät fehlt | USB-Datenkabel, Anschluss und Karte prüfen; andere FEL-Geräte abziehen. |
| FEL-Gerät Status Error | Zadig/WinUSB für exakt 1F3A:EFE8 prüfen. |
| SoC, Flash oder Layout abweichend | Nicht fortfahren; keine Prüfungen umgehen. |
| Backups unterscheiden sich | Nicht flashen; Verbindung prüfen und erneut sichern. |
| Verifikation nach Schreiben scheitert | FEL-Karte eingesteckt lassen; Log und Backups sichern. |
| Neues Logo erscheint nicht | Erstes und späteres Album-Logo unterscheiden; bei Bedarf Wiederherstellung prüfen. |

## 8. Technische Details und Grenzen

Das Tool ersetzt die BMP-Pixeldaten in Bottom-up-Reihenfolge (BGRA, Alpha 255) und erhält die ersten 54 Headerbytes sowie den Rest ab Byte 1.536.054 der Partition. Der BMP-Dateigrößenwert im Referenzheader beträgt 1.536.056 Byte. Es schreibt ausschließlich den vorgesehenen Partitionsbereich und prüft anschließend das Gesamtimage. Eine erfolgreiche SHA256-Prüfung bestätigt die Bytes, nicht die tatsächliche Bildanzeige oder zukünftige Bootfähigkeit.

Die Downloads werden nicht anhand fest hinterlegter kryptografischer Herstellerprüfsummen authentifiziert; vorhandene Downloads werden wiederverwendet. Der Windows-Build stammt von einem Drittanbieter. Die Skriptoberfläche ist deutsch, auch bei Nutzung der englischen README. Es gibt keine Garantie für automatischen Wiederanlauf nach Fehlern oder eine vollständige Firmware-Wiederherstellung.

## 9. Quellen und Werkzeuge

- sunxi-tools: https://github.com/linux-sunxi/sunxi-tools
- FEL-Bootloader: https://raw.githubusercontent.com/linux-sunxi/sunxi-tools/master/bin/fel-sdboot.sunxi
- Windows-Build: https://github.com/eperie/build-scripts/releases/download/v1.3/sunxi-tools-mingw64-530adfa.zip
- Win32 Disk Imager: https://sourceforge.net/projects/win32diskimager/
- Zadig: https://zadig.akeo.ie/

Die Links entsprechen den im Skript verwendeten Quellen; ihre aktuelle Erreichbarkeit wurde für diese README nicht erneut geprüft. Drittanbieterprogramme unterliegen ihren jeweiligen Lizenzen. Das Tool ist ein experimentelles, inoffizielles Projekt und nicht mit TURZX oder NZXT verbunden.
