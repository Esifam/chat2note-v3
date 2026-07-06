import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

/// Bundles logic for picking an image from gallery / camera / file system
/// and converting it into a base64 data URL plus a suggested filename.
class ImagePickerService {
  static Future<PickedImage?> pickViaGallery() async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(source: ImageSource.gallery);
    if (xfile == null) return null;
    return _fromXFile(xfile);
  }

  static Future<PickedImage?> pickViaCamera() async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(source: ImageSource.camera);
    if (xfile == null) return null;
    return _fromXFile(xfile);
  }

  static Future<PickedImage?> pickViaFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp', 'gif'],
    );
    if (result == null || result.files.isEmpty) return null;
    final path = result.files.first.path;
    if (path == null) return null;
    final file = File(path);
    final bytes = await file.readAsBytes();
    final mime = _mimeFromExtension(path.split('.').last.toLowerCase());
    final dataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
    final filename = result.files.first.name;
    return PickedImage(dataUrl: dataUrl, filename: filename);
  }

  static Future<PickedImage?> _fromXFile(XFile xfile) async {
    final bytes = await xfile.readAsBytes();
    final mimeType = xfile.mimeType;
    final mime = _normalizeMime(
      (mimeType != null && mimeType.isNotEmpty) ? mimeType : null,
      xfile.name,
    );
    final dataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
    final filename = xfile.name;
    return PickedImage(dataUrl: dataUrl, filename: filename);
  }

  static String _mimeFromExtension(String ext) {
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'png':
      default:
        return 'image/png';
    }
  }

  static String _normalizeMime(String? rawMime, String filename) {
    final mime = rawMime?.toLowerCase().trim();
    if (mime != null && mime.startsWith('image/') && mime != 'image/*') {
      return mime == 'image/jpg' ? 'image/jpeg' : mime;
    }
    return _mimeFromExtension(filename.split('.').last.toLowerCase());
  }
}

class PickedImage {
  final String dataUrl;
  final String filename;
  PickedImage({required this.dataUrl, required this.filename});
}
