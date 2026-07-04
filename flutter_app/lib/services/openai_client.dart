import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/models.dart';

class ApiException implements Exception {
  final int? status;
  final String detail;
  ApiException(this.detail, [this.status]);

  @override
  String toString() => status == null ? detail : '模型请求失败 ($status): $detail';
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

/// OpenAI-compatible chat completion client.
/// Mirrors src/lib/clientChat.ts from the Next.js project.
Future<String> callOpenAIClient({
  required String systemPrompt,
  required String message,
  required List<HistoryMsg> history,
  required String apiKey,
  required String baseUrl,
  required String model,
  required double temperature,
  required int maxTokens,
  ImageInput? image,
}) async {
  if (apiKey.isEmpty) {
    throw ApiException('请先在设置中填写 API Key');
  }

  final url = baseUrl.replaceAll(RegExp(r'/+$'), '') + '/chat/completions';
  final trimmed = message.trim();
  final String userText;
  if (image != null) {
    userText = (trimmed.isEmpty ? '（请根据附带的图片内容整理一篇笔记。）' : trimmed) +
        '\n\n[已附带图片，文件名为 ${image.filename}。请在笔记中结合图片内容整理，并用 ![](${image.filename}) 嵌入图片。]';
  } else {
    userText = trimmed;
  }

  final List<dynamic> userContent;
  if (image != null) {
    userContent = [
      {'type': 'text', 'text': userText},
      {'type': 'image_url', 'image_url': {'url': image.dataUrl}},
    ];
  } else {
    userContent = [
      {'type': 'text', 'text': userText},
    ];
  }

  final List<dynamic> messages = [
    {'role': 'system', 'content': systemPrompt},
    ...history
        .map((h) => {
              'role': h.role == MessageRole.assistant ? 'assistant' : 'user',
              'content': h.content,
            }),
    {'role': 'user', 'content': userContent},
  ];

  final res = await http.post(
    Uri.parse(url),
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
    },
    body: jsonEncode({
      'model': model,
      'messages': messages,
      'temperature': temperature,
      'max_tokens': maxTokens,
      'stream': false,
    }),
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
    throw ApiException(detail.isEmpty ? res.reasonPhrase ?? '请求失败' : detail, res.statusCode);
  }

  final data = jsonDecode(res.body) as Map<String, dynamic>;
  final choices = data['choices'] as List<dynamic>?;
  final content = (choices?.isNotEmpty ?? false)
      ? (((choices![0] as Map<String, dynamic>)['message'] as Map<String, dynamic>?)?['content'] as String?) ?? ''
      : '';
  if (content.trim().isEmpty) {
    throw ApiException('模型返回为空');
  }
  return content;
}
