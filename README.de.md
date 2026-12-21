# PodFlow

[English](README.md) | Deutsch

> [!NOTE]
> **PodFlow ist vibecoded:** Die App wurde im iterativen Dialog und mit KI-Unterstützung – unter anderem GitHub Copilot – entwickelt, getestet und geformt. Sie wächst Schritt für Schritt; die Roadmap zeigt, was erledigt ist und was noch ansteht.

Ein ruhiger, privatsphäreorientierter Podcast-Player. Feeds und Wiedergabestatus bleiben lokal auf deinem Gerät; für Feed-Abruf, Suche und Streaming braucht PodFlow eine Internetverbindung.

## Lizenz

PodFlow steht unter der [Apache License 2.0](LICENSE).

## Was die App gerade schon kann

- **Feeds verwalten:** Podcasts per RSS- oder Atom-URL hinzufügen, abonnieren, aktualisieren, favorisieren und wieder entfernen. Auf der Podcast-Detailseite lässt sich das Abo starten und beenden; Episodendetails führen zurück zum Podcast.
- **Podcasts entdecken:** Über die Apple-iTunes-Suche nach Podcasts suchen und Suchtreffer abonnieren.
- **Folgen organisieren:** Neue, gespeicherte, teilweise gehörte und heruntergeladene Folgen anzeigen. Angefangene Folgen lassen sich als abgespielt markieren; ganze Startseiten-Rubriken können in der gewählten Sortierreihenfolge als Queue abgespielt werden.
- **Lokale Speicherung:** Feeds, Folgen, Einstellungen, Favoriten, Wiedergabefortschritt und Downloads werden lokal gespeichert. Beim Feed-Refresh bleiben der persönliche Status (`is_favorite`, Fortschritt, `is_completed` und Bucket) sowie vorhandene Downloadpfade erhalten.
- **Web-App:** Die responsive Browserversion läuft auf dem Endgerät und speichert Daten in IndexedDB sowie Einstellungen im Browserspeicher. Audio wird gestreamt; Offline-Audiodownloads werden nicht unterstützt. RSS-Feeds müssen Browseranfragen per CORS erlauben.
- **Erster Start und Datenverwaltung:** Bei einer leeren Bibliothek führt ein Onboarding durch die Einrichtung. Ein erweiterter Bereich in den Einstellungen kann alle lokalen Nutzerdaten löschen.
- **Audio abspielen:** Folgen streamen oder Downloads abspielen, Wiedergabe pausieren und fortsetzen, in einer Queue weiterschalten, springen und die Wiedergabegeschwindigkeit ändern. Der Fortschritt wird gespeichert; ein Sleep-Timer ist ebenfalls vorhanden.
- **Offline hören:** Einzelne Folgen herunterladen und Downloads später wieder entfernen.
- **Hintergrundwiedergabe:** Android und iOS sind für Medienbenachrichtigungen und Hintergrundsteuerung eingerichtet.
- **Ansichten anpassen:** Akzentfarbe, Sprache (Deutsch, Säggssch, English (UK), Französisch), Anrede (Du/Sie), Region, Sortierreihenfolge sowie Standard- und Podcast-spezifische Episodenlimits einstellen. Die Überraschungsliste kann deaktiviert und nach Themen, zusätzlichen Podcast-Sprachen und der gewünschten Anzahl (1–50, Standard: 3) konfiguriert werden.
- **Linux-Audio:** Die Linux-Wiedergabe nutzt `just_audio_media_kit` und die Media-Kit-Bibliotheken.
- **Plattformbasis:** Flutter-Desktop-Builds für Windows, Linux und macOS sowie plattformspezifische Integrationen für Android, iOS und iPadOS.

Die Überraschungsliste sucht bei einer Aktualisierung zufällige Podcasts zu den eingestellten Themen in der Haupt- und den gewählten Zusatzsprachen und zeigt jeweils deren neueste Episode. Diese automatisch entdeckten Podcasts erscheinen nicht als normale Abonnements. Cloud-Synchronisierung, Backup/Export und die Anbindung von Drittanbieter-Konten sind ebenfalls noch nicht implementiert.

## Technik

- **Framework:** Flutter
- **Datenbank:** SQLite über `sqflite_common_ffi` auf Desktop und WebAssembly/IndexedDB im Web
- **Feed-Import:** `rss_dart` und `http` für RSS und Atom
- **Audio:** `just_audio`, `just_audio_windows`, `just_audio_media_kit`, `media_kit_libs_linux`, `just_audio_background` und `audio_session`
- **Lokale Dateien und Einstellungen:** `path_provider` auf nativen Plattformen und Browserspeicher im Web

## Starten

Voraussetzung ist das Flutter SDK gemäß `pubspec.yaml`. Für einen Windows-Desktop-Build werden außerdem die Visual-Studio-Buildtools benötigt.

