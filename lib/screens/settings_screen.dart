import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import '../models/app_settings.dart';
import '../models/country_catalog.dart';
import '../state/podflow_controller.dart';
import '../widgets/accent_color_picker.dart';
import '../widgets/now_playing_bar.dart';

class SettingsScreen extends StatefulWidget {
  final PodFlowController controller;

  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _surpriseTopicController =
      TextEditingController();
  final TextEditingController _surpriseCountController =
      TextEditingController();
  final FocusNode _surpriseCountFocus = FocusNode();
  String _query = '';
  bool _isExporting = false;
  bool _isImporting = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_syncSurpriseCount);
    _syncSurpriseCount();
  }

  void _syncSurpriseCount() {
    if (_surpriseCountFocus.hasFocus) return;
    final count = widget.controller.settings.surprisePodcastCount.toString();
    if (_surpriseCountController.text != count) {
      _surpriseCountController.text = count;
    }
  }

  void _addSurpriseTopic() {
    final topic = _surpriseTopicController.text.trim();
    if (topic.isEmpty) return;
    widget.controller.setSurpriseTopics([
      ...widget.controller.settings.surpriseTopics,
      topic,
    ]);
    _surpriseTopicController.clear();
  }

  Future<void> _confirmClearAllData(BuildContext context) async {
    final strings = widget.controller.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.tr('Alle Nutzerdaten löschen?')),
        content: Text(
          strings.tr(
            'Abos, Folgen, Einstellungen, Wiedergabefortschritt und Downloads werden unwiderruflich gelöscht.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.tr('Abbrechen')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.tr('Alle Daten löschen')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.controller.clearAllUserData();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(strings.tr('Alle Nutzerdaten wurden gelöscht.'))),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${strings.tr('Löschen fehlgeschlagen.')}: $error',
          ),
        ),
      );
    }
  }

  Future<void> _exportUserData(BuildContext context) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    final strings = widget.controller.strings;
    try {
      final action = await showModalBottomSheet<String>(
        context: context,
        builder: (sheetContext) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!kIsWeb)
                ListTile(
                  leading: const Icon(Icons.share),
                  title: Text(strings.tr('Teilen')),
                  onTap: () => Navigator.pop(sheetContext, 'share'),
                ),
              ListTile(
                leading: const Icon(Icons.save_alt),
                title: Text(
                  strings.tr(
                    kIsWeb
                        ? 'Speichern unter'
                        : defaultTargetPlatform == TargetPlatform.android
                            ? 'Exportordner auswählen'
                            : 'Speichern unter',
                  ),
                ),
                onTap: () => Navigator.pop(sheetContext, 'save'),
              ),
            ],
          ),
        ),
      );
      if (action == null) return;
      if (action == 'share') {
        await widget.controller.shareUserData();
      } else {
        await widget.controller.saveUserData();
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.tr('Nutzerdaten-Export wurde erstellt.')),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${strings.tr('Nutzerdaten-Export fehlgeschlagen.')}: $error',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<UserDataImportMode?> _chooseImportMode(
    BuildContext context,
  ) async {
    final strings = widget.controller.strings;
    return showDialog<UserDataImportMode>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.tr('Bestehende Daten behandeln')),
        content: Text(
          strings.tr(
            'Die importierten Daten können bestehende Daten ersetzen oder mit ihnen zusammengeführt werden.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.tr('Abbrechen')),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(dialogContext).pop(
              UserDataImportMode.merge,
            ),
            child: Text(strings.tr('Zusammenführen')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(
              UserDataImportMode.replace,
            ),
            child: Text(strings.tr('Ersetzen')),
          ),
        ],
      ),
    );
  }

  Future<void> _importUserData(BuildContext context) async {
    if (_isImporting) return;
    setState(() => _isImporting = true);
    final strings = widget.controller.strings;
    try {
      final import = await widget.controller.pickUserDataImport();
      if (!context.mounted || import == null) return;

      final mode = widget.controller.hasExistingUserData
          ? await _chooseImportMode(context)
          : UserDataImportMode.replace;
      if (!context.mounted || mode == null) return;

      await widget.controller.importUserData(import, mode);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            strings.tr('Nutzerdaten wurden wiederhergestellt.'),
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${strings.tr('Wiederherstellung fehlgeschlagen.')}: $error',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncSurpriseCount);
    _searchController.dispose();
    _surpriseTopicController.dispose();
    _surpriseCountController.dispose();
    _surpriseCountFocus.dispose();
    super.dispose();
  }

  bool _matches(List<String> terms) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return terms.any((t) => t.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final settings = widget.controller.settings;
        final strings = widget.controller.strings;

        final showLanguageAndFormality = _matches([
          'sprache',
          'language',
          'mundart',
          'anrede',
          'du',
          'sie',
          'persönlich',
          'förmlich',
          'region',
          'gebiet',
          'sachsen',
          'sn',
          'de',
          'uk',
          ...strings.availableLanguages,
          settings.regionCode,
          strings.languageLabel,
          strings.formalityLabel,
          strings.regionLabel,
        ]);

        final showColor = _matches([
          'farbe',
          'akzent',
          'color',
          'design',
          'theme',
          'material',
          strings.accentColorLabel,
        ]);

        final showDefaultLimit = _matches([
          'standard',
          'episoden',
          'episodenlimit',
          'limit',
          'folgen',
          'episodes',
          'sendung',
          'podcast',
          'speicher',
          strings.defaultEpisodeLimitTitle,
          strings.defaultEpisodeLimitHint,
        ]);

        final showSortOrder = _matches([
          'sortierung',
          'reihenfolge',
          'datum',
          'erscheinungsdatum',
          'neu',
          'alt',
          'sort',
        ]);

        final showSurprise = _matches([
          'überraschungsliste',
          'überraschung',
          'surprise',
          'thema',
          'themen',
          'genre',
          'podcast',
          'zufällig',
          'sprache',
          'anzahl',
          ...settings.surpriseTopics,
          ...settings.surpriseLanguages,
          'Überraschungsliste',
        ]);
        final showUpdates = widget.controller.updateSearchSupported &&
            _matches([
              'update',
              'updates',
              'aktualisierung',
              'aktualisieren',
              'version',
              'github',
              'automatisch',
            ]);

        return Scaffold(
          appBar: AppBar(
            title: Text(strings.settings),
          ),
          bottomNavigationBar: NowPlayingBar(controller: widget.controller),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: strings.searchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              if (widget.controller.lastFeedError != null)
                Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      widget.controller.lastFeedError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ),
              if (showLanguageAndFormality)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.languageLabel,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: strings.availableLanguages.map((lang) {
                            final selected = settings.language == lang;
                            return ChoiceChip(
                              label: Text(strings.languageDisplayName(lang)),
                              selected: selected,
                              onSelected: (_) {
                                widget.controller.setLanguage(lang);
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          strings.formalityLabel,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        SegmentedButton<FormalityStyle>(
                          segments: [
                            ButtonSegment(
                              value: FormalityStyle.personalDu,
                              label: Text(strings.personalDuLabel),
                            ),
                            ButtonSegment(
                              value: FormalityStyle.formalSie,
                              label: Text(strings.formalSieLabel),
                            ),
                          ],
                          selected: {settings.formality},
                          onSelectionChanged: (selection) {
                            widget.controller.setFormality(selection.first);
                          },
                        ),
                        if (settings.language == 'Deutsch') ...[
                          const SizedBox(height: 18),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(strings.tr('Sächsischer Dialekt')),
                            subtitle: Text(
                              strings.tr(
                                'Nutzt die Säggssch-Texte für die deutsche Oberfläche.',
                              ),
                            ),
                            value: settings.saxonDialect,
                            onChanged: widget.controller.setSaxonDialect,
                          ),
                        ],
                        const SizedBox(height: 18),
                        Text(
                          strings.regionLabel,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Autocomplete<PodFlowCountry>(
                          optionsBuilder: (textEditingValue) {
                            final query = textEditingValue.text.toLowerCase();
                            return podFlowCountries.where((country) {
                              final name =
                                  country.nameForLanguage(settings.language);
                              return query.isEmpty ||
                                  name.toLowerCase().contains(query) ||
                                  country.code.toLowerCase().contains(query);
                            });
                          },
                          displayStringForOption: (country) =>
                              '${country.nameForLanguage(settings.language)} (${country.code})',
                          onSelected: (country) {
                            widget.controller.setRegionCode(country.code);
                          },
                          fieldViewBuilder:
                              (context, controller, focusNode, onSubmitted) {
                            final selected =
                                podFlowCountryForCode(settings.regionCode);
                            if (controller.text.isEmpty && selected != null) {
                              controller.text =
                                  '${selected.nameForLanguage(settings.language)} (${selected.code})';
                            }
                            return TextField(
                              controller: controller,
                              focusNode: focusNode,
                              decoration: InputDecoration(
                                labelText: strings.tr('Land suchen'),
                                border: const OutlineInputBorder(),
                                suffixIcon: const Icon(Icons.search),
                              ),
                              onSubmitted: (_) => onSubmitted(),
                            );
                          },
                        ),
                        const SizedBox(height: 18),
                        Text(
                          strings.tr('Weitere Sprachen'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            FilterChip(
                              label: Text(
                                '${strings.languageDisplayName(chartLanguageForUiLanguage(settings.language))} (${strings.tr('Muttersprache')})',
                              ),
                              selected: true,
                              onSelected: null,
                            ),
                            ...podFlowChartLanguages
                                .where((language) =>
                                    language !=
                                    chartLanguageForUiLanguage(
                                        settings.language))
                                .map((language) {
                              final selected =
                                  settings.chartLanguages.contains(language);
                              return FilterChip(
                                label:
                                    Text(strings.languageDisplayName(language)),
                                selected: selected,
                                onSelected: (enabled) {
                                  final languages = [
                                    ...settings.chartLanguages,
                                  ];
                                  if (enabled) {
                                    languages.add(language);
                                  } else {
                                    languages.remove(language);
                                  }
                                  widget.controller
                                      .setChartLanguages(languages);
                                },
                              );
                            }),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              if (showColor)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.accentColorLabel,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        AccentColorPicker(
                          selectedColor: settings.seedColor,
                          onColorSelected: widget.controller.setSeedColor,
                        ),
                      ],
                    ),
                  ),
                ),
              if (showSortOrder)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings
                              .tr('Standard-Sortierung nach Erscheinungsdatum'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        SegmentedButton<bool>(
                          segments: [
                            ButtonSegment<bool>(
                              value: true,
                              label: Text(strings.tr('Neu zuerst')),
                            ),
                            ButtonSegment<bool>(
                              value: false,
                              label: Text(strings.tr('Alt zuerst')),
                            ),
                          ],
                          selected: {settings.sortNewestFirst},
                          onSelectionChanged: (sel) {
                            widget.controller.setSortNewestFirst(sel.first);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              if (showDefaultLimit)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.defaultEpisodeLimitTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          strings.defaultEpisodeLimitHint,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [null, 1, 3, 5, 10].map((choice) {
                            final selected =
                                settings.defaultEpisodeLimit == choice;
                            return ChoiceChip(
                              label: Text(strings.episodeLimitLabel(choice)),
                              selected: selected,
                              onSelected: (_) {
                                widget.controller
                                    .setDefaultEpisodeLimit(choice);
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              if (showSurprise)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(strings.tr('Überraschungsliste')),
                          subtitle: Text(
                            strings.tr(
                              'Zufällige Podcasts passend zu deinen Themen und Sprachen anzeigen.',
                            ),
                          ),
                          value: settings.surpriseListEnabled,
                          onChanged: widget.controller.setSurpriseListEnabled,
                        ),
                        if (settings.surpriseListEnabled) ...[
                          const SizedBox(height: 12),
                          Text(
                            strings.tr('Themen und Genres'),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: settings.surpriseTopics
                                .map(
                                  (topic) => Chip(
                                    label: Text(topic),
                                    onDeleted: () {
                                      widget.controller.setSurpriseTopics(
                                        settings.surpriseTopics
                                            .where((item) => item != topic)
                                            .toList(),
                                      );
                                    },
                                  ),
                                )
                                .toList(),
                          ),
                          TextField(
                            controller: _surpriseTopicController,
                            onSubmitted: (_) => _addSurpriseTopic(),
                            decoration: InputDecoration(
                              labelText: strings.tr('Thema hinzufügen'),
                              hintText: strings.tr(
                                'z. B. Wissenschaft, Geschichte',
                              ),
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                tooltip: strings.tr('Hinzufügen'),
                                onPressed: _addSurpriseTopic,
                                icon: const Icon(Icons.add),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          TextField(
                            controller: _surpriseCountController,
                            focusNode: _surpriseCountFocus,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onSubmitted: (value) {
                              final count = int.tryParse(value);
                              _surpriseCountFocus.unfocus();
                              if (count != null && count >= 1 && count <= 50) {
                                widget.controller
                                    .setSurprisePodcastCount(count);
                              } else {
                                _syncSurpriseCount();
                              }
                            },
                            decoration: InputDecoration(
                              labelText: strings.tr(
                                'Anzahl zufälliger Podcasts (1–50)',
                              ),
                              helperText: strings.tr(
                                'Standard: 3. Mit Enter bestätigen.',
                              ),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              if (showUpdates)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.tr('Updates'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: settings.updateCheckEnabled,
                          title: Text(
                            strings.tr('Automatisch nach Updates suchen'),
                          ),
                          onChanged: widget.controller.setUpdateCheckEnabled,
                        ),
                        if (widget.controller.updateAutoInstallSupported)
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: settings.updateAutoInstall,
                            title: Text(
                              strings.tr(
                                'Updates automatisch herunterladen und installieren',
                              ),
                            ),
                            subtitle: Text(
                              strings.tr(
                                'Sonst wirst du nur über die verfügbare neue Version benachrichtigt.',
                              ),
                            ),
                            onChanged: settings.updateCheckEnabled
                                ? widget.controller.setUpdateAutoInstall
                                : null,
                          ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: () async {
                            await widget.controller.checkForUpdate(
                              showNoUpdate: true,
                            );
                            if (!context.mounted) return;
                            final update = widget.controller.availableUpdate;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  update == null
                                      ? strings.tr(
                                          'PodFlow ist auf dem neuesten Stand.',
                                        )
                                      : strings.tr(
                                          'Neue Version {version} ist verfügbar.',
                                          params: {'version': update.version},
                                        ),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.system_update),
                          label: Text(strings.tr('Jetzt nach Updates suchen')),
                        ),
                        if (widget.controller.availableUpdate != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: OutlinedButton.icon(
                              onPressed: widget.controller.openAvailableUpdate,
                              icon: const Icon(Icons.open_in_new),
                              label: Text(
                                strings.tr('Neue Version öffnen'),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              if (!showLanguageAndFormality &&
                  !showColor &&
                  !showSortOrder &&
                  !showDefaultLimit &&
                  !showSurprise &&
                  !showUpdates)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(strings.noSearchResults),
                  ),
                ),
              ExpansionTile(
                title: Text(strings.tr('Erweitert')),
                leading: const Icon(Icons.tune),
                children: [
                  ListTile(
                    leading: _isExporting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.archive_outlined),
                    title: Text(strings.tr('Nutzerdaten exportieren')),
                    subtitle: Text(
                      strings.tr(
                        'Einstellungen, Abos, Episoden und Offline-Downloads als ZIP speichern.',
                      ),
                    ),
                    onTap: _isExporting ? null : () => _exportUserData(context),
                  ),
                  ListTile(
                    leading: _isImporting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.restore),
                    title: Text(
                      strings.tr('Wiederherstellung aus Datenexport-Datei'),
                    ),
                    subtitle: Text(
                      strings.tr(
                        'Nutzerdaten aus einer zuvor erstellten ZIP-Datei importieren.',
                      ),
                    ),
                    onTap: _isImporting ? null : () => _importUserData(context),
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.delete_forever,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    title: Text(strings.tr('Alle Nutzerdaten löschen')),
                    subtitle: Text(
                      strings.tr(
                        'Löscht Abos, Episoden, Einstellungen und Offline-Downloads.',
                      ),
                    ),
                    onTap: () => _confirmClearAllData(context),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
