Future<bool> downloadAndInstallApk({
  required String url,
  required String fileName,
  required int expectedSizeBytes,
  required void Function(double progress) onProgress,
}) async {
  // On Web, updates happen via page reload rather than APK installation.
  return false;
}
