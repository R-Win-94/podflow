import 'package:material_ui/material_ui.dart';
import '../models/podcast_feed.dart';
import '../state/podflow_controller.dart';
import '../widgets/now_playing_bar.dart';
import 'episode_detail_screen.dart';

class PodcastDetailScreen extends StatefulWidget {
  final PodFlowController controller;
  final String feedId;

  const PodcastDetailScreen({
    super.key,
    required this.controller,
    required this.feedId,
  });

  @override
  State<PodcastDetailScreen> createState() => _PodcastDetailScreenState();
}

class _PodcastDetailScreenState extends State<PodcastDetailScreen> {
  bool? _localNewestFirst;

  String _limitLabel(int? limit) {
    if (limit == null) return 'Kein Limit';
    if (limit == 1) return '1 Folge';
    return '$limit Folgen';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final strings = widget.controller.strings;
        final feed = widget.controller.feeds.cast<PodcastFeed?>().firstWhere(
              (f) => f?.id == widget.feedId,
              orElse: () => null,
            );

        if (feed == null) {
          return Scaffold(
            appBar: AppBar(title: Text(strings.subscriptions)),
            body: const Center(child: Text('Podcast nicht gefunden.')),
          );
        }

        final isFavShow =
            widget.controller.settings.isFavoriteFeedId(feed.id);
        final effectiveNewestFirst =
            _localNewestFirst ?? widget.controller.settings.sortNewestFirst;
        final allEpisodes = widget.controller.episodesForFeed(
          feed,
          newestFirst: effectiveNewestFirst,
        );
        final effectiveLimit =
            widget.controller.settings.episodeLimitFor(feed.title);

        return Scaffold(
          appBar: AppBar(
            title: Text(feed.title),
            actions: [
              IconButton(
                tooltip: strings.favoriteShows,
                icon: Icon(
                  isFavShow ? Icons.favorite : Icons.favorite_border,
                ),
                onPressed: () => widget.controller.toggleFavoriteFeed(feed.id),
              ),
              IconButton(
                tooltip: strings.tr('Feed aktualisieren'),
                icon: const Icon(Icons.refresh),
                onPressed: widget.controller.isSyncingFeeds
                    ? null
                    : () => widget.controller.refreshSingleFeed(feed.id),
              ),
            ],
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
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 88,
                              height: 88,
                              child: feed.artworkUrl != null
                                  ? Image.network(
                                      feed.artworkUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .surfaceContainerHighest,
                                        child: const Icon(
                                          Icons.podcasts,
                                          size: 36,
                                        ),
                                      ),
                                    )
                                  : Container(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerHighest,
                                      child: const Icon(
                                        Icons.podcasts,
                                        size: 36,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  feed.title,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${feed.releaseCycleHint} · ${allEpisodes.length} Episoden gesamt',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Listen-Limit: ${_limitLabel(effectiveLimit)} (hier alle Folgen sichtbar)',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (feed.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          feed.description.trim(),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              feed.feedUrl,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          const SizedBox(width: 8),
                          PopupMenuButton<int?>(
                            initialValue: effectiveLimit,
                            onSelected: (value) => widget.controller
                                .setEpisodeLimit(feed.title, value),
                            itemBuilder: (context) => const [
                              PopupMenuItem<int?>(
                                value: null,
                                child: Text('Kein Limit'),
                              ),
                              PopupMenuItem<int?>(
                                value: 1,
                                child: Text('1 Folge'),
                              ),
                              PopupMenuItem<int?>(
                                value: 3,
                                child: Text('3 Folgen'),
                              ),
                              PopupMenuItem<int?>(
                                value: 5,
                                child: Text('5 Folgen'),
                              ),
                              PopupMenuItem<int?>(
                                value: 10,
                                child: Text('10 Folgen'),
                              ),
                            ],
                            child: Chip(
                              label: Text('Limit: ${_limitLabel(effectiveLimit)}'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Alle Episoden (${allEpisodes.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment<bool>(
                        value: true,
                        label: Text('Neu zuerst'),
                      ),
                      ButtonSegment<bool>(
                        value: false,
                        label: Text('Alt zuerst'),
                      ),
                    ],
                    selected: {effectiveNewestFirst},
                    onSelectionChanged: (sel) {
                      setState(() => _localNewestFirst = sel.first);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (allEpisodes.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text('Keine Episoden vorhanden.')),
                )
              else
                ...allEpisodes.map(
                  (ep) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(
                        ep.isCompleted
                            ? Icons.check_circle
                            : Icons.play_circle_outline,
                      ),
                      title: Text(
                        ep.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        [
                          if (ep.durationLabel.isNotEmpty) ep.durationLabel,
                          if (ep.isCompleted) 'Angehört',
                          if (!ep.isCompleted && ep.positionSeconds > 0)
                            '${(ep.progressFraction * 100).round()}%',
                        ].join(' · '),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip:
                                widget.controller.currentEpisode?.id == ep.id &&
                                        widget.controller.isPlaying
                                    ? 'Pause'
                                    : 'Abspielen',
                            icon: Icon(
                              widget.controller.currentEpisode?.id == ep.id &&
                                      widget.controller.isPlaying
                                  ? Icons.pause
                                  : Icons.play_arrow,
                            ),
                            onPressed: () async {
                              try {
                                await widget.controller.toggleEpisodePlayback(
                                  ep,
                                  queue: allEpisodes,
                                );
                              } catch (error) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(error.toString())),
                                );
                              }
                            },
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => EpisodeDetailScreen(
                              controller: widget.controller,
                              episodeId: ep.id,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
