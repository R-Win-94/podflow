import 'package:material_ui/material_ui.dart';
import '../models/episode_item.dart';
import '../state/podflow_controller.dart';

class EpisodeTile extends StatelessWidget {
  final EpisodeItem episode;
  final PodFlowController controller;
  final VoidCallback? onTap;
  final VoidCallback? onPlay;
  final VoidCallback onToggleFavorite;
  final VoidCallback? onMarkCompleted;

  const EpisodeTile({
    super.key,
    required this.episode,
    required this.controller,
    this.onTap,
    this.onPlay,
    required this.onToggleFavorite,
    this.onMarkCompleted,
  });

  @override
  Widget build(BuildContext context) {
    final strings = controller.strings;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        title: Text(
          episode.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          [
            episode.podcastName,
            if (episode.durationLabel.isNotEmpty) episode.durationLabel,
            if (episode.isCompleted) strings.tr('Angehört'),
            if (!episode.isCompleted && episode.positionSeconds > 0)
              '${(episode.progressFraction * 100).round()}%',
          ].join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onPlay != null)
              IconButton(
                tooltip: controller.currentEpisode?.id == episode.id &&
                        controller.isPlaying
                    ? strings.tr('Pause')
                    : strings.tr('Abspielen'),
                icon: Icon(
                  controller.currentEpisode?.id == episode.id &&
                          controller.isPlaying
                      ? Icons.pause
                      : Icons.play_arrow,
                ),
                onPressed: controller.canPlayEpisode(episode) ? onPlay : null,
              ),
            IconButton(
              tooltip: strings.savedEpisodes,
              icon: Icon(
                episode.isFavorite ? Icons.bookmark : Icons.bookmark_border,
              ),
              onPressed: onToggleFavorite,
            ),
            if (onMarkCompleted != null)
              IconButton(
                tooltip: strings.tr('Als angehört markieren'),
                icon: const Icon(Icons.check_circle_outline),
                onPressed: onMarkCompleted,
              ),
          ],
        ),
      ),
    );
  }
}
