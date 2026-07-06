import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';

import 'data/database.dart';
import 'state/app_state.dart';

const _backgroundChannel = MethodChannel('com.esifam.chat2notes/background');

class BackgroundSendRunner {
  BackgroundSendRunner(this._channel);

  final MethodChannel _channel;
  bool _running = false;

  Future<void> start() async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'processQueue') {
        unawaited(processQueue());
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
          'takePendingNotificationTexts',
        );
        final texts = (raw ?? const <dynamic>[])
            .whereType<String>()
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
        if (texts.isEmpty) break;

        final contact = notifier.defaultContactForSend();
        if (contact == null) break;
        for (final text in texts) {
          await notifier.sendMessageToContact(contact.id, text);
        }
      }
    } catch (e) {
      debugPrint('background send failed: $e');
    } finally {
      db?.close();
      _running = false;
      try {
        await _channel.invokeMethod<void>('backgroundSendDone');
      } catch (_) {
        // ignore
      }
    }
  }
}

Future<void> runBackgroundSendWorker() async {
  WidgetsFlutterBinding.ensureInitialized();
  final runner = BackgroundSendRunner(_backgroundChannel);
  await runner.start();
}
