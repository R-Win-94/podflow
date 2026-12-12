class PodFlowUpdateInfo {
  const PodFlowUpdateInfo({
    required this.version,
    required this.releaseUrl,
  });

  final String version;
  final String releaseUrl;
}

Future<PodFlowUpdateInfo?> checkForPodFlowUpdate(String currentVersion) async =>
    null;

Future<void> openPodFlowRelease(PodFlowUpdateInfo update) async {}

Future<String?> downloadAndPreparePodFlowUpdate(
  PodFlowUpdateInfo update,
) async =>
    null;

Future<void> executePodFlowUpdater(String path) async {}
