import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/episode_item.dart';
import '../state/podflow_controller.dart';

class PlayerScreen extends StatelessWidget {
  final PodFlowController controller;

  const PlayerScreen({super.key, required this.controller});

  String _formatTime(Duration duration) {
    final seconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remainingSeconds = seconds % 60;
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:'
          '${remainingSeconds.toString().padLeft(2, '0')}';
    }
    return '$minutes:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final strings = controller.strings;
        final episode = controller.currentEpisode;
        if (episode == null) {
          return Scaffold(
            appBar: AppBar(title: Text(strings.tr('Player'))),
            body: Center(
              child: Text(strings.tr('Keine Episode ausgewählt.')),
            ),
          );
        }

        final queue = controller.playbackQueue;
        return Scaffold(
          appBar: AppBar(title: Text(strings.tr('Wiedergabe'))),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final wideLayout =
                  constraints.maxWidth >= 900 && constraints.maxHeight >= 500;
              final artworkSize = math
                  .min(
                    420.0,
                    math.min(
                      constraints.maxWidth * (wideLayout ? 0.42 : 0.86),
                      constraints.maxHeight * (wideLayout ? 0.58 : 0.4),
                    ),
                  )
                  .clamp(120.0, 420.0);
              final playerControls = _PlayerControls(
                controller: controller,
                episode: episode,
                artworkSize: artworkSize,
                formatTime: _formatTime,
              );

              if (wideLayout) {
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 6,
                        child: SingleChildScrollView(
                          child: Center(child: playerControls),
                        ),
                      ),
                      const SizedBox(width: 20),
                      SizedBox(
                        width: math.min(380.0, constraints.maxWidth * 0.34),
                        child: _QueuePanel(
                          controller: controller,
                          queue: queue,
                          currentEpisodeId: episode.id,
                          onSelect: (queuedEpisode) =>
                              _playQueueEpisode(context, queuedEpisode),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: playerControls),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        strings.tr(
                          'Warteschlange ({count})',
                          params: {'count': '${queue.length}'},
                        ),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.only(bottom: 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final queuedEpisode = queue[index];
                          return _QueueItem(
                            episode: queuedEpisode,
                            isCurrent: queuedEpisode.id == episode.id,
                            onTap: () =>
                                _playQueueEpisode(context, queuedEpisode),
                          );
                        },
                        childCount: queue.length,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _playQueueEpisode(
    BuildContext context,
    EpisodeItem episode,
  ) async {
    try {
      await controller.playEpisode(
        episode,
        queue: controller.playbackQueue,
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }
}

class _PlayerControls extends StatelessWidget {
  final PodFlowController controller;
  final EpisodeItem episode;
  final double artworkSize;
  final String Function(Duration) formatTime;

  const _PlayerControls({
    required this.controller,
    required this.episode,
    required this.artworkSize,
    required this.formatTime,
  });

  @override
  Widget build(BuildContext context) {
    final strings = controller.strings;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  width: artworkSize,
                  height: artworkSize,
                  child: episode.artworkUrl == null
                      ? ColoredBox(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          child: Icon(
                            Icons.podcasts,
                            size: math.min(96, artworkSize * 0.3),
                          ),
                        )
                      : Image.network(
                          episode.artworkUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => ColoredBox(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            child: Icon(
                              Icons.podcasts,
                              size: math.min(96, artworkSize * 0.3),
                            ),
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              episode.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Text(
              episode.podcastName,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (controller.lastPlaybackError != null) ...[
              const SizedBox(height: 12),
              Text(
                controller.lastPlaybackError!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            StreamBuilder<Duration>(
              stream: controller.audioPlayer.positionStream,
              initialData: controller.playbackPosition,
              builder: (context, snapshot) {
                final duration = controller.playbackDuration ??
                    Duration(seconds: episode.durationSeconds);
                final position = snapshot.data ?? controller.playbackPosition;
                final maxSeconds = duration.inSeconds;
                final positionSeconds = maxSeconds > 0
                    ? position.inSeconds.clamp(0, maxSeconds).toDouble()
                    : 0.0;

                return Column(
                  children: [
                    Slider(
                      min: 0,
                      max: maxSeconds > 0 ? maxSeconds.toDouble() : 1,
                      value: positionSeconds,
                      onChanged: maxSeconds > 0
                          ? (value) => controller.seekTo(
                                Duration(seconds: value.round()),
                              )
                          : null,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(formatTime(position)),
                        Text(formatTime(duration)),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              runSpacing: 4,
              children: [
                IconButton(
                  tooltip: strings.tr('Vorherige Episode'),
                  onPressed: controller.hasPreviousInQueue
                      ? controller.playPrevious
                      : null,
                  icon: const Icon(Icons.skip_previous),
                  iconSize: 30,
                ),
                IconButton(
                  tooltip: strings.tr('10 Sekunden zurück'),
                  onPressed: () =>
                      controller.skipBy(const Duration(seconds: -10)),
                  icon: const Icon(Icons.replay_10),
                  iconSize: 30,
                ),
                FilledButton(
                  onPressed: controller.isLoadingAudio
                      ? null
                      : controller.togglePlayback,
                  style: FilledButton.styleFrom(
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(16),
                  ),
                  child: controller.isLoadingAudio
                      ? const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        )
                      : Icon(
                          controller.isPlaying ? Icons.pause : Icons.play_arrow,
                          size: 32,
                        ),
                ),
                IconButton(
                  tooltip: strings.tr('30 Sekunden vor'),
                  onPressed: () =>
                      controller.skipBy(const Duration(seconds: 30)),
                  icon: const Icon(Icons.forward_30),
                  iconSize: 30,
                ),
                IconButton(
                  tooltip: strings.tr('Nächste Episode'),
                  onPressed:
                      controller.hasNextInQueue ? controller.playNext : null,
                  icon: const Icon(Icons.skip_next),
                  iconSize: 30,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                PopupMenuButton<double>(
                  initialValue: controller.settings.playbackSpeed,
                  onSelected: controller.setPlaybackSpeed,
                  itemBuilder: (context) => [
                    for (final speed in const [
                      0.75,
                      1.0,
                      1.25,
                      1.5,
                      1.75,
                      2.0,
                      2.5,
                      3.0,
                    ])
                      PopupMenuItem(
                        value: speed,
                        child: Text('${speed}x'),
                      ),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      '${controller.settings.playbackSpeed}x',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                PopupMenuButton<int>(
                  tooltip: strings.tr('Sleep-Timer'),
                  onSelected: (minutes) {
                    controller.setSleepTimer(Duration(minutes: minutes));
                  },
                  itemBuilder: (context) => [
                    for (final minutes in const [5, 10, 15, 30, 45, 60])
                      PopupMenuItem(
                        value: minutes,
                        child: Text(strings.sleepTimerOption(minutes)),
                      ),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.bedtime_outlined),
                        const SizedBox(width: 6),
                        Text(
                          controller.sleepTimerRemaining == null
                              ? strings.tr('Sleep-Timer')
                              : formatTime(controller.sleepTimerRemaining!),
                        ),
                      ],
                    ),
                  ),
                ),
                if (controller.sleepTimerRemaining != null)
                  IconButton(
                    tooltip: strings.tr('Sleep-Timer abbrechen'),
                    onPressed: () => controller.setSleepTimer(null),
                    icon: const Icon(Icons.timer_off_outlined),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QueuePanel extends StatelessWidget {
  final PodFlowController controller;
  final List<EpisodeItem> queue;
  final String currentEpisodeId;
  final ValueChanged<EpisodeItem> onSelect;

  const _QueuePanel({
    required this.controller,
    required this.queue,
    required this.currentEpisodeId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final strings = controller.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            strings.tr(
              'Warteschlange ({count})',
              params: {'count': '${queue.length}'},
            ),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: queue.length,
            itemBuilder: (context, index) {
              final episode = queue[index];
              return _QueueItem(
                episode: episode,
                isCurrent: episode.id == currentEpisodeId,
                onTap: () => onSelect(episode),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _QueueItem extends StatelessWidget {
  final EpisodeItem episode;
  final bool isCurrent;
  final VoidCallback onTap;

  const _QueueItem({
    required this.episode,
    required this.isCurrent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      selected: isCurrent,
      leading: Icon(
        isCurrent ? Icons.graphic_eq : Icons.play_circle_outline,
      ),
      title: Text(episode.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(episode.podcastName),
      onTap: onTap,
    );
  }
}
