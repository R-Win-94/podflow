import 'package:material_ui/material_ui.dart';
import '../models/episode_item.dart';
import '../models/country_catalog.dart';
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

  Future<void> _playAll(
    BuildContext context,
    Iterable<EpisodeItem> episodes,
  ) async {
    try {
      await widget.controller.playAll(episodes);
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

  void _openDiscover(
    BuildContext context, {
    String? initialQuery,
    String? initialChartCountryCode,
    List<String>? initialChartLanguages,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DiscoverScreen(
          controller: widget.controller,
          initialQuery: initialQuery,
          initialChartCountryCode: initialChartCountryCode,
          initialChartLanguages: initialChartLanguages,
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

  void _openSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(controller: widget.controller),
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
            widget.controller.surpriseEpisodes(newestFirst: newestFirst);
        final inProgressList = widget.controller.sortEpisodes(
          widget.controller.inProgressEpisodes,
          newestFirst: newestFirst,
        );
        final downloadedList = widget.controller.sortEpisodes(
          widget.controller.downloadedEpisodes,
          newestFirst: newestFirst,
        );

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
                onPressed: () => _openSettings(context),
              ),
            ],
          ),
          bottomNavigationBar: NowPlayingBar(controller: widget.controller),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.controller.availableUpdate != null) ...[
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.system_update),
                    title: Text(
                      strings.tr(
                        'Neue Version {version} ist verfügbar.',
                        params: {
                          'version': widget.controller.availableUpdate!.version,
                        },
                      ),
                    ),
                    trailing: TextButton(
                      onPressed: widget.controller.openAvailableUpdate,
                      child: Text(strings.tr('Neue Version öffnen')),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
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
              LayoutBuilder(
                builder: (context, constraints) {
                  final sortButton = SegmentedButton<bool>(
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
                  );
                  if (constraints.maxWidth < 420) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          strings.tr('Sortierung'),
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        sortButton,
                      ],
                    );
                  }
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        strings.tr('Sortierung'),
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      sortButton,
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              if (inProgressList.isNotEmpty) ...[
                _SectionHeader(
                  title: strings.tr('Weiterhören'),
                  count: inProgressList.length,
                  onPlayAll: () => _playAll(context, inProgressList),
                  playAllLabel: strings.tr('Alle abspielen'),
                ),
                ...inProgressList.map(
                  (ep) => EpisodeTile(
                    episode: ep,
                    controller: widget.controller,
                    onTap: () => _openEpisodeDetail(context, ep),
                    onPlay: () => _togglePlayback(context, ep, inProgressList),
                    onToggleFavorite: () => _toggleFavorite(ep.id),
                    onMarkCompleted: () =>
                        widget.controller.toggleEpisodeCompleted(ep.id),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              const SizedBox(height: 16),
              _SectionHeader(
                title: strings.newFromFavoriteShows,
                count: favShowsNewList.length,
                onPlayAll: favShowsNewList.isEmpty
                    ? null
                    : () => _playAll(context, favShowsNewList),
                playAllLabel: strings.tr('Alle abspielen'),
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
                  ),
                ),
              const SizedBox(height: 16),
              _SectionHeader(
                title: strings.newEpisodes,
                count: newList.length,
                onPlayAll:
                    newList.isEmpty ? null : () => _playAll(context, newList),
                playAllLabel: strings.tr('Alle abspielen'),
              ),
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
                  ),
                ),
              if (widget.controller.supportsOfflineDownloads) ...[
                const SizedBox(height: 16),
                _SectionHeader(
                  title: strings.tr('Offline-Downloads'),
                  count: downloadedList.length,
                  onPlayAll: downloadedList.isEmpty
                      ? null
                      : () => _playAll(context, downloadedList),
                  playAllLabel: strings.tr('Alle abspielen'),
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
                      onPlay: () =>
                          _togglePlayback(context, ep, downloadedList),
                      onToggleFavorite: () => _toggleFavorite(ep.id),
                    ),
                  ),
                const SizedBox(height: 16),
              ],
              _SectionHeader(
                title: strings.savedEpisodes,
                count: savedList.length,
                onPlayAll: savedList.isEmpty
                    ? null
                    : () => _playAll(context, savedList),
                playAllLabel: strings.tr('Alle abspielen'),
              ),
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
                  ),
                ),
              if (settings.surpriseListEnabled) ...[
                const SizedBox(height: 16),
                _SectionHeader(
                  title: strings.surpriseList,
                  count: surpriseList.length,
                  onPlayAll: surpriseList.isEmpty
                      ? null
                      : () => _playAll(context, surpriseList),
                  playAllLabel: strings.tr('Alle abspielen'),
                ),
                if (surpriseList.isEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _EmptyHint(
                        text: strings.tr(
                          settings.surpriseTopics.isEmpty
                              ? 'Lege in den Einstellungen Themen für die Überraschungsliste fest.'
                              : 'Keine passenden Podcasts gefunden. Aktualisiere die Liste später erneut.',
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _openSettings(context),
                        icon: const Icon(Icons.settings),
                        label: Text(strings.tr('Einstellungen öffnen')),
                      ),
                    ],
                  )
                else
                  ...surpriseList.map(
                    (ep) => EpisodeTile(
                      episode: ep,
                      controller: widget.controller,
                      onTap: () => _openEpisodeDetail(context, ep),
                      onPlay: () => _togglePlayback(context, ep, surpriseList),
                      onToggleFavorite: () => _toggleFavorite(ep.id),
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              _SectionHeader(title: strings.discover),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.trending_up),
                      title: Text(
                        strings.chartsForRegion(
                          podFlowCountryForCode(settings.regionCode)
                                  ?.nameForLanguage(settings.language) ??
                              settings.regionCode,
                        ),
                      ),
                      subtitle: Text(
                        strings.tr('Stimmungsbild der lokalen Podcast-Charts'),
                      ),
                      onTap: () => _openDiscover(
                        context,
                        initialChartCountryCode: settings.regionCode,
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.public),
                      title: Text(strings.chartsIntl),
                      subtitle: Text(
                        strings.tr('Internationale Top-Sendungen'),
                      ),
                      onTap: () => _openDiscover(
                        context,
                        initialChartLanguages: settings.chartLanguages.isEmpty
                            ? [settings.language]
                            : settings.chartLanguages,
                      ),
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
  final VoidCallback? onPlayAll;
  final String? playAllLabel;

  const _SectionHeader({
    required this.title,
    this.count,
    this.onPlayAll,
    this.playAllLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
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
          ),
          if (onPlayAll != null)
            TextButton.icon(
              onPressed: onPlayAll,
              icon: const Icon(Icons.play_arrow),
              label: Text(playAllLabel ?? 'Alle abspielen'),
            ),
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
