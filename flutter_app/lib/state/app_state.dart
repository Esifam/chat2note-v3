import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:uuid/uuid.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../background_send.dart' show isBackgroundIsolate;
import '../data/database.dart';
import '../domain/default_settings.dart';
import '../domain/filename.dart';
import '../domain/models.dart';
import '../domain/search_hit.dart';
import '../services/note_writer.dart';
import '../services/openai_client.dart';
import '../services/share_intent.dart';

export '../domain/default_settings.dart'
    show defaultSettings, defaultSystemPrompt, avatarEmojis, avatarHues;
export '../domain/models.dart' show Contact, Message, Settings;
export '../domain/search_hit.dart' show MessageSearchHit;
export '../services/openai_client.dart' show ImageInput, ApiException;

enum TabKey { address, chat, settings }

class AudioInput {
  final String path;
  final String filename;
  final int durationMs;

  const AudioInput({
    required this.path,
    required this.filename,
    required this.durationMs,
  });

  String get relativePath => '../Attach/$filename';
}

class PendingShare {
  final String? text;
  final String? imageDataUrl;
  PendingShare({this.text, this.imageDataUrl});
}

class AppState {
  final bool hydrated;
  final TabKey activeTab;
  final String? activeContactId;
  final List<Contact> contacts;
  final Map<String, List<Message>> messagesByContact;
  final Settings settings;
  final bool sending;
  final PendingShare? pendingShare;
  final bool allFilesGranted;
  final List<MessageSearchHit> searchHits;

  const AppState({
    this.hydrated = false,
    this.activeTab = TabKey.address,
    this.activeContactId,
    this.contacts = const [],
    this.messagesByContact = const {},
    this.settings = const Settings(
      apiKey: '',
      baseUrl: 'https://api.openai.com/v1',
      model: 'gpt-4o-mini',
      apiFormat: 'openai',
      apiExtraParams: '',
      outputExtension: '.md',
      maxTokens: 2048,
      systemPrompt: '',
      temperature: 0.6,
      theme: 'system',
      themeHue: 150,
      fontScale: 1.0,
      locale: 'system',
    ),
    this.sending = false,
    this.pendingShare,
    this.allFilesGranted = false,
    this.searchHits = const [],
  });

  AppState copyWith({
    bool? hydrated,
    TabKey? activeTab,
    String? activeContactId,
    List<Contact>? contacts,
    Map<String, List<Message>>? messagesByContact,
    Settings? settings,
    bool? sending,
    PendingShare? pendingShare,
    bool clearPendingShare = false,
    bool? allFilesGranted,
    List<MessageSearchHit>? searchHits,
    bool clearSearchHits = false,
  }) {
    return AppState(
      hydrated: hydrated ?? this.hydrated,
      activeTab: activeTab ?? this.activeTab,
      activeContactId: activeContactId ?? this.activeContactId,
      contacts: contacts ?? this.contacts,
      messagesByContact: messagesByContact ?? this.messagesByContact,
      settings: settings ?? this.settings,
      sending: sending ?? this.sending,
      pendingShare: clearPendingShare
          ? null
          : pendingShare ?? this.pendingShare,
      allFilesGranted: allFilesGranted ?? this.allFilesGranted,
      searchHits: clearSearchHits ? const [] : searchHits ?? this.searchHits,
    );
  }
}

class AppNotifier extends StateNotifier<AppState> {
  AppNotifier() : super(const AppState());

  DatabaseService? _db;
  String? _extStorageRoot;
  bool _shareCheckPending = false;

  /// Injects the opened database. Called once after open completes.
  void attachDatabase(DatabaseService db) {
    _db = db;
  }

  DatabaseService get db {
    final d = _db;
    if (d == null) {
      throw StateError('database not yet attached');
    }
    return d;
  }

  // ---------- hydration ----------

  Future<void> hydrate() async {
    if (state.hydrated) return;
    try {
      var contacts = db.getAllContacts();
      final settings = db.getSettings() ?? defaultSettings();

      if (contacts.isNotEmpty && !contacts.any((c) => c.isDefault)) {
        contacts = contacts.asMap().entries.map((e) {
          if (e.key == 0) {
            final updated = e.value.copyWith(isDefault: true);
            db.putContact(updated);
            return updated;
          }
          return e.value;
        }).toList();
      }

      final granted = await PermissionService.isAllFilesAccessGranted();
      _extStorageRoot = await PermissionService.getExternalStoragePath();
      await PermissionService.startKeepAliveService();

      String? activeId;
      if (contacts.isNotEmpty) {
        final def = contacts.firstWhere(
          (c) => c.isDefault,
          orElse: () => contacts.first,
        );
        activeId = def.id;
      }

      state = state.copyWith(
        contacts: contacts,
        settings: settings,
        hydrated: true,
        allFilesGranted: granted,
        activeContactId: activeId,
      );

      // On Android, check for an incoming share/process-text intent.
      _shareCheckPending = false;
      await _checkShareIntent();
    } catch (e) {
      // ignore: avoid_print
      state = state.copyWith(hydrated: true);
    }
  }

