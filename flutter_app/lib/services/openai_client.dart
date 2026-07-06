import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/models.dart';

class ApiException implements Exception {
  final int? status;
  final String detail;
  final String locale;
  ApiException(this.detail, [this.status, this.locale = 'system']);

  @override
  String toString() => status == null
      ? detail
      : '${_clientText(locale, 'requestFailed')} ($status): $detail';
}

class HistoryMsg {
  final MessageRole role;
  final String content;
  HistoryMsg(this.role, this.content);
}

class ImageInput {
  final String dataUrl;
  final String filename;
  ImageInput(this.dataUrl, this.filename);
}

const _flattenImageContentProviders = [
  _isMimoModel,
  _isGlmModel,
  _isXiaomiModel,
];

bool _shouldFlattenImageContent(String model) {
  return _flattenImageContentProviders.any((predicate) => predicate(model));
}

bool _isMimoModel(String model) => model.toLowerCase().contains('mimo');

bool _isGlmModel(String model) => RegExp(r'\bglm\b', caseSensitive: false).hasMatch(model);

bool _isXiaomiModel(String model) => model.toLowerCase().contains('xiaomi');

String _normalizeImageDataUrl(String dataUrl, String filename) {
  final match = RegExp(r'^data:([^;,]+);base64,', caseSensitive: false)
      .firstMatch(dataUrl);
  if (match == null) return dataUrl;
  final mime = (match.group(1) ?? '').toLowerCase().trim();
  if (mime.startsWith('image/') && mime != 'image/*') {
    final normalized = mime == 'image/jpg' ? 'image/jpeg' : mime;
    return normalized == mime
        ? dataUrl
        : dataUrl.replaceFirst(match.group(0)!, 'data:$normalized;base64,');
  }
  final inferred = _imageMimeFromFilename(filename);
  return dataUrl.replaceFirst(match.group(0)!, 'data:$inferred;base64,');
}

String _imageMimeFromFilename(String filename) {
  final ext = filename.split('.').last.toLowerCase();
  return switch (ext) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    'bmp' => 'image/bmp',
    'png' => 'image/png',
    _ => 'image/png',
  };
}

/// OpenAI-compatible chat completion client.
/// Mirrors src/lib/clientChat.ts from the Next.js project.
Future<String> callOpenAIClient({
  required String systemPrompt,
  required String message,
  required List<HistoryMsg> history,
  required String apiKey,
  required String baseUrl,
  required String model,
  String apiFormat = 'openai',
  String apiExtraParams = '',
  required double temperature,
  required int maxTokens,
  String locale = 'system',
  ImageInput? image,
}) async {
  if (apiKey.isEmpty) {
    throw ApiException(_clientText(locale, 'apiKeyMissing'), null, locale);
  }

  final trimmed = message.trim();
  final normalizedImage = image == null
      ? null
      : ImageInput(_normalizeImageDataUrl(image.dataUrl, image.filename), image.filename);
  final String userText;
  if (normalizedImage != null) {
    userText =
        '${trimmed.isEmpty ? _clientText(locale, 'imageOnlyPrompt') : trimmed}\n\n${_imageInstruction(locale, normalizedImage.filename)}';
  } else {
    userText = trimmed;
  }

  final flattenMedia = _shouldFlattenImageContent(model);
  final dynamic userContent = normalizedImage != null
      ? (flattenMedia
          ? userText
          : [
              {'type': 'text', 'text': userText},
              {'type': 'image_url', 'image_url': {'url': normalizedImage.dataUrl}},
            ])
      : userText;

  final List<dynamic> messages = [
    {'role': 'system', 'content': systemPrompt},
    ...history
        .map((h) => {
              'role': h.role == MessageRole.assistant ? 'assistant' : 'user',
              'content': h.content,
            }),
    {'role': 'user', 'content': userContent},
  ];

  if (apiFormat.toLowerCase() == 'anthropic') {
    return _callAnthropic(
      systemPrompt: systemPrompt,
      messages: _mergeAnthropicTurns(messages.skip(1).toList()),
      apiKey: apiKey,
      baseUrl: baseUrl,
      model: model,
      apiExtraParams: apiExtraParams,
      temperature: temperature,
      maxTokens: maxTokens,
      locale: locale,
    );
  }

  final url = '${baseUrl.replaceAll(RegExp(r'/+$'), '')}/chat/completions';

  final body = _mergeRequestParams({
    'model': model,
    'messages': messages,
    'temperature': temperature,
    'max_tokens': maxTokens,
    'stream': false,
  }, _parseExtraParams(apiExtraParams));

  final res = await http.post(
    Uri.parse(url),
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
    },
    body: jsonEncode(body),
  );

  if (res.statusCode < 200 || res.statusCode >= 300) {
    String detail = res.body;
    try {
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      final err = j['error'];
      if (err is Map<String, dynamic> && err['message'] is String) {
        detail = err['message'] as String;
      }
    } catch (_) {
      // keep raw body
    }
    throw ApiException(
      detail.isEmpty ? res.reasonPhrase ?? _clientText(locale, 'requestFailed') : detail,
      res.statusCode,
      locale,
    );
  }

  if (body['stream'] == true) {
    final content = _parseOpenAIStreamText(res.body);
    if (content.trim().isEmpty) {
      throw ApiException(_clientText(locale, 'emptyModel'), null, locale);
    }
    return content;
  }

  final data = jsonDecode(res.body) as Map<String, dynamic>;
  final choices = data['choices'] as List<dynamic>?;
  final content = (choices?.isNotEmpty ?? false)
      ? (((choices![0] as Map<String, dynamic>)['message'] as Map<String, dynamic>?)?['content'] as String?) ?? ''
      : '';
  if (content.trim().isEmpty) {
    throw ApiException(_clientText(locale, 'emptyModel'), null, locale);
  }
  return content;
}

