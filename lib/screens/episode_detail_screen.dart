import 'package:material_ui/material_ui.dart';
import '../models/episode_item.dart';
import '../state/podflow_controller.dart';
import '../widgets/now_playing_bar.dart';

class EpisodeDetailScreen extends StatelessWidget {
  final PodFlowController controller;
  final String episodeId;

  const EpisodeDetailScreen({
    super.key,
    required this.controller,
    required this.episodeId,
  });

  String _formatRelativeDate(int publishedAtEpochMs) {
    if (publishedAtEpochMs <= 0) return 'Unbekanntes Datum';
    final published =
        DateTime.fromMillisecondsSinceEpoch(publishedAtEpochMs).toLocal();
    final now = DateTime.now();
    final diff = now.difference(published);

    if (diff.isNegative || diff.inHours < 1) {
      final mins = diff.inMinutes.abs();
      return mins <= 1 ? 'gerade eben' : 'vor $mins Min.';
    }
    if (diff.inHours < 24) {
      return 'vor ${diff.inHours} Std.';
    }
    final days = diff.inDays;
    if (days == 1) return 'gestern';
    if (days < 7) return 'vor $days Tagen';
    if (days < 30) {
      final weeks = (days / 7).floor();
      return weeks == 1 ? 'vor 1 Woche' : 'vor $weeks Wochen';
    }
    if (days < 365) {
      final months = (days / 30).floor();
      return months == 1 ? 'vor 1 Monat' : 'vor $months Monaten';
    }
    final years = (days / 365).floor();
    return years == 1 ? 'vor 1 Jahr' : 'vor $years Jahren';
  }

  String _formatMinutesSeconds(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final mins = safe ~/ 60;
    final secs = safe % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  String _statusLabel(EpisodeItem ep) {
    if (ep.isCompleted) return 'Angehört';
    if (ep.positionSeconds > 0) return 'In Arbeit';
    return 'Nicht angehört';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final strings = controller.strings;
        final episode = controller.episodes.cast<EpisodeItem?>().firstWhere(
              (e) => e?.id == episodeId,
              orElse: () => null,
            );

        if (episode == null) {
          return Scaffold(
            appBar: AppBar(title: Text(strings.appTitle)),
            body: const Center(child: Text('Episode nicht gefunden.')),
          );
        }

        final matchingFeed = controller.feeds.where(
          (f) => f.id == episode.feedId || f.title == episode.podcastName,
        );
        final coverUrl = episode.artworkUrl ??
            (matchingFeed.isNotEmpty ? matchingFeed.first.artworkUrl : null);

        final effectiveDurationSec =
            episode.durationSeconds > 0 ? episode.durationSeconds : 3600;
        final pct = (episode.progressFraction * 100).round();

        return Scaffold(
          appBar: AppBar(
            title: Text(episode.podcastName),
            actions: [
              IconButton(
                tooltip: strings.savedEpisodes,
                icon: Icon(
                  episode.isFavorite ? Icons.bookmark : Icons.bookmark_border,
                ),
                onPressed: () => controller.toggleEpisodeFavorite(episode.id),
              ),
            ],
          ),
          bottomNavigationBar: NowPlayingBar(controller: controller),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 96,
                          height: 96,
                          child: coverUrl != null
                              ? Image.network(
                                  coverUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .surfaceContainerHighest,
                                    child: const Icon(Icons.podcasts, size: 36),
                                  ),
                                )
                              : Container(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  child: const Icon(Icons.podcasts, size: 36),
                                ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              episode.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              [
                                _formatRelativeDate(episode.publishedAtEpochMs),
                                if (episode.durationLabel.isNotEmpty)
                                  episode.durationLabel,
                                episode.releaseCycleHint,
                              ].join(' · '),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Chip(
                              label: Text(_statusLabel(episode)),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: controller.canPlayEpisode(episode)
                            ? () async {
                                try {
                                  final queue = matchingFeed.isEmpty
                                      ? controller.episodes
                                      : controller.episodesForFeed(
                                          matchingFeed.first,
                                        );
                                  await controller.toggleEpisodePlayback(
                                    episode,
                                    queue: queue,
                                  );
                                } catch (error) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(error.toString())),
                                  );
                                }
                              }
                            : null,
                        icon: Icon(
                          controller.currentEpisode?.id == episode.id &&
                                  controller.isPlaying
                              ? Icons.pause
                              : Icons.play_arrow,
                        ),
                        label: Text(
                          controller.currentEpisode?.id == episode.id &&
                                  controller.isPlaying
                              ? 'Pause'
                              : 'Abspielen',
                        ),
                      ),
                      if (episode.downloadPath == null)
                        OutlinedButton.icon(
                          onPressed: episode.audioUrl?.trim().isNotEmpty !=
                                      true ||
                                  controller.downloadProgressFor(episode.id) !=
                                      null
                              ? null
                              : () async {
                                  try {
                                    await controller.downloadEpisode(episode);
                                  } catch (error) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(error.toString()),
                                      ),
                                    );
                                  }
                                },
                          icon:
                              controller.downloadProgressFor(episode.id) == null
                                  ? const Icon(Icons.download)
                                  : SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        value: controller
                                            .downloadProgressFor(episode.id),
                                        strokeWidth: 2,
                                      ),
                                    ),
                          label: Text(
                            controller.downloadProgressFor(episode.id) == null
                                ? 'Herunterladen'
                                : 'Wird geladen',
                          ),
                        )
                      else
                        OutlinedButton.icon(
                          onPressed: () async {
                            try {
                              await controller.removeEpisodeDownload(episode);
                            } catch (error) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(error.toString())),
                              );
                            }
                          },
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Offline entfernen'),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Wiedergabefortschritt',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            '$pct% (${_formatMinutesSeconds(episode.positionSeconds)} / ${_formatMinutesSeconds(effectiveDurationSec)})',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: episode.progressFraction),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () =>
                                controller.toggleEpisodeCompleted(episode.id),
                            icon: Icon(
                              episode.isCompleted
                                  ? Icons.replay
                                  : Icons.check_circle_outline,
                            ),
                            label: Text(
                              episode.isCompleted
                                  ? 'Als ungehört markieren'
                                  : 'Als angehört markieren',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => controller.updateEpisodeProgress(
                              episodeId: episode.id,
                              positionSeconds:
                                  (effectiveDurationSec * 0.5).round(),
                              durationSeconds: effectiveDurationSec,
                              isCompleted: false,
                            ),
                            icon: const Icon(Icons.timelapse),
                            label: const Text('Auf 50 % setzen'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                controller.moveEpisodeToSurprise(episode.id),
                            icon: const Icon(Icons.casino),
                            label: Text(strings.surpriseList),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shownotes',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        episode.summary.trim().isNotEmpty
                            ? episode.summary.trim()
                            : 'Für diese Episode sind keine Shownotes im Feed hinterlegt.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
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
