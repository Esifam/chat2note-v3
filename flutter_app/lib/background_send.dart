import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';

import 'data/database.dart';
import 'state/app_state.dart';

const _backgroundChannel = MethodChannel('com.esifam.chat2notes/background');

bool isBackgroundIsolate = false;

class _SendJob {
  final String? aiMsgId;
  final String? contactId;
  final String text;

  _SendJob({
    this.aiMsgId,
    this.contactId,
    required this.text,
  });

  Map<String, dynamic> toJson() => {
        if (aiMsgId != null) 'aiMsgId': aiMsgId,
        if (contactId != null) 'contactId': contactId,
        'text': text,
      };

  factory _SendJob.fromJson(Map<String, dynamic> json) => _SendJob(
        aiMsgId: json['aiMsgId'] as String?,
        contactId: json['contactId'] as String?,
        text: (json['text'] as String?) ?? '',
      );
}

class BackgroundSendRunner {
  BackgroundSendRunner(this._channel);

  final MethodChannel _channel;
  bool _running = false;

  Future<void> start() async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'processQueue') {
        unawaited(processQueue());
      } else if (call.method == 'ping') {
        return true;
      } else if (call.method == 'setBgRunning') {
        return null;
      }
    });
    await processQueue();
  }

  Future<void> processQueue() async {
    if (_running) return;
    _running = true;
    DatabaseService? db;
    try {
      db = await DatabaseService.open();
      final notifier = AppNotifier()..attachDatabase(db);
      await notifier.hydrate();

      while (true) {
        final raw = await _channel.invokeMethod<List<dynamic>>(
          'takePendingSendJobs',
        );
        final jobs = _parseJobs(raw ?? const <dynamic>[]);
        if (jobs.isEmpty) break;

        for (final job in jobs) {
          if (job.aiMsgId != null) {
            try {
              await notifier.runCompletionForExistingMessage(
                job.aiMsgId!,
                text: job.text,
              );
            } catch (e) {
              debugPrint('background complete job failed: $e');
            }
            continue;
          }
          final contactId =
              job.contactId ?? notifier.defaultContactForSend()?.id;
          if (contactId == null) break;
          try {
            await notifier.sendMessageToContact(contactId, job.text);
          } catch (e) {
            debugPrint('background send job failed: $e');
          }
        }
      }
    } catch (e) {
      debugPrint('background send failed: $e');
    } finally {
      db?.close();
      _running = false;
      try {
        await _channel.invokeMethod<void>('backgroundSendDone');
      } catch (_) {}
    }
  }

  List<_SendJob> _parseJobs(List<dynamic> raw) {
    final out = <_SendJob>[];
    for (final entry in raw) {
      if (entry is! String) continue;
      final trimmed = entry.trim();
      if (trimmed.isEmpty) continue;
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is List) {
          for (final e in decoded) {
            if (e is Map) {
              out.add(_SendJob.fromJson(Map<String, dynamic>.from(e)));
            }
          }
        } else if (decoded is Map) {
          out.add(_SendJob.fromJson(Map<String, dynamic>.from(decoded)));
        }
      } catch (_) {
        out.add(_SendJob(text: trimmed));
      }
    }
    return out..removeWhere((j) => j.text.trim().isEmpty && j.aiMsgId == null);
  }
}

Future<void> runBackgroundSendWorker() async {
  WidgetsFlutterBinding.ensureInitialized();
  isBackgroundIsolate = true;
  final runner = BackgroundSendRunner(_backgroundChannel);
  await runner.start();
}
