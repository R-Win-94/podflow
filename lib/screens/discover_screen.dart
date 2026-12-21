import 'package:material_ui/material_ui.dart';
import '../models/podcast_feed.dart';
import '../services/podcast_search_service.dart';
import '../state/podflow_controller.dart';
import '../widgets/now_playing_bar.dart';

class DiscoverScreen extends StatefulWidget {
  final PodFlowController controller;
  final String? initialQuery;
  final String? initialChartCountryCode;
  final List<String>? initialChartLanguages;

  const DiscoverScreen({
    super.key,
    required this.controller,
    this.initialQuery,
    this.initialChartCountryCode,
    this.initialChartLanguages,
  });

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final PodcastSearchService _searchService = PodcastSearchService();

  int? _selectedLimit;
  bool _isSearching = false;
  String? _searchError;
  List<PodcastSearchResult> _results = const [];

  static const List<int?> _limitChoices = [1, 3, 5, 10, null];

  @override
  void initState() {
    super.initState();
    _selectedLimit = widget.controller.settings.defaultEpisodeLimit;
    final chartCountry = widget.initialChartCountryCode?.trim() ?? '';
    final chartLanguages = widget.initialChartLanguages ?? const [];
    if (chartCountry.isNotEmpty || chartLanguages.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadCharts(
          countryCode: chartCountry,
          languages: chartLanguages,
        );
      });
      return;
    }
    final startQuery = widget.initialQuery?.trim() ?? '';
    if (startQuery.isNotEmpty) {
      _searchController.text = startQuery;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _runSearch(startQuery);
      });
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    _searchController.dispose();
    _searchService.dispose();
    super.dispose();
  }

  bool _isSubscribed(String feedUrl, List<PodcastFeed> feeds) {
    final normalized = feedUrl.trim().toLowerCase();
    return feeds.any((f) => f.feedUrl.trim().toLowerCase() == normalized);
  }

  Future<void> _addManualFeed() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    final ok = await widget.controller.addOrRefreshFeed(
      url,
      episodeLimit: _selectedLimit,
      applyExplicitLimit: true,
    );
    if (!mounted) return;

    final strings = widget.controller.strings;
    final msg = ok
        ? strings.tr(
            'Feed geladen (Limit: {limit}).',
            params: {
              'limit': strings.episodeLimitLabel(_selectedLimit),
            },
          )
        : (widget.controller.lastFeedError ??
            strings.tr('Feed konnte nicht geladen werden.'));

    if (ok) {
      _urlController.clear();
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  Future<void> _runSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _results = const [];
        _searchError = null;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _searchError = null;
    });

    try {
      final hits = await _searchService.search(
        trimmed,
        countryCode: widget.controller.settings.regionCode,
      );
      if (!mounted) return;
      setState(() {
        _results = hits;
        _isSearching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _searchError = e.toString();
        _isSearching = false;
      });
    }
  }

  Future<void> _loadCharts({
    required String countryCode,
    required List<String> languages,
  }) async {
    setState(() {
      _isSearching = true;
      _searchError = null;
    });
    try {
      final hits = countryCode.isNotEmpty
          ? await _searchService.topPodcastsByCountry(
              countryCode,
              limit: 100,
            )
          : await _searchService.topPodcastsByLanguages(
              languages,
              limit: 100,
            );
      if (!mounted) return;
      setState(() {
        _results = hits;
        _isSearching = false;
        _searchController.text = '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _searchError = e.toString();
        _isSearching = false;
      });
    }
  }

  Future<void> _subscribeResult(PodcastSearchResult item) async {
    final ok = await widget.controller.addOrRefreshFeed(
      item.feedUrl,
      episodeLimit: _selectedLimit,
      applyExplicitLimit: true,
    );
    if (!mounted) return;

    final strings = widget.controller.strings;
    final msg = ok
        ? strings.tr(
            '{title} abonniert (Limit: {limit}).',
            params: {
              'title': item.title,
              'limit': strings.episodeLimitLabel(_selectedLimit),
            },
          )
        : (widget.controller.lastFeedError ??
            strings.tr('Abonnieren fehlgeschlagen.'));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final strings = widget.controller.strings;
        final feeds = widget.controller.feeds;
        final busy = widget.controller.isSyncingFeeds;

        return Scaffold(
          appBar: AppBar(
            title: Text(strings.discover),
          ),
          bottomNavigationBar: NowPlayingBar(controller: widget.controller),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.tr('Direkte RSS- oder Atom-URL'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _urlController,
                              keyboardType: TextInputType.url,
                              onSubmitted: (_) => _addManualFeed(),
                              decoration: const InputDecoration(
                                hintText:
                                    'https://example.com/podcast-feed.xml',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: busy ? null : _addManualFeed,
                            child: Text(strings.tr('Abonnieren & laden')),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        strings.episodeLimitsTitle,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _limitChoices.map((choice) {
                          final selected = _selectedLimit == choice;
                          return ChoiceChip(
                            label: Text(
                              widget.controller.strings
                                  .episodeLimitLabel(choice),
                            ),
                            selected: selected,
                            onSelected: (_) {
                              setState(() => _selectedLimit = choice);
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: _runSearch,
                decoration: InputDecoration(
                  hintText:
                      strings.tr('Podcast suchen (Titel, Thema, Stichwort)...'),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _runSearch('');
                          },
                        ),
                      IconButton(
                        tooltip: strings.tr('Suchen'),
                        icon: const Icon(Icons.arrow_forward),
                        onPressed: () => _runSearch(_searchController.text),
                      ),
                    ],
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              if (_isSearching)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_searchError != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(_searchError!),
                  ),
                )
              else if (_results.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      strings.tr('Per Suche oder RSS-URL Podcasts finden.'),
                    ),
                  ),
                )
              else
                ..._results.map((item) {
                  final subscribed = _isSubscribed(item.feedUrl, feeds);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundImage: item.artworkUrl != null
                            ? NetworkImage(item.artworkUrl!)
                            : null,
                        child: item.artworkUrl == null
                            ? const Icon(Icons.podcasts)
                            : null,
                      ),
                      title: Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        [
                          if (item.author.isNotEmpty) item.author,
                          strings.releaseCycleHint(item.releaseCycleHint),
                        ].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: subscribed
                          ? Chip(
                              avatar: const Icon(Icons.check, size: 16),
                              label: Text(strings.tr('Bereits abonniert')),
                            )
                          : FilledButton.tonal(
                              onPressed:
                                  busy ? null : () => _subscribeResult(item),
                              child: Text(strings.tr('Abonnieren')),
                            ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}
