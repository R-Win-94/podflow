import 'package:material_ui/material_ui.dart';
import '../models/podcast_feed.dart';
import '../state/podflow_controller.dart';
import '../widgets/now_playing_bar.dart';
import 'discover_screen.dart';
import 'podcast_detail_screen.dart';

class SubscriptionsScreen extends StatelessWidget {
  final PodFlowController controller;

  const SubscriptionsScreen({super.key, required this.controller});

  Future<void> _confirmAndDelete(
    BuildContext context,
    PodcastFeed feed,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(controller.strings.tr('Abo entfernen')),
        content: Text(
          controller.strings.tr(
            '„{title}“ und zugehörige Folgen wirklich aus PodFlow entfernen?',
            params: {'title': feed.title},
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(controller.strings.tr('Abbrechen')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(controller.strings.tr('Abo entfernen')),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await controller.deleteFeed(feed.id);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          controller.strings.tr(
            '„{title}“ entfernt.',
            params: {'title': feed.title},
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final strings = controller.strings;
        final settings = controller.settings;
        final feeds = controller.feeds;
        final episodes = controller.episodes;
        final busy = controller.isSyncingFeeds;

        return Scaffold(
          appBar: AppBar(
            title: Text(strings.subscriptions),
            actions: [
              IconButton(
                tooltip: strings.discover,
                icon: const Icon(Icons.add),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DiscoverScreen(controller: controller),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: strings.tr('Feed aktualisieren'),
                icon: busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                onPressed: busy ? null : () => controller.refreshAllFeeds(),
              ),
            ],
          ),
          bottomNavigationBar: NowPlayingBar(controller: controller),
          body: feeds.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(strings.tr('Noch keine Podcasts abonniert.')),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    DiscoverScreen(controller: controller),
                              ),
                            );
                          },
                          icon: const Icon(Icons.search),
                          label: Text(strings.discover),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: feeds.length,
                  itemBuilder: (context, index) {
                    final feed = feeds[index];
                    final isFavShow = settings.isFavoriteFeedId(feed.id);
                    final effectiveLimit = settings.episodeLimitFor(feed.title);
                    final episodeCount = episodes
                        .where((e) =>
                            e.feedId == feed.id || e.podcastName == feed.title)
                        .length;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PodcastDetailScreen(
                                controller: controller,
                                feedId: feed.id,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: SizedBox(
                                      width: 44,
                                      height: 44,
                                      child: feed.artworkUrl != null
                                          ? Image.network(
                                              feed.artworkUrl!,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) =>
                                                  const Icon(Icons.podcasts),
                                            )
                                          : const Icon(Icons.podcasts),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          feed.title,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${strings.releaseCycleHint(feed.releaseCycleHint)} · ${strings.episodeCountLabel(episodeCount)}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          feed.feedUrl,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: strings.favoriteShows,
                                    icon: Icon(
                                      isFavShow
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                    ),
                                    onPressed: () =>
                                        controller.toggleFavoriteFeed(feed.id),
                                  ),
                                  PopupMenuButton<int?>(
                                    tooltip: strings.episodeLimitsTitle,
                                    initialValue: effectiveLimit,
                                    onSelected: (value) => controller
                                        .setEpisodeLimit(feed.title, value),
                                    itemBuilder: (context) => [
                                      for (final limit in const [
                                        null,
                                        1,
                                        3,
                                        5,
                                        10
                                      ])
                                        PopupMenuItem<int?>(
                                          value: limit,
                                          child: Text(
                                            strings.episodeLimitLabel(limit),
                                          ),
                                        ),
                                    ],
                                    child: Chip(
                                      label: Text(
                                        strings
                                            .episodeLimitLabel(effectiveLimit),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: busy
                                        ? null
                                        : () async {
                                            final ok = await controller
                                                .refreshSingleFeed(feed.id);
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  ok
                                                      ? strings.tr(
                                                          '„{title}“ aktualisiert.',
                                                          params: {
                                                            'title': feed.title,
                                                          },
                                                        )
                                                      : (controller
                                                              .lastFeedError ??
                                                          strings.tr(
                                                            'Aktualisierung fehlgeschlagen.',
                                                          )),
                                                ),
                                              ),
                                            );
                                          },
                                    icon: const Icon(Icons.refresh, size: 18),
                                    label:
                                        Text(strings.tr('Feed aktualisieren')),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: busy
                                        ? null
                                        : () =>
                                            _confirmAndDelete(context, feed),
                                    icon: const Icon(Icons.delete_outline,
                                        size: 18),
                                    label: Text(strings.tr('Abo entfernen')),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
