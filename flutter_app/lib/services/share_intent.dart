import 'package:flutter/services.dart';

class ShareIntentPayload {
  final String? text;
  final ShareImage? image;
  final String? error;
  final String? source;

  ShareIntentPayload({this.text, this.image, this.error, this.source});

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
  static const MethodChannel _channel = MethodChannel('com.esifam.chat2notes/native');
  static Future<void> Function()? _intentListener;

  static void setIntentListener(Future<void> Function()? listener) {
    _intentListener = listener;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'intentChanged') {
        await _intentListener?.call();
      }
    });
  }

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
      final payload = ShareIntentPayload(
        text: text,
        image: image,
        error: error,
        source: map['source'] as String?,
      );
      if (payload.isEmpty && error == null) return null;
      return payload;
    } catch (e) {
      return null;
    }
  }

  static Future<ShareImage?> getClipboardImage() async {
    try {
      final map = await _channel.invokeMethod<Map>('getClipboardImage');
      if (map == null) return null;
      return ShareImage(
        dataUrl: map['dataUrl'] as String,
        filename: map['filename'] as String,
        mimeType: map['mimeType'] as String?,
      );
    } catch (_) {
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