  Future<void> _checkShareIntent() async {
    if (!state.hydrated) {
      _shareCheckPending = true;
      return;
    }
    if (_shareCheckPending) {
      _shareCheckPending = false;
    }
    final payload = await ShareIntentService.getLaunchIntent();
    if (payload == null) return;
    if (payload.isEmpty) return;

    final def = _defaultContact();
    if (def == null) {
      if (payload.source != 'notification') {
        state = state.copyWith(activeTab: TabKey.chat);
      }
      await ShareIntentService.clearLaunchIntent();
      return;
    }

    if (payload.source == 'notification') {
      await ShareIntentService.clearLaunchIntent();
      unawaited(PermissionService.startKeepAliveService(working: true));
      final text = payload.text?.trim() ?? '';
      if (text.isNotEmpty) {
        state = state.copyWith(activeContactId: def.id);
        unawaited(
          sendMessageToContact(def.id, text).catchError((_) {
            return PermissionService.startKeepAliveService();
          }),
        );
      }
      return;
    }

    final image = payload.image;
    final text = payload.text?.trim() ?? '';
    await ShareIntentService.clearLaunchIntent();
    if (text.isEmpty && image == null) return;

    state = state.copyWith(activeContactId: def.id, activeTab: TabKey.chat);
    unawaited(PermissionService.startKeepAliveService(working: true));
    unawaited(
      sendMessageToContact(
        def.id,
        text,
        image == null ? null : ImageInput(image.dataUrl, image.filename),
      ).catchError((_) {
        return PermissionService.startKeepAliveService();
      }),
    );
  }

  Future<void> checkShareIntent() => _checkShareIntent();

  // ---------- navigation ----------

  void setActiveTab(TabKey t) {
    state = state.copyWith(activeTab: t);
  }

  Future<void> openContact(String id) async {
    state = state.copyWith(activeContactId: id, activeTab: TabKey.chat);
    await loadMessages(id);
  }

  void openDefaultChat() {
    final def = _defaultContact();
    if (def != null) {
      state = state.copyWith(activeContactId: def.id, activeTab: TabKey.chat);
      loadMessages(def.id);
    } else {
      state = state.copyWith(activeTab: TabKey.chat);
    }
  }

  Contact? _defaultContact() {
    if (state.contacts.isEmpty) return null;
    return state.contacts.firstWhere(
      (c) => c.isDefault,
      orElse: () => state.contacts.first,
    );
  }

  Contact? defaultContactForSend() => _defaultContact();

  // ---------- contacts ----------

  Future<Contact> addContact({
    required String name,
    required String folderPath,
    String? emoji,
    String? color,
    bool makeDefault = false,
    String? configFilePath,
  }) async {
    final id = const Uuid().v4();
    final isFirst = state.contacts.isEmpty;
    final isDefault = makeDefault || isFirst;
    final display = _displayPath(folderPath);

    final contact = Contact(
      id: id,
      name: name.trim(),
      emoji: emoji ?? _randomEmoji(),
      color: color ?? _randomHue().toString(),
      fileAddress: display,
      folderPath: folderPath,
      configFilePath: configFilePath,
      hasDirHandle: true,
      isDefault: isDefault,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      sortOrder: state.contacts.length,
      messageCount: 0,
    );

    await db.putContact(contact);

    var nextContacts = [...state.contacts, contact];
    if (isDefault) {
      for (final c in state.contacts) {
        if (c.isDefault && c.id != id) {
          final updated = c.copyWith(isDefault: false);
          await db.putContact(updated);
        }
      }
      nextContacts = nextContacts
          .map((c) => c.copyWith(isDefault: c.id == id))
          .toList();
    }
    state = state.copyWith(contacts: nextContacts);
    return contact;
  }

  Future<void> updateContact({
    required String id,
    required String name,
    required String emoji,
    required String color,
    required String folderPath,
    required bool makeDefault,
    String? configFilePath,
    bool clearConfigFilePath = false,
  }) async {
    final next = <Contact>[];
    Contact? updated;
    for (final c in state.contacts) {
      if (c.id == id) {
        updated = c.copyWith(
          name: name.trim(),
          emoji: emoji,
          color: color,
          folderPath: folderPath,
          fileAddress: _displayPath(folderPath),
          hasDirHandle: true,
          isDefault: makeDefault,
          configFilePath: configFilePath,
          clearConfigFilePath: clearConfigFilePath,
        );
        next.add(updated);
      } else {
        final nextDefault = makeDefault ? false : c.isDefault;
        next.add(c.copyWith(isDefault: nextDefault));
      }
    }
    if (updated == null) return;

    var normalized = next;
    if (!normalized.any((c) => c.isDefault) && normalized.isNotEmpty) {
      normalized = normalized
          .asMap()
          .entries
          .map((e) => e.key == 0 ? e.value.copyWith(isDefault: true) : e.value)
          .toList();
    }
    for (final c in normalized) {
      await db.putContact(c);
    }
    state = state.copyWith(contacts: normalized);
  }

