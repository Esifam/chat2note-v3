String sanitizeFilename(String name) {
  final cleaned = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
  return cleaned.isEmpty ? 'note' : cleaned;
}

String _padZero(int n) => n.toString().padLeft(2, '0');

String _stamp(DateTime d) =>
    '${d.year}${_padZero(d.month)}${_padZero(d.day)}-${_padZero(d.hour)}${_padZero(d.minute)}${_padZero(d.second)}';

String buildMdFilename(String contactName, int createdAt) {
  final d = DateTime.fromMillisecondsSinceEpoch(createdAt);
  return '${sanitizeFilename(contactName)}-${_stamp(d)}.md';
}

String buildImageFilename(String contactName, int createdAt, String ext) {
  final d = DateTime.fromMillisecondsSinceEpoch(createdAt);
  return '${sanitizeFilename(contactName)}-${_stamp(d)}-img$ext';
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
