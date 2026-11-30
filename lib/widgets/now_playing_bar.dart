import 'package:material_ui/material_ui.dart';

import '../state/podflow_controller.dart';
import '../screens/player_screen.dart';

class NowPlayingBar extends StatelessWidget {
  final PodFlowController controller;

  const NowPlayingBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final strings = controller.strings;
        final episode = controller.currentEpisode;
        if (episode == null) return const SizedBox.shrink();

        return SafeArea(
          top: false,
          child: Material(
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StreamBuilder<Duration>(
                  stream: controller.audioPlayer.positionStream,
                  initialData: controller.playbackPosition,
                  builder: (context, snapshot) {
                    final duration =
                        controller.playbackDuration?.inMilliseconds ?? 0;
                    final position = snapshot.data?.inMilliseconds ?? 0;
                    final progress = duration > 0
                        ? (position / duration).clamp(0.0, 1.0)
                        : 0.0;
                    return LinearProgressIndicator(value: progress);
                  },
                ),
                ListTile(
                  dense: true,
                  leading: episode.artworkUrl == null
                      ? const Icon(Icons.podcasts)
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.network(
                            episode.artworkUrl!,
                            width: 40,
                            height: 40,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.podcasts),
                          ),
                        ),
                  title: Text(
                    episode.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    episode.podcastName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PlayerScreen(controller: controller),
                    ),
                  ),
                  trailing: IconButton(
                    tooltip: controller.isPlaying
                        ? strings.tr('Pause')
                        : strings.tr('Abspielen'),
                    onPressed: controller.togglePlayback,
                    icon: Icon(
                      controller.isPlaying ? Icons.pause : Icons.play_arrow,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
