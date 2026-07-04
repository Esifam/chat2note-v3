import 'package:flutter/services.dart';

class ShareIntentPayload {
  final String? text;
  final ShareImage? image;
  final String? error;

  ShareIntentPayload({this.text, this.image, this.error});

  bool get isEmpty => (text == null || text!.isEmpty) && image == null;
}

class ShareImage {
  final String dataUrl;
  final String filename;
  final String? mimeType;

  ShareImage({required this.dataUrl, required this.filename, this.mimeType});
}

/// Reads the Android launch intent (SEND / PROCESS_TEXT) via MethodChannel
/// bridged to MainActivity.kt.
class ShareIntentService {
  static const MethodChannel _channel = MethodChannel('com.moji.notes/native');

  /// Reads the launch intent. Returns null if empty / unavailable.
  static Future<ShareIntentPayload?> getLaunchIntent() async {
    try {
      final map = await _channel.invokeMethod<Map>('getLaunchIntent');
      if (map == null) return null;
      final text = map['text'] as String?;
      final imageMap = map['image'];
      ShareImage? image;
      if (imageMap is Map) {
        image = ShareImage(
          dataUrl: imageMap['dataUrl'] as String,
          filename: imageMap['filename'] as String,
          mimeType: imageMap['mimeType'] as String?,
        );
      }
      final error = map['error'] as String?;
      final payload = ShareIntentPayload(text: text, image: image, error: error);
      if (payload.isEmpty && error == null) return null;
      return payload;
    } catch (e) {
      return null;
    }
  }

  /// Clears the stored launch intent so repeated calls don't re-inject.
  static Future<void> clearLaunchIntent() async {
    try {
      await _channel.invokeMethod<void>('clearLaunchIntent');
    } catch (_) {
      // ignore
    }
  }
}