  Future<void> reorderContacts(int oldIndex, int newIndex) async {
    final list = [...state.contacts];
    if (oldIndex < 0 || oldIndex >= list.length) return;
    if (newIndex < 0 || newIndex >= list.length) return;
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);
    final normalized = list
        .asMap()
        .entries
        .map((e) => e.value.copyWith(sortOrder: e.key))
        .toList();
    for (final c in normalized) {
      await db.putContact(c);
    }
    state = state.copyWith(contacts: normalized);
  }

  Future<void> deleteContact(String id) async {
    final msgs = state.messagesByContact[id] ?? const <Message>[];
    for (final m in msgs) {
      await db.deleteMessage(m.id);
    }
    await db.deleteContact(id);

    var next = state.contacts.where((c) => c.id != id).toList();
    if (next.isNotEmpty && !next.any((c) => c.isDefault)) {
      next = next
          .asMap()
          .entries
          .map((e) => e.key == 0 ? e.value.copyWith(isDefault: true) : e.value)
          .toList();
      await db.putContact(next.first);
    }
    final nextMsgs = Map<String, List<Message>>.from(state.messagesByContact);
    nextMsgs.remove(id);

    String? activeId = state.activeContactId;
    if (activeId == id) {
      if (next.isEmpty) {
        activeId = null;
      } else {
        activeId = next
            .firstWhere((c) => c.isDefault, orElse: () => next.first)
            .id;
      }
    }
    state = state.copyWith(
      contacts: next,
      messagesByContact: nextMsgs,
      activeContactId: activeId,
    );
  }

  Future<void> setDefaultContact(String id) async {
    final next = state.contacts
        .map((c) => c.copyWith(isDefault: c.id == id))
        .toList();
    for (final c in next) {
      await db.putContact(c);
    }
    state = state.copyWith(contacts: next);
  }

  /// Re-bind folder: opens a system directory picker, persists absolute folderPath.
  /// Returns true on success, false if user cancelled.
  Future<bool> rebindFolder(String id) async {
    final folderPath = await _pickFolder();
    if (folderPath == null) return false;
    final next = state.contacts.map((c) {
      if (c.id == id) {
        return c.copyWith(
          hasDirHandle: true,
          folderPath: folderPath,
          fileAddress: _displayPath(folderPath),
        );
      }
      return c;
    }).toList();
    final updated = next.firstWhere((c) => c.id == id);
    await db.putContact(updated);
    state = state.copyWith(contacts: next);
    return true;
  }

  /// Launches the native directory picker. Returns the absolute path or null on cancel.
  Future<String?> _pickFolder() async {
    try {
      final result = await FilePicker.platform.getDirectoryPath();
      return result;
    } catch (_) {
      return null;
    }
  }

  /// Builds a concise display string for an absolute path (e.g. last 2 segments).
  String _displayPath(String absPath) {
    final norm = absPath.replaceAll('\\', '/').replaceAll(RegExp(r'/+$'), '');
    final parts = norm.split('/').where((s) => s.isNotEmpty).toList();
    if (parts.length <= 1) return absPath;
    return parts.sublist(parts.length - 2).join('/');
  }

  // ---------- config file ----------

  /// Opens a system JSON file picker and associates the selected path with
  /// [id]'s contact. If the user cancels the call is a no-op.
  Future<bool> bindConfigFile(String id) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (result == null || result.files.isEmpty) return false;
      final path = result.files.first.path;
      if (path == null) return false;
      final next = state.contacts.map((c) {
        if (c.id == id) return c.copyWith(configFilePath: path);
        return c;
      }).toList();
      final updated = next.firstWhere((c) => c.id == id);
      await db.putContact(updated);
      state = state.copyWith(contacts: next);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Clears the per-contact config file so the global settings take effect.
  Future<void> clearConfigFile(String id) async {
    final next = state.contacts.map((c) {
      if (c.id == id) return c.copyWith(clearConfigFilePath: true);
      return c;
    }).toList();
    final updated = next.firstWhere((c) => c.id == id);
    await db.putContact(updated);
    state = state.copyWith(contacts: next);
  }

  // ---------- messages ----------

  Future<void> loadMessages(String contactId) async {
    final rawMsgs = db.getMessagesByContact(contactId);
    final bgWorking = await PermissionService.isBackgroundWorking();
    final msgs = <Message>[];
    for (final msg in rawMsgs) {
      if (msg.status == MessageStatus.sending && !bgWorking) {
        final interrupted = msg.copyWith(
          status: MessageStatus.error,
          error: _stateText(state.settings.locale, 'taskInterrupted'),
        );
        await db.putMessage(interrupted);
        msgs.add(interrupted);
      } else {
        msgs.add(msg);
      }
    }
    final map = Map<String, List<Message>>.from(state.messagesByContact);
    map[contactId] = msgs;
    state = state.copyWith(messagesByContact: map);
  }

  Future<void> sendMessage(
    String text, [
    ImageInput? image,
    AudioInput? audio,
  ]) async {
    final contactId = state.activeContactId;
    if (contactId == null) return;
    await sendMessageToContact(contactId, text, image, audio);
  }

  Future<void> sendMessageToContact(
    String contactId,
    String text, [
    ImageInput? image,
    AudioInput? audio,
  ]) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty && image == null && audio == null) return;
    final contact = state.contacts.firstWhere(
      (c) => c.id == contactId,
      orElse: () => throw StateError('contact missing'),
    );
    if (state.sending) return;
    if (contact.folderPath == null || contact.folderPath!.isEmpty) {
      throw StateError(_stateText(state.settings.locale, 'folderMissing'));
    }
    unawaited(PermissionService.startKeepAliveService(working: true));

    // Save attachments to ../Attach relative to the bound note folder.
    final attachFolderPath = NoteWriter.attachmentFolderFor(
      contact.folderPath!,
    );
    String? imagePath;
    String? imagePreview;
    ImageInput? completionImage = image;
    if (image != null && contact.folderPath != null) {
      imagePath = '../Attach/${image.filename}';
      imagePreview = image.dataUrl;
      completionImage = ImageInput(image.dataUrl, imagePath);
      unawaited(
        NoteWriter.saveImageFromDataUrl(
          folderPath: attachFolderPath,
          dataUrl: image.dataUrl,
          filename: image.filename,
        ).then((path) {
          debugPrint('[文件保存] $path');
        }).catchError((_) {}),
      );
    }
    final audioPath = audio?.relativePath;

    final now = DateTime.now().millisecondsSinceEpoch;
    final userMsg = Message(
      id: const Uuid().v4(),
      contactId: contactId,
      role: MessageRole.user,
      content: trimmed,
      saved: false,
      status: MessageStatus.done,
      createdAt: now,
      imagePath: imagePath,
      imagePreview: imagePreview,
      audioPath: audioPath,
      audioDurationMs: audio?.durationMs,
    );
    final aiMsg = Message(
      id: const Uuid().v4(),
      contactId: contactId,
      role: MessageRole.assistant,
      content: '',
      saved: false,
      status: MessageStatus.sending,
      createdAt: now + 1,
    );

    final prev =
        state.messagesByContact[contactId] ??
        db.getMessagesByContact(contactId);
    final newMsgs = [...prev, userMsg, aiMsg];
    final map = Map<String, List<Message>>.from(state.messagesByContact);
    map[contactId] = newMsgs;
    state = state.copyWith(messagesByContact: map, sending: true);
    await db.putMessage(userMsg);
    await db.putMessage(aiMsg);

    // When running in the background worker isolate, execute the completion
    // directly (HTTP + file save). When running on the main Activity isolate,
    // hand the job off to [KeepAliveService]'s background engine so the work
    // survives the Activity being destroyed.
    if (isBackgroundIsolate) {
      unawaited(PermissionService.startKeepAliveService(working: true));
      final completion = _runCompletion(
        contact: contact,
        userMsg: userMsg,
        aiMsg: aiMsg,
        history: const [],
        currentText: _textForCompletion(trimmed, audio),
        image: completionImage,
      );
      unawaited(completion);
      return completion;
    }

    // Main isolate: enqueue the job. Completion (HTTP + saveMdNote) happens in
    // the background engine. The text passed to the engine is the completion
    // text (audio annotation already applied), so the engine does not need to
    // know about AudioInput. The aiMsgId lets the engine complete the very
    // placeholder ai row we just created (instead of creating a duplicate
    // user/ai pair).
    //
    // The image is NOT passed through the queue: its base64 dataUrl can be
    // several MB and round-tripping it through MethodChannel + SharedPreferences
    // is unreliable. Instead the background engine reads imagePreview /
    // imagePath straight from the user message row we just persisted.
    final completionText = _textForCompletion(trimmed, audio);
    await PermissionService.enqueueSendJob(
      contactId: contactId,
      text: completionText,
      aiMsgId: aiMsg.id,
    );
  }

  Future<void> retryMessage(String messageId) async {
    final contactId = state.activeContactId;
    if (contactId == null) return;
    final contact = state.contacts.firstWhere(
      (c) => c.id == contactId,
      orElse: () => throw StateError('contact missing'),
    );
    final msgs = state.messagesByContact[contactId] ?? const <Message>[];
    final idx = msgs.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;
    final aiMsg = msgs[idx];
    Message? userMsg;
    for (var i = idx - 1; i >= 0; i--) {
      if (msgs[i].role == MessageRole.user) {
        userMsg = msgs[i];
        break;
      }
    }
    final retryUserMsg = userMsg;
    if (retryUserMsg == null) return;
    if (state.sending) return;
    unawaited(PermissionService.startKeepAliveService(working: true));

    final updated = aiMsg.copyWith(
      status: MessageStatus.sending,
      content: '',
      clearError: true,
    );
    final map = Map<String, List<Message>>.from(state.messagesByContact);
    map[contactId] = msgs.map((m) => m.id == aiMsg.id ? updated : m).toList();
    state = state.copyWith(messagesByContact: map, sending: true);
    unawaited(db.putMessage(updated));
    unawaited(PermissionService.startKeepAliveService(working: true));

    final ImageInput? retryImage =
        retryUserMsg.imagePreview != null && retryUserMsg.imagePath != null
        ? ImageInput(retryUserMsg.imagePreview!, retryUserMsg.imagePath!)
        : null;

    if (isBackgroundIsolate) {
      unawaited(
        _runCompletion(
          contact: contact,
          userMsg: retryUserMsg,
          aiMsg: updated,
          history: const [],
          currentText: retryUserMsg.content,
          image: retryImage,
        ),
      );
      return;
    }

    // Main isolate: hand the retry off to the background engine. Pass the
    // ai message id so the engine completes this existing ai row rather than
    // creating a duplicate pair. As with [sendMessageToContact], the image is
    // not marshalled through the queue; the engine reads it from the DB.
    await PermissionService.enqueueSendJob(
      contactId: contactId,
      text: retryUserMsg.content,
      aiMsgId: updated.id,
    );
  }

  /// Run completion against an existing ai message placeholder (created and
  /// persisted by the main isolate). Used by [BackgroundSendRunner] when a
  /// job carries [aiMsgId]. Loads the ai row + its preceding user row + the
  /// contact from the database (the background isolate has its own freshly
  /// hydrated [AppNotifier]) and delegates to [_runCompletion].
  Future<void> runCompletionForExistingMessage(
    String aiMsgId, {
    required String text,
  }) async {
    // The background isolate has its own freshly hydrated AppNotifier with
    // the same SQLite database, so it can locate the ai placeholder + its
    // preceding user message + contact by scanning the persisted messages.
    final contacts = state.contacts;
    Message? aiMsg;
    Contact? contact;
    String? userText;
    ImageInput? imageInput;
    for (final c in contacts) {
      final list = db.getMessagesByContact(c.id);
      for (var i = 0; i < list.length; i++) {
        if (list[i].id == aiMsgId) {
          aiMsg = list[i];
          contact = c;
          for (var j = i - 1; j >= 0; j--) {
            if (list[j].role == MessageRole.user) {
              userText = list[j].content;
              if (list[j].imagePreview != null && list[j].imagePath != null) {
                imageInput = ImageInput(
                  list[j].imagePreview!,
                  list[j].imagePath!,
                );
              }
              break;
            }
          }
          break;
        }
      }
      if (aiMsg != null) break;
    }
    if (aiMsg == null || contact == null) return;
    final completionText = text.isEmpty ? (userText ?? '') : text;
    unawaited(PermissionService.startKeepAliveService(working: true));
    await _runCompletion(
      contact: contact,
      userMsg: _dummyUserMsg(contact.id, userText ?? ''),
      aiMsg: aiMsg,
      history: const [],
      currentText: completionText,
      image: imageInput,
    );
  }

  Message _dummyUserMsg(String contactId, String content) => Message(
        id: '__dummy_${DateTime.now().millisecondsSinceEpoch}',
        contactId: contactId,
        role: MessageRole.user,
        content: content,
        saved: true,
        status: MessageStatus.done,
        createdAt: 0,
      );

  String _textForCompletion(String text, AudioInput? audio) {
    if (audio == null) return text;
    final duration = (audio.durationMs / 1000).clamp(0, 30).toStringAsFixed(1);
    final line =
        '[已附带录音，文件名为 ${audio.relativePath}，时长约 ${duration}s。请在笔记中保留该录音附件嵌入：![[${audio.relativePath}]]。]';
    return text.trim().isEmpty ? line : '${text.trim()}\n\n$line';
  }

  Future<void> deleteMessagePair(String messageId) async {
    final contactId = state.activeContactId;
    if (contactId == null) return;
    final msgs = state.messagesByContact[contactId] ?? const <Message>[];
    final idx = msgs.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;

    final target = msgs[idx];
    final idsToDelete = <String>{target.id};
    if (target.role == MessageRole.assistant) {
      for (var i = idx - 1; i >= 0; i--) {
        if (msgs[i].role == MessageRole.user) {
          idsToDelete.add(msgs[i].id);
          break;
        }
      }
    } else {
      for (var i = idx + 1; i < msgs.length; i++) {
        if (msgs[i].role == MessageRole.assistant) {
          idsToDelete.add(msgs[i].id);
          break;
        }
      }
    }
    for (final id in idsToDelete) {
      await db.deleteMessage(id);
    }
    final next = msgs.where((m) => !idsToDelete.contains(m.id)).toList();
    final map = Map<String, List<Message>>.from(state.messagesByContact);
    map[contactId] = next;
    state = state.copyWith(messagesByContact: map);

    // refresh contact last-message
    final last = next.isNotEmpty ? next.last : null;
    String? lastMessage;
    int? lastMessageAt;
    if (last != null) {
      if (last.role == MessageRole.assistant) {
        lastMessage = _generatedNoteMessage(
          state.settings.locale,
          last.fileName ?? '',
        );
      } else {
        lastMessage = last.content.length > 40
            ? last.content.substring(0, 40)
            : last.content;
      }
      lastMessageAt = last.createdAt;
    }
    final nextContacts = state.contacts.map((c) {
      if (c.id != contactId) return c;
      return c.copyWith(
        lastMessage: lastMessage,
        lastMessageAt: lastMessageAt,
        messageCount: next.where((m) => m.role == MessageRole.assistant).length,
        clearLastMessage: last == null,
      );
    }).toList();
    final updated = nextContacts.firstWhere((c) => c.id == contactId);
    await db.putContact(updated);
    state = state.copyWith(contacts: nextContacts);
  }

  Future<void> clearChat(String contactId) async {
    final msgs = state.messagesByContact[contactId] ?? const <Message>[];
    for (final m in msgs) {
      await db.deleteMessage(m.id);
    }
    final nextContacts = state.contacts.map((c) {
      if (c.id != contactId) return c;
      return c.copyWith(clearLastMessage: true, messageCount: 0);
    }).toList();
    final c = nextContacts.firstWhere((c) => c.id == contactId);
    await db.putContact(c);
    final map = Map<String, List<Message>>.from(state.messagesByContact);
    map[contactId] = const [];
    state = state.copyWith(messagesByContact: map, contacts: nextContacts);
  }

  Future<void> reSaveMd(String messageId) async {
    final contactId = state.activeContactId;
    if (contactId == null) return;
    final contact = state.contacts.firstWhere(
      (c) => c.id == contactId,
      orElse: () => throw StateError('contact missing'),
    );
    final msgs = state.messagesByContact[contactId] ?? const <Message>[];
    final msg = msgs.firstWhere(
      (m) => m.id == messageId,
      orElse: () => throw StateError('msg missing'),
    );
    if (msg.role != MessageRole.assistant || msg.content.isEmpty) return;

    final content = _withSystemDateTimeFields(msg.content);
    final contentChanged = content != msg.content;
    final updatedMsg = contentChanged ? msg.copyWith(content: content) : msg;
    if (contentChanged) {
      await db.putMessage(updatedMsg);
      _patchAi(contactId, msg.id, updatedMsg);
    }
    final filename = updatedMsg.fileName ?? buildMdFilenameFromTitle(content);
    await _trySaveMd(
      contact,
      filename,
      content,
      updatedMsg,
      originalUserText: _previousUserText(msgs, msg.id),
    );
  }

  // ---------- search ----------

  /// Full-text search across all messages. Clears hits if [query] is empty.
  Future<void> searchMessages(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      state = state.copyWith(clearSearchHits: true);
      return;
    }
    final msgs = db.searchMessages(q);
    final contacts = state.contacts;
    final hits = <MessageSearchHit>[];
    for (final m in msgs) {
      if (m.content.isEmpty) continue;
      Contact? contact;
      for (final c in contacts) {
        if (c.id == m.contactId) {
          contact = c;
          break;
        }
      }
      if (contact == null) continue;
      hits.add(
        MessageSearchHit(
          message: m,
          contact: contact,
          snippet: _makeSnippet(m.content, q),
        ),
      );
    }
    state = state.copyWith(searchHits: hits);
  }

  static String _makeSnippet(String content, String query) {
    final lower = content.toLowerCase();
    final q = query.toLowerCase();
    final idx = lower.indexOf(q);
    if (idx == -1) {
      final trimmed = content.replaceAll(RegExp(r'\s+'), ' ').trim();
      return trimmed.length > 80 ? '${trimmed.substring(0, 80)}…' : trimmed;
    }
    final start = (idx - 30).clamp(0, content.length);
    final end = (idx + q.length + 40).clamp(0, content.length);
    var snippet = content
        .substring(start, end)
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (start > 0) snippet = '…$snippet';
    if (end < content.length) snippet = '$snippet…';
    return snippet;
  }

  // ---------- share ----------

  void consumePendingShare() {
    state = state.copyWith(clearPendingShare: true);
  }

  /// Called on app resume. Reconciles the in-memory `sending` flag with the
  /// background engine's actual state: when the background engine has finished
  /// (or was never started) but the UI still thinks it is sending, clear the
  /// flag and refresh the active contact's messages so the just-completed AI
  /// reply shows up immediately.
  Future<void> refreshOnResume() async {
    if (!state.sending) {
      // Nothing pending; still refresh the active contact to surface any
      // background-completed messages.
      final cid = state.activeContactId;
      if (cid != null) await loadMessages(cid);
      return;
    }
    final bgWorking = await PermissionService.isBackgroundWorking();
    if (bgWorking) {
      final cid = state.activeContactId;
      if (cid != null) await loadMessages(cid);
      return;
    }
    // Background finished: clear the flag and refresh.
    final cid = state.activeContactId;
    state = state.copyWith(sending: false);
    if (cid != null) await loadMessages(cid);
  }

  // ---------- recovery ----------

  /// On app resume / open: re-save the file for any assistant message that
  /// completed (content present) but whose file did not get saved (e.g. the
  /// background engine produced the note but the file write failed/never
  /// happened). This is a safety net so users never need to manually tap
  /// "re-save" after a background run that didn't persist the file.
  Future<void> recoverUnsavedOnOpen() async {
    final all = db.getAllMessages();
    for (final m in all) {
      if (m.role != MessageRole.assistant) continue;
      if (m.status != MessageStatus.done) continue;
      if (m.content.isEmpty) continue;
      if (m.saved) continue;
      Contact? contact;
      for (final c in state.contacts) {
        if (c.id == m.contactId) {
          contact = c;
          break;
        }
      }
      if (contact == null) continue;
      if (contact.folderPath == null || contact.folderPath!.isEmpty) continue;
      await _trySaveMd(
        contact,
        m.fileName ?? buildMdFilenameFromTitle(m.content),
        _withSystemDateTimeFields(m.content),
        m,
        originalUserText: '',
      );
    }
  }

  // ---------- settings ----------

  Future<void> saveSettings(Settings partial) async {
    final next = state.settings.copyWith(
      apiKey: partial.apiKey,
      baseUrl: partial.baseUrl,
      model: partial.model,
      apiFormat: partial.apiFormat,
      apiExtraParams: partial.apiExtraParams,
      outputExtension: normalizeOutputExtension(partial.outputExtension),
      maxTokens: partial.maxTokens,
      systemPrompt: partial.systemPrompt,
      temperature: partial.temperature,
      theme: partial.theme,
      themeHue: partial.themeHue,
      fontScale: partial.fontScale,
      locale: partial.locale,
    );
    await db.saveSettings(next);
    state = state.copyWith(settings: next);
  }

  Future<void> refreshPermission() async {
    final granted = await PermissionService.isAllFilesAccessGranted();
    if (granted && _extStorageRoot == null) {
      _extStorageRoot = await PermissionService.getExternalStoragePath();
    }
    state = state.copyWith(allFilesGranted: granted);
  }

  Future<void> requestPermission() async {
    await PermissionService.openAllFilesAccessSettings();
  }

  Future<void> ensureBackgroundWorkService() async {
    await PermissionService.startKeepAliveService(working: state.sending);
  }

  // ---------- completion + save ----------

  /// Loads the global [Settings] and overlays any fields declared in the
  /// contact's per-note config JSON file. Missing keys fall back to global.
  Future<Settings> _loadMergedSettings(Contact contact) async {
    final global = state.settings;
    final path = contact.configFilePath;
    if (path == null) return global;
    try {
      final file = File(path);
      if (!await file.exists()) return global;
      final raw = await file.readAsString();
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return Settings(
        apiKey: (map['apiKey'] as String?) ?? global.apiKey,
        baseUrl: (map['baseUrl'] as String?) ?? global.baseUrl,
        model: (map['model'] as String?) ?? global.model,
        apiFormat: (map['apiFormat'] as String?) ?? global.apiFormat,
        apiExtraParams:
            (map['apiExtraParams'] as String?) ?? global.apiExtraParams,
        outputExtension: normalizeOutputExtension(
          (map['outputExtension'] as String?) ?? global.outputExtension,
        ),
        maxTokens: (map['maxTokens'] as num?)?.toInt() ?? global.maxTokens,
        systemPrompt:
            (map['systemPrompt'] as String?) ?? global.systemPrompt,
        temperature:
            (map['temperature'] as num?)?.toDouble() ?? global.temperature,
        theme: (map['theme'] as String?) ?? global.theme,
        themeHue: (map['themeHue'] as num?)?.toInt() ?? global.themeHue,
        fontScale:
            (map['fontScale'] as num?)?.toDouble() ?? global.fontScale,
        locale: (map['locale'] as String?) ?? global.locale,
      );
    } catch (_) {
      return global;
    }
  }

  Future<void> _runCompletion({
    required Contact contact,
    required Message userMsg,
    required Message aiMsg,
    required List<HistoryMsg> history,
    required String currentText,
    ImageInput? image,
  }) async {
    final settings = await _loadMergedSettings(contact);
    final cid = contact.id;
    try {
      if (settings.apiKey.isEmpty) {
        throw ApiException(_stateText(settings.locale, 'apiMissingFull'));
      }
      debugPrint('[发送] ${settings.apiFormat} 请求，模型：${settings.model}');
      final content = await callOpenAIClient(
        systemPrompt: settings.systemPrompt,
        message: currentText,
        history: history,
        apiKey: settings.apiKey,
        baseUrl: settings.baseUrl,
        model: settings.model,
        apiFormat: settings.apiFormat,
        apiExtraParams: settings.apiExtraParams,
        temperature: settings.temperature,
        maxTokens: settings.maxTokens,
        locale: settings.locale,
        image: image,
      );
      debugPrint('[接收] ${content.length} 个字符');
      final trimmed = content.trim();
      if (trimmed.isEmpty) {
        throw ApiException(_stateText(settings.locale, 'emptyAi'));
      }
      final noteContent = _withSystemDateTimeFields(trimmed);

      final filename = replaceExtension(
        buildMdFilenameFromTitle(noteContent),
        settings.outputExtension,
      );
      debugPrint('[文件生成] $filename');
      final updatedAi = aiMsg.copyWith(
        content: noteContent,
        status: MessageStatus.done,
        fileName: filename,
        saved: false,
        clearError: true,
      );
      _patchAi(cid, aiMsg.id, updatedAi);
      await db.putMessage(updatedAi);

      await _trySaveMd(
        contact,
        filename,
        noteContent,
        updatedAi,
        originalUserText: userMsg.content,
      );

      final updatedContact = contact.copyWith(
        lastMessage: _generatedNoteMessage(settings.locale, filename),
        lastMessageAt: DateTime.now().millisecondsSinceEpoch,
        messageCount: contact.messageCount + 1,
      );
      await db.putContact(updatedContact);
      state = state.copyWith(
        contacts: state.contacts
            .map((c) => c.id == updatedContact.id ? updatedContact : c)
            .toList(),
      );
    } catch (e) {
      final err = e.toString();
      final updatedAi = aiMsg.copyWith(status: MessageStatus.error, error: err);
      _patchAi(cid, aiMsg.id, updatedAi);
      await db.putMessage(updatedAi);
    } finally {
      state = state.copyWith(sending: false);
      unawaited(PermissionService.startKeepAliveService());
    }
  }

  void _patchAi(String cid, String aiId, Message updated) {
    final map = Map<String, List<Message>>.from(state.messagesByContact);
    final list = (map[cid] ?? const <Message>[])
        .map((m) => m.id == aiId ? updated : m)
        .toList();
    map[cid] = list;
    state = state.copyWith(messagesByContact: map);
  }

  Future<void> _trySaveMd(
    Contact contact,
    String filename,
    String content,
    Message msg, {
    String? originalUserText,
  }) async {
    final cid = contact.id;
    bool saved = false;
    String? saveError;
    try {
      if (contact.folderPath == null || contact.folderPath!.isEmpty) {
        saved = false;
      } else {
        final path = await NoteWriter.saveMdNote(
          folderPath: contact.folderPath!,
          filename: filename,
          content: _withOriginalUserDetails(content, originalUserText ?? ''),
        );
        debugPrint('[文件保存] $path');
        saved = true;
      }
    } catch (e) {
      saved = false;
      saveError = e.toString();
    }
    final updated = saved
        ? msg.copyWith(saved: true, clearError: true)
        : msg.copyWith(saved: false, error: saveError ?? msg.error);
    await db.putMessage(updated);
    _patchAi(cid, msg.id, updated);
  }

  // ---------- helpers ----------

  String _previousUserText(List<Message> messages, String assistantId) {
    final idx = messages.indexWhere((m) => m.id == assistantId);
    if (idx == -1) return '';
    for (var i = idx - 1; i >= 0; i--) {
      if (messages[i].role == MessageRole.user) {
        return messages[i].content;
      }
    }
    return '';
  }

  String _withOriginalUserDetails(String content, String originalUserText) {
    final raw = originalUserText.trim();
    final shown = raw.isEmpty ? '（无文本内容）' : _escapeHtml(raw);
    return '${content.trimRight()}\n\n'
        '<details>\n'
        '<summary>原始用户发送文本</summary>\n\n'
        '<pre>$shown</pre>\n\n'
        '</details>';
  }

  String _withSystemDateTimeFields(String content) {
    final lines = content.split(RegExp(r'\r?\n'));
    if (lines.isEmpty || lines.first.trim() != '---') return content;

    final end = lines.indexWhere((line) => line.trim() == '---', 1);
    if (end == -1) return content;

    final now = DateTime.now();
    final date = _formatDate(now);
    final time = _formatTime(now);
    final updated = <String>[];
    var inserted = false;

    for (var i = 0; i < lines.length; i++) {
      if (i > 0 &&
          i < end &&
          RegExp(
            r'^time\s*:',
            caseSensitive: false,
          ).hasMatch(lines[i].trim())) {
        continue;
      }

      updated.add(lines[i]);
      if (i > 0 &&
          i < end &&
          RegExp(
            r'^date\s*:',
            caseSensitive: false,
          ).hasMatch(lines[i].trim())) {
        updated[updated.length - 1] = 'date: $date';
        updated.add('time: $time');
        inserted = true;
      }
    }

    if (!inserted) {
      final insertAt = updated.indexWhere((line) => line.trim() == '---', 1);
      if (insertAt > 0) {
        updated.insertAll(insertAt, ['date: $date', 'time: $time']);
      }
    }

    return updated.join('\n');
  }

  String _formatDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  String _formatTime(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}:${value.second.toString().padLeft(2, '0')}';

  String _escapeHtml(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;');
  }

  String _randomEmoji() {
    final idx = DateTime.now().millisecondsSinceEpoch % avatarEmojis.length;
    return avatarEmojis[idx];
  }

  int _randomHue() {
    final idx = DateTime.now().microsecondsSinceEpoch % avatarHues.length;
    return avatarHues[idx];
  }
}

