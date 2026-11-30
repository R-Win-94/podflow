import 'package:material_ui/material_ui.dart';
import '../models/episode_item.dart';
import '../state/podflow_controller.dart';
import '../widgets/episode_tile.dart';
import 'discover_screen.dart';
import 'episode_detail_screen.dart';
import 'settings_screen.dart';
import 'subscriptions_screen.dart';
import '../widgets/now_playing_bar.dart';

class HomeScreen extends StatefulWidget {
  final PodFlowController controller;

  const HomeScreen({super.key, required this.controller});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool? _localNewestFirst;

  List<EpisodeItem> _filteredByBucket(
    EpisodeBucket bucket,
    bool newestFirst,
  ) {
    return widget.controller.activeEpisodesForBucket(
      bucket,
      newestFirst: newestFirst,
    );
  }

  Future<void> _toggleFavorite(String id) async {
    await widget.controller.toggleEpisodeFavorite(id);
  }

  Future<void> _moveToSurprise(String id) async {
    await widget.controller.moveEpisodeToSurprise(id);
  }

  Future<void> _togglePlayback(
    BuildContext context,
    EpisodeItem episode,
    Iterable<EpisodeItem> queue,
  ) async {
    try {
      await widget.controller.toggleEpisodePlayback(episode, queue: queue);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  void _openEpisodeDetail(BuildContext context, EpisodeItem ep) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EpisodeDetailScreen(
          controller: widget.controller,
          episodeId: ep.id,
        ),
      ),
    );
  }

  void _openDiscover(BuildContext context, {String? initialQuery}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DiscoverScreen(
          controller: widget.controller,
          initialQuery: initialQuery,
        ),
      ),
    );
  }

  void _openSubscriptions(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SubscriptionsScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final settings = widget.controller.settings;
        final strings = widget.controller.strings;
        final colorScheme = Theme.of(context).colorScheme;
        final newestFirst = _localNewestFirst ?? settings.sortNewestFirst;

        final favShowsNewList = widget.controller.newEpisodesFromFavoriteShows(
          newestFirst: newestFirst,
        );
        final newList =
            _filteredByBucket(EpisodeBucket.newEpisodes, newestFirst);
        final savedList =
            _filteredByBucket(EpisodeBucket.favorites, newestFirst);
        final surpriseList =
            _filteredByBucket(EpisodeBucket.surprise, newestFirst);
        final inProgressList = widget.controller.inProgressEpisodes;
        final downloadedList = widget.controller.downloadedEpisodes;

        return Scaffold(
          appBar: AppBar(
            title: Text(strings.appTitle),
            actions: [
              IconButton(
                tooltip: strings.subscriptions,
                icon: const Icon(Icons.subscriptions),
                onPressed: () => _openSubscriptions(context),
              ),
              IconButton(
                tooltip: strings.discover,
                icon: const Icon(Icons.search),
                onPressed: () => _openDiscover(context),
              ),
              IconButton(
                tooltip: strings.tr('Feeds aktualisieren'),
                icon: widget.controller.isSyncingFeeds
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                onPressed: widget.controller.isSyncingFeeds
                    ? null
                    : () async {
                        await widget.controller.refreshAllFeeds();
                        if (!context.mounted) return;
                        if (widget.controller.lastFeedError != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(widget.controller.lastFeedError!),
                            ),
                          );
                        }
                      },
              ),
              IconButton(
                tooltip: strings.settings,
                icon: const Icon(Icons.tune),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          SettingsScreen(controller: widget.controller),
                    ),
                  );
                },
              ),
            ],
          ),
          bottomNavigationBar: NowPlayingBar(controller: widget.controller),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    strings.welcomeBanner,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                        ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    strings.tr('Sortierung'),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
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
                    selected: {newestFirst},
                    onSelectionChanged: (sel) {
                      setState(() => _localNewestFirst = sel.first);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _SectionHeader(
                title: strings.tr('Weiterhören'),
                count: inProgressList.length,
              ),
              if (inProgressList.isEmpty)
                _EmptyHint(
                  text: strings.tr('Keine teilweise gehörten Episoden.'),
                )
              else
                ...inProgressList.map(
                  (ep) => EpisodeTile(
                    episode: ep,
                    controller: widget.controller,
                    onTap: () => _openEpisodeDetail(context, ep),
                    onPlay: () => _togglePlayback(context, ep, inProgressList),
                    onToggleFavorite: () => _toggleFavorite(ep.id),
                    onMoveToSurprise: () => _moveToSurprise(ep.id),
                  ),
                ),
              const SizedBox(height: 16),
              _SectionHeader(
                title: strings.tr('Offline-Downloads'),
                count: downloadedList.length,
              ),
              if (downloadedList.isEmpty)
                _EmptyHint(
                  text: strings.tr('Noch keine Episoden heruntergeladen.'),
                )
              else
                ...downloadedList.map(
                  (ep) => EpisodeTile(
                    episode: ep,
                    controller: widget.controller,
                    onTap: () => _openEpisodeDetail(context, ep),
                    onPlay: () => _togglePlayback(context, ep, downloadedList),
                    onToggleFavorite: () => _toggleFavorite(ep.id),
                    onMoveToSurprise: () => _moveToSurprise(ep.id),
                  ),
                ),
              const SizedBox(height: 16),
              _SectionHeader(
                title: strings.newFromFavoriteShows,
                count: favShowsNewList.length,
              ),
              if (favShowsNewList.isEmpty)
                _EmptyHint(
                  text: strings.tr(
                    settings.favoriteFeedIds.isEmpty
                        ? 'Noch keine Lieblingssendungen markiert.'
                        : 'Aktuell keine neuen Folgen von deinen Lieblingssendungen.',
                  ),
                )
              else
                ...favShowsNewList.map(
                  (ep) => EpisodeTile(
                    episode: ep,
                    controller: widget.controller,
                    onTap: () => _openEpisodeDetail(context, ep),
                    onPlay: () => _togglePlayback(context, ep, favShowsNewList),
                    onToggleFavorite: () => _toggleFavorite(ep.id),
                    onMoveToSurprise: () => _moveToSurprise(ep.id),
                  ),
                ),
              const SizedBox(height: 16),
              _SectionHeader(title: strings.newEpisodes, count: newList.length),
              if (newList.isEmpty)
                _EmptyHint(
                  text: strings
                      .tr('Aktuell keine neuen Folgen in dieser Ansicht.'),
                )
              else
                ...newList.map(
                  (ep) => EpisodeTile(
                    episode: ep,
                    controller: widget.controller,
                    onTap: () => _openEpisodeDetail(context, ep),
                    onPlay: () => _togglePlayback(context, ep, newList),
                    onToggleFavorite: () => _toggleFavorite(ep.id),
                    onMoveToSurprise: () => _moveToSurprise(ep.id),
                  ),
                ),
              const SizedBox(height: 16),
              _SectionHeader(
                  title: strings.savedEpisodes, count: savedList.length),
              if (savedList.isEmpty)
                _EmptyHint(text: strings.tr('Noch keine Episoden gespeichert.'))
              else
                ...savedList.map(
                  (ep) => EpisodeTile(
                    episode: ep,
                    controller: widget.controller,
                    onTap: () => _openEpisodeDetail(context, ep),
                    onPlay: () => _togglePlayback(context, ep, savedList),
                    onToggleFavorite: () => _toggleFavorite(ep.id),
                    onMoveToSurprise: () => _moveToSurprise(ep.id),
                  ),
                ),
              const SizedBox(height: 16),
              _SectionHeader(
                title: strings.surpriseList,
                count: surpriseList.length,
              ),
              if (surpriseList.isEmpty)
                _EmptyHint(
                  text:
                      strings.tr('Noch keine Überraschungsfolgen vorgemerkt.'),
                )
              else
                ...surpriseList.map(
                  (ep) => EpisodeTile(
                    episode: ep,
                    controller: widget.controller,
                    onTap: () => _openEpisodeDetail(context, ep),
                    onPlay: () => _togglePlayback(context, ep, surpriseList),
                    onToggleFavorite: () => _toggleFavorite(ep.id),
                    onMoveToSurprise: () => _moveToSurprise(ep.id),
                  ),
                ),
              const SizedBox(height: 20),
              _SectionHeader(title: strings.discover),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.trending_up),
                      title: Text(strings.chartsForRegion(settings.regionCode)),
                      subtitle: Text(
                        strings.tr('Stimmungsbild der lokalen Podcast-Charts'),
                      ),
                      onTap: () => _openDiscover(
                        context,
                        initialQuery: settings.regionCode == 'SN'
                            ? 'Sachsen'
                            : settings.regionCode,
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.public),
                      title: Text(strings.chartsIntl),
                      subtitle: Text(
                        strings.tr('Internationale Top-Sendungen'),
                      ),
                      onTap: () => _openDiscover(context, initialQuery: 'Tech'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.rss_feed),
                      title: Text(strings.discover),
                      subtitle: Text(
                        strings.tr(
                          'Suche über offene Verzeichnisse oder manuelle RSS-URL',
                        ),
                      ),
                      onTap: () => _openDiscover(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int? count;

  const _SectionHeader({required this.title, this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (count != null) ...[
            const SizedBox(width: 8),
            Chip(
              label: Text('$count'),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final String text;

  const _EmptyHint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}
