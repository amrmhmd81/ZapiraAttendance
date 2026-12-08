import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

Future<bool> downloadAndInstallApk({
  required String url,
  required String fileName,
  required int expectedSizeBytes,
  required void Function(double progress) onProgress,
}) async {
  final client = http.Client();
  try {
    final req = http.Request('GET', Uri.parse(url));
    final streamed = await client.send(req).timeout(
      const Duration(seconds: 30),
    );
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      return false;
    }

    final totalBytes = streamed.contentLength ?? expectedSizeBytes;
    final dir = await getTemporaryDirectory();
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final file = File('${dir.path}${Platform.pathSeparator}$safeName');
    if (await file.exists()) {
      await file.delete();
    }

    final sink = file.openWrite();
    var received = 0;

    await for (final chunk in streamed.stream) {
      sink.add(chunk);
      received += chunk.length;
      if (totalBytes > 0) {
        onProgress((received / totalBytes).clamp(0.0, 1.0));
      }
    }
    await sink.flush();
    await sink.close();
    onProgress(1.0);

    final result = await OpenFilex.open(
      file.path,
      type: 'application/vnd.android.package-archive',
    );
    return result.type == ResultType.done;
  } finally {
    client.close();
  }
}
