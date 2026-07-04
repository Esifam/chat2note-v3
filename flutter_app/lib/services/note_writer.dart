import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../domain/filename.dart';

class PermissionService {
  static const MethodChannel _channel = MethodChannel('com.moji.notes/native');

  /// True if MANAGE_EXTERNAL_STORAGE is granted (or not required on older Android).
  static Future<bool> isAllFilesAccessGranted() async {
    try {
      final result = await _channel.invokeMethod<bool>('isAllFilesAccessGranted');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system "All files access" settings page for this app.
  static Future<void> openAllFilesAccessSettings() async {
    try {
      await _channel.invokeMethod<void>('openAllFilesAccessSettings');
    } catch (_) {
      // ignore
    }
  }

  /// Returns the absolute path to external storage root, e.g. /storage/emulated/0
  static Future<String?> getExternalStoragePath() async {
    try {
      return await _channel.invokeMethod<String>('getExternalStoragePath');
    } catch (_) {
      return null;
    }
  }
}

class NoteWriter {
  /// Ensures the contact's notes folder exists under Documents and returns its path.
  static Future<String> ensureContactDir(String contactName, String extRoot) async {
    final folder = sanitizeFilename(contactName);
    final dirPath = '$extRoot/Documents/$folder';
    final dir = Directory(dirPath);
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return dirPath;
  }

  /// Writes a Markdown note into the contact folder. Returns the absolute file path.
  static Future<String> saveMdNote({
    required String contactName,
    required String filename,
    required String content,
    required String extRoot,
  }) async {
    final dirPath = await ensureContactDir(contactName, extRoot);
    final file = File('$dirPath/$filename');
    await file.writeAsString(content, mode: FileMode.writeOnly);
    return file.path;
  }

  /// Writes an image (from base64 data URL) into the contact folder.
  /// Returns the absolute file path.
  static Future<String> saveImageFromDataUrl({
    required String contactName,
    required String dataUrl,
    required String extRoot,
  }) async {
    final ext = extFromDataUrl(dataUrl);
    final now = DateTime.now().millisecondsSinceEpoch;
    final filename = buildImageFilename(contactName, now, ext);
    final dirPath = await ensureContactDir(contactName, extRoot);
    final commaIdx = dataUrl.indexOf(',');
    final base64 = commaIdx >= 0 ? dataUrl.substring(commaIdx + 1) : dataUrl;
    final bytes = base64Decode(base64.replaceAll(RegExp(r'\s'), ''));
    final file = File('$dirPath/$filename');
    await file.writeAsBytes(bytes, mode: FileMode.writeOnly);
    return file.path;
  }
}
