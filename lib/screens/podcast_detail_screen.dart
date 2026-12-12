import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import '../models/podcast_feed.dart';
import '../state/podflow_controller.dart';
import '../widgets/now_playing_bar.dart';
import '../services/share_service.dart';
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

  Future<void> _toggleSubscription(PodcastFeed feed) async {
    final strings = widget.controller.strings;
    if (feed.isSurprise) {
      final added = await widget.controller.addOrRefreshFeed(feed.feedUrl);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            added
                ? strings.tr(
                    '{title} abonniert.',
                    params: {'title': feed.title},
                  )
                : (widget.controller.lastFeedError ??
                    strings.tr('Abonnieren fehlgeschlagen.')),
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.tr('Abo beenden')),
        content: Text(
          strings.tr(
            '„{title}“ und zugehörige Folgen wirklich aus PodFlow entfernen?',
            params: {'title': feed.title},
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.tr('Abbrechen')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.tr('Abo beenden')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await widget.controller.deleteFeed(feed.id);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          strings.tr(
            'Abo für „{title}“ beendet.',
            params: {'title': feed.title},
          ),
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final strings = widget.controller.strings;
        final feed = widget.controller.feedById(widget.feedId);

        if (feed == null) {
          return Scaffold(
            appBar: AppBar(title: Text(strings.subscriptions)),
            body: Center(child: Text(strings.tr('Podcast nicht gefunden.'))),
          );
        }

        final isFavShow = widget.controller.settings.isFavoriteFeedId(feed.id);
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
              PopupMenuButton<String>(
                tooltip: strings.tr('Podcast teilen'),
                icon: const Icon(Icons.share),
                onSelected: (value) {
                  final text = '${feed.title}\n${feed.feedUrl}';
                  if (value == 'share') {
                    sharePodFlowText(subject: feed.title, text: text);
                  } else {
                    savePodFlowText(
                      subject: feed.title,
                      text: text,
                      fileName: '${feed.title}.txt',
                    );
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'share',
                    child: Text(strings.tr('Link teilen')),
                  ),
                  if (!kIsWeb &&
                      (defaultTargetPlatform == TargetPlatform.windows ||
                          defaultTargetPlatform == TargetPlatform.linux ||
                          defaultTargetPlatform == TargetPlatform.macOS))
                    PopupMenuItem(
                      value: 'save',
                      child: Text(strings.tr('Link speichern unter')),
                    ),
                ],
              ),
              if (!feed.isSurprise) ...[
                IconButton(
                  tooltip: strings.favoriteShows,
                  icon: Icon(
                    isFavShow ? Icons.favorite : Icons.favorite_border,
                  ),
                  onPressed: () =>
                      widget.controller.toggleFavoriteFeed(feed.id),
                ),
                IconButton(
                  tooltip: strings.tr('Feed aktualisieren'),
                  icon: const Icon(Icons.refresh),
                  onPressed: widget.controller.isSyncingFeeds
                      ? null
                      : () => widget.controller.refreshSingleFeed(feed.id),
                ),
              ],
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
                                  '${strings.releaseCycleHint(feed.releaseCycleHint)} · ${strings.totalEpisodesLabel(allEpisodes.length)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  strings.tr(
                                    'Listen-Limit: {limit} (hier alle Folgen sichtbar)',
                                    params: {
                                      'limit': strings
                                          .episodeLimitLabel(effectiveLimit),
                                    },
                                  ),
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
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: widget.controller.isSyncingFeeds
                            ? null
                            : () => _toggleSubscription(feed),
                        icon: Icon(
                          feed.isSurprise
                              ? Icons.add
                              : Icons.remove_circle_outline,
                        ),
                        label: Text(
                          strings.tr(
                            feed.isSurprise ? 'Abonnieren' : 'Abo beenden',
                          ),
                        ),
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
                            itemBuilder: (context) => [
                              for (final limit in const <int?>[
                                null,
                                1,
                                3,
                                5,
                                10,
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
                                strings.tr(
                                  'Limit: {limit}',
                                  params: {
                                    'limit': strings
                                        .episodeLimitLabel(effectiveLimit),
                                  },
                                ),
                              ),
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
                    strings.tr(
                      'Alle Episoden ({count})',
                      params: {'count': '${allEpisodes.length}'},
                    ),
                    style: Theme.of(context).textTheme.titleMedium,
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
                    selected: {effectiveNewestFirst},
                    onSelectionChanged: (sel) {
                      setState(() => _localNewestFirst = sel.first);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (allEpisodes.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(strings.tr('Keine Episoden vorhanden.')),
                  ),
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
                          if (ep.isCompleted) strings.tr('Angehört'),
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
                                    ? strings.tr('Pause')
                                    : strings.tr('Abspielen'),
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
