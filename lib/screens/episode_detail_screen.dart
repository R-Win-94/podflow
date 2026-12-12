import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import '../models/episode_item.dart';
import '../models/podcast_feed.dart';
import '../state/podflow_controller.dart';
import '../widgets/now_playing_bar.dart';
import '../services/share_service.dart';
import 'podcast_detail_screen.dart';

class EpisodeDetailScreen extends StatelessWidget {
  final PodFlowController controller;
  final String episodeId;

  const EpisodeDetailScreen({
    super.key,
    required this.controller,
    required this.episodeId,
  });

  String _formatMinutesSeconds(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final mins = safe ~/ 60;
    final secs = safe % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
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
            body: Center(child: Text(strings.tr('Episode nicht gefunden.'))),
          );
        }

        final matchingFeed = controller.feedById(episode.feedId) ??
            controller.feeds.cast<PodcastFeed?>().firstWhere(
                  (feed) => feed?.title == episode.podcastName,
                  orElse: () => null,
                );
        final coverUrl = episode.artworkUrl ?? matchingFeed?.artworkUrl;

        final effectiveDurationSec =
            episode.durationSeconds > 0 ? episode.durationSeconds : 3600;
        final pct = (episode.progressFraction * 100).round();

        return Scaffold(
          appBar: AppBar(
            title: Text(episode.podcastName),
            actions: [
              PopupMenuButton<String>(
                tooltip: strings.tr('Episode teilen'),
                icon: const Icon(Icons.share),
                onSelected: (value) async {
                  final text = [
                    episode.title,
                    episode.podcastName,
                    if (episode.audioUrl?.trim().isNotEmpty == true)
                      episode.audioUrl!,
                  ].join('\n');
                  if (value == 'share_audio' &&
                      episode.downloadPath != null) {
                    sharePodFlowFile(
                      subject: episode.title,
                      text: text,
                      filePath: episode.downloadPath!,
                    );
                  } else if (value == 'share_link') {
                    sharePodFlowText(subject: episode.title, text: text);
                  } else if (value == 'save_link') {
                    await savePodFlowText(
                      subject: episode.title,
                      text: text,
                      fileName: '${episode.title}.txt',
                    );
                  } else if (value == 'save_audio' &&
                      episode.downloadPath != null) {
                    await savePodFlowFile(
                      subject: episode.title,
                      filePath: episode.downloadPath!,
                    );
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'share_link',
                    child: Text(strings.tr('Link teilen')),
                  ),
                  if (episode.downloadPath != null)
                    PopupMenuItem(
                      value: 'share_audio',
                      child: Text(strings.tr('Audiodatei teilen')),
                    ),
                  if (!kIsWeb &&
                      (defaultTargetPlatform == TargetPlatform.windows ||
                          defaultTargetPlatform == TargetPlatform.linux ||
                          defaultTargetPlatform == TargetPlatform.macOS))
                    PopupMenuItem(
                      value: 'save_link',
                      child: Text(strings.tr('Link speichern unter')),
                    ),
                  if (!kIsWeb &&
                      episode.downloadPath != null &&
                      (defaultTargetPlatform == TargetPlatform.windows ||
                          defaultTargetPlatform == TargetPlatform.linux ||
                          defaultTargetPlatform == TargetPlatform.macOS))
                    PopupMenuItem(
                      value: 'save_audio',
                      child: Text(strings.tr('Audiodatei speichern unter')),
                    ),
                ],
              ),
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
                                strings
                                    .relativeDate(episode.publishedAtEpochMs),
                                if (episode.durationLabel.isNotEmpty)
                                  episode.durationLabel,
                                episode.releaseCycleHint,
                              ].join(' · '),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Chip(
                              label: Text(
                                strings.tr(
                                  episode.isCompleted
                                      ? 'Angehört'
                                      : episode.positionSeconds > 0
                                          ? 'In Arbeit'
                                          : 'Nicht angehört',
                                ),
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (matchingFeed != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PodcastDetailScreen(
                            controller: controller,
                            feedId: matchingFeed.id,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.podcasts),
                    label: Text(strings.tr('Podcast öffnen')),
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
                                  final queue = matchingFeed == null
                                      ? controller.episodes
                                      : controller.episodesForFeed(
                                          matchingFeed,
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
                              ? strings.tr('Pause')
                              : strings.tr('Abspielen'),
                        ),
                      ),
                      if (controller.supportsOfflineDownloads &&
                          episode.downloadPath == null)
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
                                ? strings.tr('Herunterladen')
                                : strings.tr('Wird geladen'),
                          ),
                        )
                      else if (controller.supportsOfflineDownloads)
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
                          label: Text(strings.tr('Offline entfernen')),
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
                            strings.tr('Wiedergabefortschritt'),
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
                                  ? strings.tr('Als ungehört markieren')
                                  : strings.tr('Als angehört markieren'),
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
                            label: Text(strings.tr('Auf 50 % setzen')),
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
                        strings.tr('Shownotes'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        episode.summary.trim().isNotEmpty
                            ? episode.summary.trim()
                            : strings.tr(
                                'Für diese Episode sind keine Shownotes im Feed hinterlegt.',
                              ),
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
