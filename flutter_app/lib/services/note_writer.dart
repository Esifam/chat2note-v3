import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../background_send.dart' show isBackgroundIsolate;
import '../domain/filename.dart';

class PermissionService {
  static const MethodChannel _channel = MethodChannel('com.esifam.chat2notes/native');

  /// True if MANAGE_EXTERNAL_STORAGE is granted (or not required on older Android).
  static Future<bool> isAllFilesAccessGranted() async {
    if (isBackgroundIsolate) return true;
    try {
      final result = await _channel.invokeMethod<bool>(
        'isAllFilesAccessGranted',
      );
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system "All files access" settings page for this app.
  static Future<void> openAllFilesAccessSettings() async {
    if (isBackgroundIsolate) return;
    try {
      await _channel.invokeMethod<void>('openAllFilesAccessSettings');
    } catch (_) {
      // ignore
    }
  }

  /// Returns the absolute path to external storage root, e.g. /storage/emulated/0
  static Future<String?> getExternalStoragePath() async {
    if (isBackgroundIsolate) return null;
    try {
      return await _channel.invokeMethod<String>('getExternalStoragePath');
    } catch (_) {
      return null;
    }
  }

  static Future<void> startKeepAliveService({bool working = false}) async {
    if (isBackgroundIsolate) return;
    try {
      await _channel.invokeMethod<void>('startKeepAliveService', {
        'working': working,
      });
    } catch (_) {
      // ignore
    }
  }

  static Future<void> stopKeepAliveService() async {
    if (isBackgroundIsolate) return;
    try {
      await _channel.invokeMethod<void>('stopKeepAliveService');
    } catch (_) {
      // ignore
    }
  }

  /// Enqueues a send job to [KeepAliveService] for processing by the background
  /// Flutter engine. The job carries [contactId] and [text]; when [aiMsgId] is
  /// provided the main isolate has already created and persisted the user +
  /// ai(sending) messages and the background engine runs completion against
  /// that existing ai row instead of creating a new pair.
  ///
  /// The image is intentionally NOT marshalled here: its base64 dataUrl can be
  /// several MB and round-tripping it through MethodChannel + SharedPreferences
  /// is unreliable. The background engine reads the image from the persisted
  /// user message's `imagePreview` / `imagePath` columns instead.
  static Future<void> enqueueSendJob({
    required String contactId,
    required String text,
    String? aiMsgId,
  }) async {
    if (isBackgroundIsolate) return;
    final job = <String, dynamic>{
      if (aiMsgId != null) 'aiMsgId': aiMsgId,
      'contactId': contactId,
      'text': text,
    };
    try {
      await _channel.invokeMethod<void>('enqueueSendJob', jsonEncode(job));
    } catch (e) {
      // ignore: avoid_print
      print('enqueueSendJob failed: $e');
    }
  }

  /// True when the background send worker is currently processing jobs.
  /// Used by [AppNotifier.loadMessages] to avoid marking in-flight `sending`
  /// messages as interrupted.
  static Future<bool> isBackgroundWorking() async {
    if (isBackgroundIsolate) return false;
    try {
      final result = await _channel.invokeMethod<bool>('isBackgroundWorking');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }
}

class NoteWriter {
  /// Ensures a directory exists (creates recursively if missing). Returns same path.
  static Future<String> ensureDir(String folderPath) async {
    final dir = Directory(folderPath);
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return folderPath;
  }

  /// Writes a Markdown note into [folderPath]. Returns the absolute file path.
  static Future<String> saveMdNote({
    required String folderPath,
    required String filename,
    required String content,
  }) async {
    await ensureDir(folderPath);
    final file = File('$folderPath/$filename');
    if (await file.exists()) {
      final existing = await file.readAsString();
      final separator = existing.trim().isEmpty ? '' : '\n\n---\n\n';
      await file.writeAsString('$separator$content', mode: FileMode.append);
    } else {
      await file.writeAsString(content, mode: FileMode.writeOnly);
    }
    return file.path;
  }

  /// Writes an image (from base64 data URL) into [folderPath].
  /// Returns the absolute file path.
  static Future<String> saveImageFromDataUrl({
    required String folderPath,
    required String dataUrl,
    String? filename,
  }) async {
    final ext = extFromDataUrl(dataUrl);
    final now = DateTime.now().millisecondsSinceEpoch;
    final fname =
        filename ?? buildImageFilename(folderPath.split('/').last, now, ext);
    await ensureDir(folderPath);
    final commaIdx = dataUrl.indexOf(',');
    final base64 = commaIdx >= 0 ? dataUrl.substring(commaIdx + 1) : dataUrl;
    final bytes = base64Decode(base64.replaceAll(RegExp(r'\s'), ''));
    final file = File('$folderPath/$fname');
    await file.writeAsBytes(bytes, mode: FileMode.writeOnly);
    return file.path;
  }

  static String attachmentFolderFor(String folderPath) {
    final normalized = folderPath.replaceAll('\\', '/').replaceAll(RegExp(r'/+$'), '');
    final slash = normalized.lastIndexOf('/');
    if (slash <= 0) return '$normalized/Attach';
    return '${normalized.substring(0, slash)}/Attach';
  }

  /// Writes arbitrary bytes to [folderPath]/[filename]. Used by config export etc.
  static Future<String> writeBytes({
    required String folderPath,
    required String filename,
    required List<int> bytes,
  }) async {
    await ensureDir(folderPath);
    final file = File('$folderPath/$filename');
    await file.writeAsBytes(bytes, mode: FileMode.writeOnly);
    return file.path;
  }
}
