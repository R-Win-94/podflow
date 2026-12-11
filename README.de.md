# PodFlow

[English](README.md) | Deutsch

> [!NOTE]
> **PodFlow ist vibecoded:** Die App wurde im iterativen Dialog und mit KI-Unterstützung – unter anderem GitHub Copilot – entwickelt, getestet und geformt. Sie wächst Schritt für Schritt; die Roadmap zeigt, was erledigt ist und was noch ansteht.

Ein ruhiger, privatsphäreorientierter Podcast-Player. Feeds und Wiedergabestatus bleiben lokal auf deinem Gerät; für Feed-Abruf, Suche und Streaming braucht PodFlow eine Internetverbindung.

## Was die App gerade schon kann

- **Feeds verwalten:** Podcasts per RSS- oder Atom-URL hinzufügen, abonnieren, aktualisieren, favorisieren und wieder entfernen. Auf der Podcast-Detailseite lässt sich das Abo starten und beenden; Episodendetails führen zurück zum Podcast.
- **Podcasts entdecken:** Über die Apple-iTunes-Suche nach Podcasts suchen und Suchtreffer abonnieren.
- **Folgen organisieren:** Neue, gespeicherte, teilweise gehörte und heruntergeladene Folgen anzeigen. Angefangene Folgen lassen sich als abgespielt markieren; ganze Startseiten-Rubriken können in der gewählten Sortierreihenfolge als Queue abgespielt werden.
- **Lokale Speicherung:** Feeds, Folgen, Einstellungen, Favoriten, Wiedergabefortschritt und Downloads werden lokal gespeichert. Beim Feed-Refresh bleiben der persönliche Status (`is_favorite`, Fortschritt, `is_completed` und Bucket) sowie vorhandene Downloadpfade erhalten.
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
- **Datenbank:** SQLite über `sqflite_common_ffi`
- **Feed-Import:** `rss_dart` und `http` für RSS und Atom
- **Audio:** `just_audio`, `just_audio_windows`, `just_audio_media_kit`, `media_kit_libs_linux`, `just_audio_background` und `audio_session`
- **Lokale Dateien und Einstellungen:** `path_provider` und lokaler App-Speicher

## Starten

Voraussetzung ist das Flutter SDK gemäß `pubspec.yaml`. Für einen Windows-Desktop-Build werden außerdem die Visual-Studio-Buildtools benötigt.

```bash
flutter pub get
flutter run -d windows
```

## Release-Builds

Das erste GitHub-Release enthält Installer für Windows x64/ARM64 sowie Linux-AppImage- und Flatpak-Pakete für x86_64/ARM64. Android-, macOS-, iOS- und iPadOS-Builds werden zurückgestellt, bis die erforderlichen Signierungs-Secrets und Zertifikate verfügbar sind. Details stehen in der [Release-Anleitung](docs/release.md).

## Roadmap

### Vor Release 1 / Release 1 – Erstes Release

- [x] Lokalisierung vervollständigen und fehlerhafte bzw. uneinheitliche Übersetzungen beheben.
- [x] Eine Onboarding-Seite für neue Nutzerinnen und Nutzer ergänzen.
- [x] Überraschungsliste nach Themen, Sprachen und Podcast-Anzahl konfigurierbar machen.
- PodFlow als erstes Release veröffentlichen.

### Release 2 – Zweites Release

- Sicherungs- und Exportfunktion für lokal gespeicherte Daten ergänzen.
- Zweites Release veröffentlichen.

### Release 3 – Drittes Release

- Netzwerk-Synchronisierung von Nutzerdaten implementieren.
- Drittes Release veröffentlichen.

### Release 4 / Später

- Drittanbieter-Accounts als optionale Möglichkeit zur Synchronisierung integrieren.
