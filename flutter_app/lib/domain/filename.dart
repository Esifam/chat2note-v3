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

String normalizeOutputExtension(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '.md';
  final withDot = trimmed.startsWith('.') ? trimmed : '.$trimmed';
  final cleaned = withDot.replaceAll(RegExp(r'[\\/:*?"<>|\s]'), '');
  return cleaned.isEmpty ? '.md' : cleaned;
}

String replaceExtension(String filename, String extension) {
  final ext = normalizeOutputExtension(extension);
  final dot = filename.lastIndexOf('.');
  if (dot <= 0) return '$filename$ext';
  return '${filename.substring(0, dot)}$ext';
}

String titleFromMarkdown(String markdown) {
  final lines = markdown.split(RegExp(r'\r?\n'));
  var startIndex = 0;

  if (lines.isNotEmpty && lines.first.trim() == '---') {
    for (var i = 1; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line == '---') {
        startIndex = i + 1;
        break;
      }
      var title = RegExp(
        r'^title\s*:\s*(.+)$',
        caseSensitive: false,
      ).firstMatch(line)?.group(1)?.trim();
      if (title != null && title.length >= 2) {
        final first = title[0];
        final last = title[title.length - 1];
        if ((first == '"' && last == '"') || (first == "'" && last == "'")) {
          title = title.substring(1, title.length - 1).trim();
        }
      }
      if (title != null && title.isNotEmpty) return title;
    }
  }

  for (final rawLine in lines.skip(startIndex)) {
    final line = rawLine.trim();
    if (line.isEmpty || line == '---') continue;
    final heading = RegExp(r'^#{1,6}\s+(.+)$').firstMatch(line);
    if (heading == null) continue;
    final title = heading.group(1)?.trim() ?? '';
    final cleaned = title.replaceAll(RegExp(r'[*_`\[\]#]+'), '').trim();
    if (cleaned.isNotEmpty) return cleaned;
  }
  return 'note';
}

String buildMdFilenameFromTitle(String markdown) {
  return '${sanitizeFilename(titleFromMarkdown(markdown))}.md';
}

String buildImageFilename(String contactName, int createdAt, String ext) {
  final d = DateTime.fromMillisecondsSinceEpoch(createdAt);
  return '${sanitizeFilename(contactName)}-${_stamp(d)}-img$ext';
}

String buildAudioFilename(String contactName, int createdAt, [String ext = '.m4a']) {
  final d = DateTime.fromMillisecondsSinceEpoch(createdAt);
  return '${sanitizeFilename(contactName)}-${_stamp(d)}-audio$ext';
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