List<dynamic> _mergeAnthropicTurns(List<dynamic> rawMessages) {
  final merged = <Map<String, dynamic>>[];
  for (final raw in rawMessages) {
    final msg = Map<String, dynamic>.from(raw as Map);
    final role = msg['role'] == 'assistant' ? 'assistant' : 'user';
    final content = msg['content'];
    if (merged.isNotEmpty && merged.last['role'] == role) {
      merged.last['content'] = [
        ..._asContentParts(merged.last['content']),
        ..._asContentParts(content),
      ];
    } else {
      merged.add({'role': role, 'content': content});
    }
  }
  return merged;
}

List<dynamic> _asContentParts(dynamic content) {
  if (content is List) return content;
  return [
    {'type': 'text', 'text': content?.toString() ?? ''},
  ];
}

Future<String> _callAnthropic({
  required String systemPrompt,
  required List<dynamic> messages,
  required String apiKey,
  required String baseUrl,
  required String model,
  required String apiExtraParams,
  required double temperature,
  required int maxTokens,
  required String locale,
}) async {
  final root = baseUrl.replaceAll(RegExp(r'/+$'), '');
  final url = root.endsWith('/v1') ? '$root/messages' : '$root/v1/messages';
  final body = _mergeRequestParams({
    'model': model,
    'system': systemPrompt,
    'messages': messages.map(_toAnthropicMessage).toList(),
    'temperature': temperature,
    'max_tokens': maxTokens,
  }, _parseExtraParams(apiExtraParams));

  final res = await http.post(
    Uri.parse(url),
    headers: {
      'Content-Type': 'application/json',
      'x-api-key': apiKey,
      'anthropic-version': '2023-06-01',
    },
    body: jsonEncode(body),
  );

  if (res.statusCode < 200 || res.statusCode >= 300) {
    String detail = res.body;
    try {
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      final err = j['error'];
      if (err is Map<String, dynamic> && err['message'] is String) {
        detail = err['message'] as String;
      }
    } catch (_) {
      // keep raw body
    }
    throw ApiException(
      detail.isEmpty ? res.reasonPhrase ?? _clientText(locale, 'requestFailed') : detail,
      res.statusCode,
      locale,
    );
  }

  if (body['stream'] == true) {
    final text = _parseAnthropicStreamText(res.body);
    if (text.trim().isEmpty) {
      throw ApiException(_clientText(locale, 'emptyModel'), null, locale);
    }
    return text;
  }

  final data = jsonDecode(res.body) as Map<String, dynamic>;
  final blocks = data['content'] as List<dynamic>?;
  final text = blocks
      ?.whereType<Map<String, dynamic>>()
      .where((b) => b['type'] == 'text')
      .map((b) => b['text'] as String? ?? '')
      .join('\n')
      .trim();
  if (text == null || text.isEmpty) {
    throw ApiException(_clientText(locale, 'emptyModel'), null, locale);
  }
  return text;
}