String _generatedNoteMessage(String locale, String filename) {
  return switch (locale) {
    'en' => 'Note generated · $filename',
    'fr' => 'Note générée · $filename',
    'ru' => 'Заметка создана · $filename',
    'es' => 'Nota generada · $filename',
    'ja' => 'ノートを生成しました · $filename',
    _ => '已生成笔记· $filename',
  };
}

String _stateText(String locale, String key) {
  final normalized = locale == 'system' ? 'zh' : locale;
  return switch ((normalized, key)) {
    ('en', 'folderMissing') =>
      'This note has no save folder. Tap Rebind folder first.',
    ('fr', 'folderMissing') =>
      'Cette note n’a pas de dossier. Touchez d’abord Relier le dossier.',
    ('ru', 'folderMissing') =>
      'У этой заметки нет папки сохранения. Сначала перепривяжите папку.',
    ('es', 'folderMissing') =>
      'Esta nota no tiene carpeta. Vuelve a vincularla primero.',
    ('ja', 'folderMissing') => 'このノートには保存フォルダがありません。先にフォルダを再設定してください。',
    ('en', 'apiMissingFull') =>
      'Fill in API Key / Base URL / Model in Settings first.',
    ('fr', 'apiMissingFull') =>
      'Renseignez d’abord API Key / Base URL / Modèle dans Réglages.',
    ('ru', 'apiMissingFull') =>
      'Сначала заполните API Key / Base URL / модель в настройках.',
    ('es', 'apiMissingFull') =>
      'Rellena primero API Key / Base URL / modelo en Ajustes.',
    ('ja', 'apiMissingFull') => '先に設定で API Key / Base URL / モデルを入力してください。',
    ('en', 'emptyAi') => 'AI returned empty content',
    ('fr', 'emptyAi') => 'L’IA a renvoyé un contenu vide',
    ('ru', 'emptyAi') => 'ИИ вернул пустой ответ',
    ('es', 'emptyAi') => 'La IA devolvió contenido vacío',
    ('ja', 'emptyAi') => 'AI の返答が空です',
    ('en', 'taskInterrupted') =>
      'Task was interrupted. You can retry or delete it.',
    ('fr', 'taskInterrupted') =>
      'La tâche a été interrompue. Vous pouvez la réessayer ou la supprimer.',
    ('ru', 'taskInterrupted') =>
      'Задача была прервана. Можно повторить или удалить её.',
    ('es', 'taskInterrupted') =>
      'La tarea se interrumpió. Puedes reintentarla o eliminarla.',
    ('ja', 'taskInterrupted') => 'タスクが中断されました。再試行または削除できます。',
    (_, 'folderMissing') => '当前笔记未绑定保存文件夹，请先点击「重新绑定」选择文件夹',
    (_, 'apiMissingFull') => '请先在「设置」中填写 API Key / Base URL / 模型。',
    (_, 'emptyAi') => 'AI 返回为空',
    (_, 'taskInterrupted') => '任务已中断，可重试或删除',
    _ => '当前笔记未绑定保存文件夹，请先点击「重新绑定」选择文件夹',
  };
}
