import 'dart:convert';
import 'dart:io';

File get _file => File('${Directory.systemTemp.path}/hj_api_recording.json');

/// Debug builds on a device / simulator: the recording lands in the app's
/// temp folder (inside the simulator container on the Mac), never in git.
/// Merges with what earlier launches recorded, so a rebuild never wipes it.
Future<void> writeRecording(String json) async {
  final next = jsonDecode(json) as Map<String, dynamic>;
  try {
    if (await _file.exists()) {
      final prev = jsonDecode(await _file.readAsString()) as Map<String, dynamic>;
      final merged = <String, dynamic>{
        ...(prev['responses'] as Map<String, dynamic>? ?? {}),
        ...(next['responses'] as Map<String, dynamic>? ?? {}),
      };
      next['responses'] = merged;
      next['__user'] ??= prev['__user'];
    }
  } catch (_) {}
  await _file.writeAsString(jsonEncode(next), flush: true);
}