Map<String, dynamic> _toAnthropicMessage(dynamic raw) {
  final msg = raw as Map<String, dynamic>;
  final content = msg['content'];
  return {
    'role': msg['role'],
    'content': content is List
        ? content.map((part) {
            final map = Map<String, dynamic>.from(part as Map);
            if (map['type'] == 'image_url') {
              final url = (map['image_url'] as Map)['url'] as String;
              final comma = url.indexOf(',');
              final mime =
                  RegExp(r'data:(.*?);').firstMatch(url)?.group(1) ??
                  'image/png';
              return {
                'type': 'image',
                'source': {
                  'type': 'base64',
                  'media_type': mime,
                  'data': comma >= 0 ? url.substring(comma + 1) : url,
                },
              };
            }
            return map;
          }).toList()
        : content,
  };
}

Map<String, dynamic> _parseExtraParams(String raw) {
  final result = <String, dynamic>{};
  for (final rawLine in raw.split(RegExp(r'\r?\n'))) {
    var line = rawLine.trim();
    if (line.isEmpty || line.startsWith('#') || line.startsWith('//')) continue;
    if (line.endsWith(',')) line = line.substring(0, line.length - 1).trim();
    if (line.isEmpty) continue;

    final eq = line.indexOf('=');
    final colon = line.indexOf(':');
    final sep = eq >= 0 && (colon < 0 || eq < colon) ? eq : colon;
    if (sep <= 0) continue;

    final key = line.substring(0, sep).trim();
    final value = _parseExtraValue(line.substring(sep + 1).trim());
    _setDottedValue(result, key, value);
  }
  return result;
}

dynamic _parseExtraValue(String raw) {
  var value = raw.trim();
  if (value.endsWith(',')) value = value.substring(0, value.length - 1).trim();
  final lower = value.toLowerCase();
  if (lower == 'true') return true;
  if (lower == 'false') return false;
  if (lower == 'null') return null;
  if ((value.startsWith('"') && value.endsWith('"')) ||
      (value.startsWith("'") && value.endsWith("'"))) {
    return value.substring(1, value.length - 1);
  }
  final numValue = num.tryParse(value);
  if (numValue != null) return numValue;
  if ((value.startsWith('{') && value.endsWith('}')) ||
      (value.startsWith('[') && value.endsWith(']'))) {
    try {
      return jsonDecode(value);
    } catch (_) {
      // keep as string
    }
  }
  return value;
}

void _setDottedValue(Map<String, dynamic> target, String dottedKey, dynamic value) {
  final parts = dottedKey.split('.').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return;
  var cursor = target;
  for (final part in parts.take(parts.length - 1)) {
    final existing = cursor[part];
    if (existing is Map<String, dynamic>) {
      cursor = existing;
    } else {
      final next = <String, dynamic>{};
      cursor[part] = next;
      cursor = next;
    }
  }
  cursor[parts.last] = value;
}

Map<String, dynamic> _mergeRequestParams(
  Map<String, dynamic> base,
  Map<String, dynamic> extra,
) {
  final merged = Map<String, dynamic>.from(base);
  for (final entry in extra.entries) {
    final current = merged[entry.key];
    if (current is Map<String, dynamic> && entry.value is Map<String, dynamic>) {
      merged[entry.key] = _mergeRequestParams(
        current,
        Map<String, dynamic>.from(entry.value as Map),
      );
    } else {
      merged[entry.key] = entry.value;
    }
  }
  return merged;
}

String _parseOpenAIStreamText(String body) {
  final out = StringBuffer();
  for (final line in body.split(RegExp(r'\r?\n'))) {
    final trimmed = line.trim();
    if (!trimmed.startsWith('data:')) continue;
    final data = trimmed.substring(5).trim();
    if (data == '[DONE]') break;
    try {
      final json = jsonDecode(data) as Map<String, dynamic>;
      final choices = json['choices'] as List<dynamic>?;
      final choice = (choices?.isNotEmpty ?? false) ? choices!.first as Map<String, dynamic> : null;
      final delta = choice?['delta'] as Map<String, dynamic>?;
      final message = choice?['message'] as Map<String, dynamic>?;
      out.write(delta?['content'] as String? ?? message?['content'] as String? ?? '');
    } catch (_) {
      // ignore malformed stream chunks
    }
  }
  return out.toString();
}

