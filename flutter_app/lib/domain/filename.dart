String sanitizeFilename(String name) {
  final cleaned = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
  return cleaned.isEmpty ? 'note' : cleaned;
}

String buildMdFilename(String contactName, int createdAt) {
  final d = DateTime.fromMillisecondsSinceEpoch(createdAt);
  final pad = (int n) => n.toString().padLeft(2, '0');
  final stamp =
      '${d.year}${pad(d.month)}${pad(d.day)}-${pad(d.hour)}${pad(d.minute)}${pad(d.second)}';
  return '${sanitizeFilename(contactName)}-$stamp.md';
}

String buildImageFilename(String contactName, int createdAt, String ext) {
  final d = DateTime.fromMillisecondsSinceEpoch(createdAt);
  final pad = (int n) => n.toString().padLeft(2, '0');
  final stamp =
      '${d.year}${pad(d.month)}${pad(d.day)}-${pad(d.hour)}${pad(d.minute)}${pad(d.second)}';
  return '${sanitizeFilename(contactName)}-$stamp-img$ext';
}

String extFromDataUrl(String dataUrl) {
  final match = RegExp(r'data:(.*?);').firstMatch(dataUrl);
  final mime = match?.group(1) ?? 'image/png';
  if (mime.contains('png')) return '.png';
  if (mime.contains('jpeg') || mime.contains('jpg')) return '.jpg';
  if (mime.contains('webp')) return '.webp';
  if (mime.contains('gif')) return '.gif';
  if (mime.contains('bmp')) return '.bmp';
  return '.png';
}