```bash
flutter pub get
flutter run -d windows
```

Zum lokalen Testen der Webversion einmalig die SQLite-WebAssembly-Dateien vorbereiten und anschließend Edge oder Vivaldi verwenden:

```bash
dart run sqflite_common_ffi_web:setup
flutter run -d web-server
```

Die von Flutter ausgegebene localhost-Adresse anschließend in Edge oder Vivaldi öffnen; Google Chrome muss dafür nicht installiert sein.

Die Datenbank gilt nur für den jeweiligen Browser-Origin. Beim Löschen der Website-Daten im Browser werden auch PodFlow-Daten entfernt. Feed-Abrufe können scheitern, wenn der Podcast-Host CORS nicht freigibt.

## Release-Builds

Das [GitHub-Release v1.0.4](https://github.com/R-Win-94/podflow/releases/tag/v1.0.4) enthält Installer für Windows x64/ARM64 sowie Linux-AppImage- und Flatpak-Pakete für x86_64/ARM64. Der GitHub-Pages-Workflow baut die Web-App aus `main` unter [R-Win-94.github.io/podflow](https://r-win-94.github.io/podflow/). Android-Releases benötigen noch einen vom Nutzer bereitgestellten Keystore. Native Apple-Builds sind upstream nicht geplant; ein Community-Fork mit Apple-Developer-Signierung kann sie ergänzen. Details stehen in der [Release-Anleitung](docs/release.md).

## Roadmap

### Release 1 – Veröffentlicht

- [x] Lokalisierung und Onboarding vervollständigen.
- [x] Erste Desktop- und Web-Releases veröffentlichen.

### Release 2 – Veröffentlicht

- [x] Sicherung, Export, Import, Teilen und Update-Suche ergänzen.
- [x] Windows- und Linux-Pakete für die 1.0.x-Reihe veröffentlichen.

### Release 3 – Export- und Update-Korrekturen – Veröffentlicht

- [x] Beim Nutzerdaten-Export zwischen **Teilen** und **Speichern unter** wählen können.
- [x] Beim Programmstart automatisch nach Updates suchen.
- [x] Windows-Autoupdate korrigieren: Bei eingeschalteter automatischer Installation darf kein Browser geöffnet werden.
- [x] Die Option zum automatischen Herunterladen und Installieren ausblenden, wenn die Plattform keine eigenständige automatische Aktualisierung unterstützt.

### Release 4 – Android und echte Charts

- Android-Support einschließlich gemeinsamer Erstellung des Projekt-Keystores.
- Sample-Regionalcharts durch echte Top-100-Podcast-Charts für Land und Sprachraum ersetzen.
- Kleine Regionen in Einstellungen und Onboarding durch Länder ersetzen. Eigene Regionen eingeben wird abgeschafft, stattdessen können Alle Länder der Welt ausgewählt werden mit einer kleinen Suchmaske, damit es schneller geht.  Hinzufügen der 15 wichtigsten Sprachen zur Auswahl und entsprechende Lokalisierungstexte anlegen, die Sprachauswahl im Onboarding ist die gleiche wie in den Einstellungen.

### Release 5 – Drittanbieter-Konten und YouTube

- Optionale Datenspeicherung in Drittanbieter-Konten, beginnend mit Google.
- YouTube-Kanäle und Folgen importieren – mit und ohne YouTube-Anmeldung.
- Bei Anmeldung abonnierte YouTube-Kanäle einzeln als Podcasts auswählbar machen; ohne Videoplayer.

### Release 6 – Informationen und Hilfe

- In-App-„About“-Seite mit Repository-Links, Mitwirkenden sowie PodFlow- und Open-Source-Lizenzen.
- „Hilfe“-Button im Hauptmenü zum GitHub-Wiki.
- Das Wiki bei neuen Funktionen automatisch ergänzen und pflegen.

### Release 7 – Private Synchronisation

- Sichere Peer-to-Peer-Synchronisation über alle Plattformen.
- Onboarding und Einstellungen für P2P-Einrichtung und Datenschutz steuern.

### Release 8 – Personalisierung und Update-Erlebnis

- „Update-Party“ für künftige Releases mit einfacher Übersicht aller Neuerungen.
- Eigene Akzentfarbe in Onboarding und Einstellungen ergänzen.
- Tastaturbedienung, Barrierefreiheit und hohen Kontrast verbessern.

### Laufende Qualitätsplanung

- Automatisierte Update-Prüfung für alle unterstützten Installer.
- Hinzufügen von Video-Support. Dieser kann in den Einstellungen deaktiviert werden um Datenvolumen bzw. Bandbreite zu spraren.
- Breitere Lokalisierung und Übersetzungsprüfung.
- Diagnosen zur Release-Stabilität, Integritätsprüfung von Sicherungen und absturzsichere Wiederherstellung.