String _parseAnthropicStreamText(String body) {
  final out = StringBuffer();
  for (final line in body.split(RegExp(r'\r?\n'))) {
    final trimmed = line.trim();
    if (!trimmed.startsWith('data:')) continue;
    final data = trimmed.substring(5).trim();
    if (data == '[DONE]') break;
    try {
      final json = jsonDecode(data) as Map<String, dynamic>;
      final delta = json['delta'] as Map<String, dynamic>?;
      out.write(delta?['text'] as String? ?? '');
    } catch (_) {
      // ignore malformed stream chunks
    }
  }
  return out.toString();
}

String _imageInstruction(String locale, String filename) {
  return switch (locale == 'system' ? 'zh' : locale) {
    'en' =>
      '[An image is attached, filename: $filename. Use the image content when organizing the note, and embed it with ![]($filename).]',
    'fr' =>
      '[Une image est jointe, nom du fichier : $filename. Utilisez son contenu pour organiser la note et insérez-la avec ![]($filename).]',
    'ru' =>
      '[Прикреплено изображение, имя файла: $filename. Учитывайте его содержимое и вставьте его как ![]($filename).]',
    'es' =>
      '[Hay una imagen adjunta, archivo: $filename. Usa su contenido al organizar la nota e insértala con ![]($filename).]',
    'ja' =>
      '[画像が添付されています。ファイル名: $filename。画像内容を踏まえてノートを整理し、![]($filename) で埋め込んでください。]',
    _ =>
      '[已附带图片，文件名为 $filename。请在笔记中结合图片内容整理，并用 ![]($filename) 嵌入图片。]',
  };
}

String _clientText(String locale, String key) {
  final normalized = locale == 'system' ? 'zh' : locale;
  return switch ((normalized, key)) {
    ('en', 'requestFailed') => 'Model request failed',
    ('fr', 'requestFailed') => 'Échec de la requête du modèle',
    ('ru', 'requestFailed') => 'Ошибка запроса к модели',
    ('es', 'requestFailed') => 'Error en la solicitud del modelo',
    ('ja', 'requestFailed') => 'モデルリクエストに失敗しました',
    ('en', 'apiKeyMissing') => 'Fill in the API Key in Settings first',
    ('fr', 'apiKeyMissing') => 'Renseignez d’abord la clé API dans Réglages',
    ('ru', 'apiKeyMissing') => 'Сначала укажите API Key в настройках',
    ('es', 'apiKeyMissing') => 'Introduce primero la API Key en Ajustes',
    ('ja', 'apiKeyMissing') => '先に設定で API Key を入力してください',
    ('en', 'imageOnlyPrompt') =>
      '(Please organize a note based on the attached image.)',
    ('fr', 'imageOnlyPrompt') =>
      '(Veuillez organiser une note à partir de l’image jointe.)',
    ('ru', 'imageOnlyPrompt') =>
      '(Составьте заметку на основе прикреплённого изображения.)',
    ('es', 'imageOnlyPrompt') =>
      '(Organiza una nota según la imagen adjunta.)',
    ('ja', 'imageOnlyPrompt') => '（添付画像の内容に基づいてノートを整理してください。）',
    ('en', 'emptyModel') => 'Model returned empty content',
    ('fr', 'emptyModel') => 'Le modèle a renvoyé un contenu vide',
    ('ru', 'emptyModel') => 'Модель вернула пустой ответ',
    ('es', 'emptyModel') => 'El modelo devolvió contenido vacío',
    ('ja', 'emptyModel') => 'モデルの返答が空です',
    (_, 'apiKeyMissing') => '请先在设置中填写 API Key',
    (_, 'imageOnlyPrompt') => '（请根据附带的图片内容整理一篇笔记。）',
    (_, 'emptyModel') => '模型返回为空',
    _ => '模型请求失败',
  };
}
