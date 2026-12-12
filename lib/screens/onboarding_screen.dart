import 'package:material_ui/material_ui.dart';
import '../state/podflow_controller.dart';
import '../widgets/accent_color_picker.dart';
import 'discover_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final PodFlowController controller;

  const OnboardingScreen({super.key, required this.controller});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _podcastLanguages = [
    'Deutsch',
    'Säggssch',
    'English(UK)',
    'Francais',
    'Español',
    'Italiano',
    'Português',
    'Nederlands',
    '日本語',
  ];

  final PageController _pageController = PageController();
  final TextEditingController _topicController = TextEditingController();
  final List<String> _topics = [];
  final List<String> _languages = [];
  int _page = 0;
  bool _isFinishing = false;
  bool _isImporting = false;

  @override
  void initState() {
    super.initState();
    _topics.addAll(widget.controller.settings.surpriseTopics);
    _languages.addAll(
      widget.controller.settings.surpriseLanguages
          .where((language) => language != widget.controller.settings.language),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _topicController.dispose();
    super.dispose();
  }

  void _addTopic() {
    final topic = _topicController.text.trim();
    if (topic.isEmpty ||
        _topics
            .any((existing) => existing.toLowerCase() == topic.toLowerCase())) {
      return;
    }
    setState(() {
      _topics.add(topic);
      _topicController.clear();
    });
  }

  Future<UserDataImportMode?> _chooseImportMode() async {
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

  Future<void> _restoreFromExport(BuildContext context) async {
    if (_isImporting) return;
    setState(() => _isImporting = true);
    final strings = widget.controller.strings;
    try {
      final import = await widget.controller.pickUserDataImport();
      if (!mounted || import == null) return;

      final mode = widget.controller.hasExistingUserData
          ? await _chooseImportMode()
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

  Future<void> _finish() async {
    setState(() => _isFinishing = true);
    try {
      await widget.controller.completeOnboarding(
        surpriseTopics: _topics,
        surpriseLanguages: _languages
            .where(
                (language) => language != widget.controller.settings.language)
            .toList(),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
      setState(() => _isFinishing = false);
    }
  }

  void _openDiscover() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DiscoverScreen(controller: widget.controller),
      ),
    );
  }

  Future<void> _goNext() async {
    if (_page == 2) {
      await _finish();
      return;
    }
    await _pageController.nextPage(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final strings = widget.controller.strings;
        final settings = widget.controller.settings;
        final pages = [
          _OnboardingPage(
            title: strings.tr('Willkommen bei PodFlow'),
            description: strings.tr(
              'Richte deine Podcast-App ein: Wähle Sprache und Akzentfarbe, passe deine Themen an und finde Podcasts zum Abonnieren.',
            ),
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
                  children: strings.availableLanguages.map((language) {
                    return ChoiceChip(
                      label: Text(strings.languageDisplayName(language)),
                      selected: settings.language == language,
                      onSelected: (_) =>
                          widget.controller.setLanguage(language),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                Text(
                  strings.accentColorLabel,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                AccentColorPicker(
                  selectedColor: settings.seedColor,
                  onColorSelected: widget.controller.setSeedColor,
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  strings.tr('Bereits Daten auf einem anderen Gerät?'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _isImporting
                      ? null
                      : () => _restoreFromExport(context),
                  icon: _isImporting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.restore),
                  label: Text(
                    strings.tr('Wiederherstellung aus Datenexport-Datei'),
                  ),
                ),
              ],
            ),
          ),
          _OnboardingPage(
            title: strings.tr('Deine Podcast-Themen'),
            description: strings.tr(
              'Diese Themen und Sprachen helfen dabei, deine Überraschungsliste zusammenzustellen. Du kannst diesen Schritt auch überspringen.',
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.tr('Themen und Genres'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: _topics
                      .map(
                        (topic) => Chip(
                          label: Text(topic),
                          onDeleted: () =>
                              setState(() => _topics.remove(topic)),
                        ),
                      )
                      .toList(),
                ),
                TextField(
                  controller: _topicController,
                  onSubmitted: (_) => _addTopic(),
                  decoration: InputDecoration(
                    labelText: strings.tr('Thema hinzufügen'),
                    hintText: strings.tr('z. B. Wissenschaft, Geschichte'),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: strings.tr('Hinzufügen'),
                      onPressed: _addTopic,
                      icon: const Icon(Icons.add),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  strings.tr('Weitere Podcast-Sprachen'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: _podcastLanguages
                      .where((language) => language != settings.language)
                      .map((language) {
                    return FilterChip(
                      label: Text(strings.languageDisplayName(language)),
                      selected: _languages.contains(language),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _languages.add(language);
                          } else {
                            _languages.remove(language);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          _OnboardingPage(
            title: strings.tr('Podcasts entdecken'),
            description: strings.tr(
              'Finde Sendungen und abonniere sie jetzt oder später. Deine Abos und der Wiedergabefortschritt bleiben auf diesem Gerät.',
            ),
            child: FilledButton.icon(
              onPressed: _openDiscover,
              icon: const Icon(Icons.search),
              label: Text(strings.discover),
            ),
          ),
        ];

        return Scaffold(
          appBar: AppBar(
            title: Text(strings.tr('Einrichtung')),
            actions: [
              TextButton(
                onPressed: _isFinishing ? null : _finish,
                child: Text(strings.tr('Überspringen')),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: LinearProgressIndicator(
                      value: (_page + 1) / pages.length),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (page) => setState(() => _page = page),
                    children: pages,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (_page > 0)
                        TextButton(
                          onPressed: _isFinishing
                              ? null
                              : () => _pageController.previousPage(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOut,
                                  ),
                          child: Text(strings.tr('Zurück')),
                        )
                      else
                        const SizedBox.shrink(),
                      FilledButton(
                        onPressed: _isFinishing ? null : _goNext,
                        child: Text(
                          _isFinishing
                              ? strings.tr('Wird eingerichtet')
                              : _page == pages.length - 1
                                  ? strings.tr('Einrichtung abschließen')
                                  : strings.tr('Weiter'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  final String title;
  final String description;
  final Widget child;

  const _OnboardingPage({
    required this.title,
    required this.description,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 12),
              Text(description, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 28),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
