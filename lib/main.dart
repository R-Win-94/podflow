import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'state/podflow_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'app.podflow.audio',
      androidNotificationChannelName: 'PodFlow Wiedergabe',
      androidNotificationOngoing: true,
    );
  }
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.linux) {
    JustAudioMediaKit.ensureInitialized(linux: true, windows: false);
  }
  final controller = PodFlowController();
  await controller.init();
  runApp(PodFlowApp(controller: controller));
}

class PodFlowApp extends StatelessWidget {
  final PodFlowController controller;

  const PodFlowApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final settings = controller.settings;
        final strings = controller.strings;

        return MaterialApp(
          title: strings.appTitle,
          themeMode: settings.themeMode,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: settings.seedColor,
              brightness: Brightness.light,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: settings.seedColor,
              brightness: Brightness.dark,
            ),
          ),
          home: controller.needsOnboarding
              ? OnboardingScreen(controller: controller)
              : HomeScreen(controller: controller),
        );
      },
    );
  }
}
