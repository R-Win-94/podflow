import 'package:material_ui/material_ui.dart';
import '../models/app_settings.dart';
import '../state/podflow_controller.dart';
import '../widgets/now_playing_bar.dart';

class SettingsScreen extends StatefulWidget {
  final PodFlowController controller;

  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _customRegionController = TextEditingController();
  String _query = '';

  static const List<String> regionPresets = [
    'SN',
    'DE',
    'the UK',
    'AT',
    'CH',
    'FR',
    'US',
  ];

  static const List<Color> presetColors = [
    Color(0xFF1B8A5A), // Waldgrün
    Color(0xFF006A6A), // Petrol
    Color(0xFF2B5B84), // Stahlblau
    Color(0xFF7A4E2D), // Warmes Braun
    Color(0xFF6B4FA1), // Violett
    Color(0xFF9E3B33), // Rostrot
  ];

  @override
  void dispose() {
    _searchController.dispose();
    _customRegionController.dispose();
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
          ...regionPresets,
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
                        const SizedBox(height: 18),
                        Text(
                          strings.regionLabel,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ...regionPresets.map((region) {
                              final selected = settings.regionCode == region;
                              return ChoiceChip(
                                label: Text(region),
                                selected: selected,
                                onSelected: (_) {
                                  widget.controller.setRegionCode(region);
                                },
                              );
                            }),
                            if (!regionPresets.contains(settings.regionCode))
                              ChoiceChip(
                                label: Text(settings.regionCode),
                                selected: true,
                                onSelected: (_) {},
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _customRegionController,
                                decoration: InputDecoration(
                                  labelText: strings.tr(
                                    'Eigene Region (z. B. SN, Erzgebirge)',
                                  ),
                                  border: const OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: () {
                                final custom =
                                    _customRegionController.text.trim();
                                if (custom.isEmpty) return;
                                widget.controller.setRegionCode(custom);
                                _customRegionController.clear();
                              },
                              child: Text(strings.tr('Setzen')),
                            ),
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
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: presetColors.map((color) {
                            final isSelected = settings.seedColor.toARGB32() ==
                                color.toARGB32();
                            return InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () =>
                                  widget.controller.setSeedColor(color),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: isSelected
                                      ? Border.all(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          width: 3,
                                        )
                                      : null,
                                ),
                                child: isSelected
                                    ? const Icon(
                                        Icons.check,
                                        color: Colors.white,
                                        size: 20,
                                      )
                                    : null,
                              ),
                            );
                          }).toList(),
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
              if (!showLanguageAndFormality &&
                  !showColor &&
                  !showSortOrder &&
                  !showDefaultLimit)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(strings.noSearchResults),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
