import 'dart:io';

import 'package:record/record.dart';

import '../domain/filename.dart';
import 'note_writer.dart';

class RecordedAudio {
  final String path;
  final String filename;
  final int durationMs;

  const RecordedAudio({
    required this.path,
    required this.filename,
    required this.durationMs,
  });

  String get relativePath => '../Attach/$filename';
}

class AudioRecorderService {
  AudioRecorderService();

  final AudioRecorder _recorder = AudioRecorder();
  String? _currentPath;
  int? _startedAt;

  Future<bool> hasPermission() => _recorder.hasPermission();

  Future<RecordedAudio> start({
    required String noteFolderPath,
    required String contactName,
  }) async {
    final attachFolder = NoteWriter.attachmentFolderFor(noteFolderPath);
    await NoteWriter.ensureDir(attachFolder);
    final now = DateTime.now().millisecondsSinceEpoch;
    final filename = buildAudioFilename(contactName, now);
    final path = '$attachFolder/$filename';
    _currentPath = path;
    _startedAt = now;
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: path,
    );
    return RecordedAudio(path: path, filename: filename, durationMs: 0);
  }

  Future<RecordedAudio?> stop() async {
    final path = await _recorder.stop();
    final currentPath = path ?? _currentPath;
    final startedAt = _startedAt;
    _currentPath = null;
    _startedAt = null;
    if (currentPath == null) return null;
    final file = File(currentPath);
    if (!await file.exists()) return null;
    final durationMs = startedAt == null
        ? 0
        : DateTime.now().millisecondsSinceEpoch - startedAt;
    final size = await file.length();
    if (durationMs < 500 || size < 1024) {
      await file.delete();
      return null;
    }
    return RecordedAudio(
      path: currentPath,
      filename: file.uri.pathSegments.last,
      durationMs: durationMs,
    );
  }

  Future<void> cancel() async {
    final path = _currentPath;
    _currentPath = null;
    _startedAt = null;
    await _recorder.cancel();
    if (path != null) {
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
  }

  Future<void> dispose() => _recorder.dispose();
}
