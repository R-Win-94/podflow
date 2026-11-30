# PodFlow

[English](README.en.md) | Deutsch

> [!NOTE]
> **PodFlow ist vibecoded:** Die App wurde im iterativen Dialog und mit KI-Unterstützung – unter anderem GitHub Copilot – entwickelt, getestet und geformt. Sie wächst Schritt für Schritt; die Roadmap zeigt, was erledigt ist und was noch ansteht.

Ein ruhiger, privatsphäreorientierter Podcast-Player. Feeds und Wiedergabestatus bleiben lokal auf deinem Gerät; für Feed-Abruf, Suche und Streaming braucht PodFlow eine Internetverbindung.

## Was die App gerade schon kann

- **Feeds verwalten:** Podcasts per RSS- oder Atom-URL hinzufügen, abonnieren, aktualisieren, favorisieren und wieder entfernen.
- **Podcasts entdecken:** Über die Apple-iTunes-Suche nach Podcasts suchen und Suchtreffer abonnieren.
- **Folgen organisieren:** Neue, gespeicherte, teilweise gehörte und heruntergeladene Folgen anzeigen. Folgen lassen sich favorisieren oder in eine manuelle Überraschungsliste verschieben.
- **Lokale Speicherung:** Feeds, Folgen, Einstellungen, Favoriten, Wiedergabefortschritt und Downloads werden lokal gespeichert. Beim Feed-Refresh bleiben der persönliche Status (`is_favorite`, Fortschritt, `is_completed` und Bucket) sowie vorhandene Downloadpfade erhalten.
- **Audio abspielen:** Folgen streamen oder Downloads abspielen, Wiedergabe pausieren und fortsetzen, in einer Queue weiterschalten, springen und die Wiedergabegeschwindigkeit ändern. Der Fortschritt wird gespeichert; ein Sleep-Timer ist ebenfalls vorhanden.
- **Offline hören:** Einzelne Folgen herunterladen und Downloads später wieder entfernen.
- **Hintergrundwiedergabe:** Android und iOS sind für Medienbenachrichtigungen und Hintergrundsteuerung eingerichtet.
- **Ansichten anpassen:** Akzentfarbe, Sprache (Deutsch, Säggssch, English (UK), Französisch), Anrede (Du/Sie), Region, Sortierreihenfolge sowie Standard- und Podcast-spezifische Episodenlimits einstellen.
- **Plattformbasis:** Flutter mit einer Windows-Desktop-Implementierung für Audio und SQLite; außerdem sind plattformspezifische Integrationen für Android und iOS vorhanden.

Die Überraschungsliste ist derzeit nur ein manuell befüllbarer Bucket. Eine zufällige Episodenauswahl passend zur Sprache der Nutzerinnen und Nutzer gibt es noch nicht. Cloud-Synchronisierung, Backup/Export und die Anbindung von Drittanbieter-Konten sind ebenfalls noch nicht implementiert.

## Technik

- **Framework:** Flutter
- **Datenbank:** SQLite über `sqflite_common_ffi`
- **Feed-Import:** `rss_dart` und `http` für RSS und Atom
- **Audio:** `just_audio`, `just_audio_windows`, `just_audio_background` und `audio_session`
- **Lokale Dateien und Einstellungen:** `path_provider` und lokaler App-Speicher

## Starten

Voraussetzung ist das Flutter SDK gemäß `pubspec.yaml`. Für einen Windows-Desktop-Build werden außerdem die Visual-Studio-Buildtools benötigt.

```bash
flutter pub get
flutter run -d windows
```

## Roadmap

### Vor Release 1 / Release 1 – Erstes Release

- [x] Lokalisierung vervollständigen und fehlerhafte bzw. uneinheitliche Übersetzungen beheben.
- Eine Onboarding-Seite für neue Nutzerinnen und Nutzer ergänzen.
- Die aktuelle Überraschungsliste aus der Oberfläche ausblenden. Sie soll später die Basis für zufällige Episoden in der eingestellten Sprache bilden.
- PodFlow als erstes Release veröffentlichen.

### Release 2 – Zweites Release

- Sicherungs- und Exportfunktion für lokal gespeicherte Daten ergänzen.
- Zweites Release veröffentlichen.

### Release 3 – Drittes Release

- Netzwerk-Synchronisierung von Nutzerdaten implementieren.
- Drittes Release veröffentlichen.

### Release 4 / Später

- Drittanbieter-Accounts als optionale Möglichkeit zur Synchronisierung integrieren.
