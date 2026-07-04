import 'package:uuid/uuid.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';
import '../domain/default_settings.dart';
import '../domain/filename.dart';
import '../domain/models.dart';
import '../domain/search_hit.dart';
import '../services/note_writer.dart';
import '../services/openai_client.dart';
import '../services/share_intent.dart';

export '../domain/default_settings.dart'
    show
        defaultSettings,
        defaultSystemPrompt,
        avatarEmojis,
        avatarHues;
export '../domain/models.dart' show Contact, Message, Settings;
export '../domain/search_hit.dart' show MessageSearchHit;
export '../services/openai_client.dart' show ImageInput, ApiException;

enum TabKey { address, chat, settings }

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
      maxTokens: 2048,
      systemPrompt: '',
      temperature: 0.6,
      theme: 'system',
      themeHue: 150,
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
      pendingShare:
          clearPendingShare ? null : pendingShare ?? this.pendingShare,
      allFilesGranted: allFilesGranted ?? this.allFilesGranted,
      searchHits: clearSearchHits ? const [] : searchHits ?? this.searchHits,
    );
  }
}

class AppNotifier extends StateNotifier<AppState> {
  AppNotifier() : super(const AppState());

  DatabaseService? _db;
  String? _extStorageRoot;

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
      await _checkShareIntent();
    } catch (e) {
      // ignore: avoid_print
      print('hydrate failed: $e');
      state = state.copyWith(hydrated: true);
    }
  }

  Future<void> _checkShareIntent() async {
    final payload = await ShareIntentService.getLaunchIntent();
    if (payload == null) return;
    if (payload.isEmpty) return;

    // Open default contact's chat (if any), so the user can review the
    // pending share before sending.
    final def = _defaultContact();
    if (def != null) {
      state = state.copyWith(
        activeContactId: def.id,
        activeTab: TabKey.chat,
      );
      await loadMessages(def.id);
    } else {
      state = state.copyWith(activeTab: TabKey.chat);
    }

    state = state.copyWith(
      pendingShare: PendingShare(
        text: payload.text,
        imageDataUrl: payload.image?.dataUrl,
      ),
    );

    // Mark the launch intent as consumed so reopening the app from
    // launcher won't re-trigger the same share.
    await ShareIntentService.clearLaunchIntent();
  }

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
      state = state.copyWith(
        activeContactId: def.id,
        activeTab: TabKey.chat,
      );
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

  // ---------- contacts ----------

  Future<Contact> addContact({
    required String name,
    required String folderPath,
    String? emoji,
    bool makeDefault = false,
  }) async {
    final id = const Uuid().v4();
    final isFirst = state.contacts.isEmpty;
    final isDefault = makeDefault || isFirst;
    final display = _displayPath(folderPath);

    final contact = Contact(
      id: id,
      name: name.trim(),
      emoji: emoji ?? _randomEmoji(),
      color: _randomHue().toString(),
      fileAddress: display,
      folderPath: folderPath,
      hasDirHandle: true,
      isDefault: isDefault,
      createdAt: DateTime.now().millisecondsSinceEpoch,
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
        activeId = next.firstWhere(
          (c) => c.isDefault,
          orElse: () => next.first,
        ).id;
      }
    }
    state = state.copyWith(
      contacts: next,
      messagesByContact: nextMsgs,
      activeContactId: activeId,
    );
  }

  Future<void> setDefaultContact(String id) async {
    final next =
        state.contacts.map((c) => c.copyWith(isDefault: c.id == id)).toList();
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

  // ---------- messages ----------

  Future<void> loadMessages(String contactId) async {
    final msgs = db.getMessagesByContact(contactId);
    final map = Map<String, List<Message>>.from(state.messagesByContact);
    map[contactId] = msgs;
    state = state.copyWith(messagesByContact: map);
  }

  Future<void> sendMessage(String text, [ImageInput? image]) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty && image == null) return;
    final contactId = state.activeContactId;
    if (contactId == null) return;
    final contact = state.contacts.firstWhere((c) => c.id == contactId,
        orElse: () => throw StateError('contact missing'));
    if (state.sending) return;
    if (contact.folderPath == null || contact.folderPath!.isEmpty) {
      throw StateError('当前笔记未绑定保存文件夹，请先点击「重新绑定」选择文件夹');
    }

    // Save image (if any) to the contact's bound folderPath.
    String? imagePath;
    String? imagePreview;
    if (image != null && contact.folderPath != null) {
      try {
        final path = await NoteWriter.saveImageFromDataUrl(
          folderPath: contact.folderPath!,
          dataUrl: image.dataUrl,
        );
        imagePath = path.split('/').last;
        imagePreview = image.dataUrl;
      } catch (e) {
        // ignore: avoid_print
        print('save image failed: $e');
      }
    }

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

    final prev = state.messagesByContact[contactId] ?? const <Message>[];
    final newMsgs = [...prev, userMsg, aiMsg];
    final map = Map<String, List<Message>>.from(state.messagesByContact);
    map[contactId] = newMsgs;
    state = state.copyWith(messagesByContact: map, sending: true);
    await db.putMessage(userMsg);
    await db.putMessage(aiMsg);

    final historySrc = prev
        .where((m) =>
            m.role == MessageRole.user ||
            (m.role == MessageRole.assistant && m.content.isNotEmpty))
        .toList();
    final historyTail =
        historySrc.sublist(historySrc.length >= 10 ? historySrc.length - 10 : 0);
    final history = historyTail.map((m) => HistoryMsg(m.role, m.content)).toList();

    await _runCompletion(
      contact: contact,
      userMsg: userMsg,
      aiMsg: aiMsg,
      history: history,
      currentText: trimmed,
      image: image,
    );
  }

  Future<void> retryMessage(String messageId) async {
    final contactId = state.activeContactId;
    if (contactId == null) return;
    final contact = state.contacts.firstWhere((c) => c.id == contactId,
        orElse: () => throw StateError('contact missing'));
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
    if (userMsg == null) return;
    if (state.sending) return;

    final historySrc = msgs
        .sublist(0, idx)
        .where((m) =>
            m.role == MessageRole.user ||
            (m.role == MessageRole.assistant && m.content.isNotEmpty))
        .toList();
    final historyTail =
        historySrc.sublist(historySrc.length >= 10 ? historySrc.length - 10 : 0);
    final history = historyTail.map((m) => HistoryMsg(m.role, m.content)).toList();

    final updated = aiMsg.copyWith(
      status: MessageStatus.sending,
      content: '',
      clearError: true,
    );
    final map = Map<String, List<Message>>.from(state.messagesByContact);
    map[contactId] = msgs.map((m) => m.id == aiMsg.id ? updated : m).toList();
    state = state.copyWith(messagesByContact: map, sending: true);
    await db.putMessage(updated);

    final ImageInput? retryImage = (userMsg.imagePreview != null &&
            userMsg.imagePath != null)
        ? ImageInput(userMsg.imagePreview!, userMsg.imagePath!)
        : null;

    await _runCompletion(
      contact: contact,
      userMsg: userMsg,
      aiMsg: updated,
      history: history,
      currentText: userMsg.content,
      image: retryImage,
    );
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
        lastMessage = '已生成笔记· ${last.fileName ?? ''}';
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
      return c.copyWith(
        clearLastMessage: true,
        messageCount: 0,
      );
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
    final contact = state.contacts.firstWhere((c) => c.id == contactId,
        orElse: () => throw StateError('contact missing'));
    final msgs = state.messagesByContact[contactId] ?? const <Message>[];
    final msg = msgs.firstWhere((m) => m.id == messageId,
        orElse: () => throw StateError('msg missing'));
    if (msg.role != MessageRole.assistant || msg.content.isEmpty) return;

    final filename =
        msg.fileName ?? buildMdFilename(contact.name, msg.createdAt);
    await _trySaveMd(contact, filename, msg.content, msg);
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
      hits.add(MessageSearchHit(
        message: m,
        contact: contact,
        snippet: _makeSnippet(m.content, q),
      ));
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
    var snippet = content.substring(start, end).replaceAll(RegExp(r'\s+'), ' ').trim();
    if (start > 0) snippet = '…$snippet';
    if (end < content.length) snippet = '$snippet…';
    return snippet;
  }

  // ---------- share ----------

  void consumePendingShare() {
    state = state.copyWith(clearPendingShare: true);
  }

  // ---------- settings ----------

  Future<void> saveSettings(Settings partial) async {
    final next = state.settings.copyWith(
      apiKey: partial.apiKey,
      baseUrl: partial.baseUrl,
      model: partial.model,
      maxTokens: partial.maxTokens,
      systemPrompt: partial.systemPrompt,
      temperature: partial.temperature,
      theme: partial.theme,
      themeHue: partial.themeHue,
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

  // ---------- completion + save ----------

  Future<void> _runCompletion({
    required Contact contact,
    required Message userMsg,
    required Message aiMsg,
    required List<HistoryMsg> history,
    required String currentText,
    ImageInput? image,
  }) async {
    final settings = state.settings;
    final cid = contact.id;
    try {
      if (settings.apiKey.isEmpty) {
        throw ApiException('请先在「设置」中填写 API Key / Base URL / 模型。');
      }
      final content = await callOpenAIClient(
        systemPrompt: settings.systemPrompt,
        message: currentText,
        history: history,
        apiKey: settings.apiKey,
        baseUrl: settings.baseUrl,
        model: settings.model,
        temperature: settings.temperature,
        maxTokens: settings.maxTokens,
        image: image,
      );
      final trimmed = content.trim();
      if (trimmed.isEmpty) throw ApiException('AI 返回为空');

      final filename = buildMdFilename(contact.name, aiMsg.createdAt);
      final updatedAi = aiMsg.copyWith(
        content: trimmed,
        status: MessageStatus.done,
        fileName: filename,
        saved: false,
        clearError: true,
      );
      _patchAi(cid, aiMsg.id, updatedAi);
      await db.putMessage(updatedAi);

      await _trySaveMd(contact, filename, trimmed, updatedAi);

      final updatedContact = contact.copyWith(
        lastMessage: '已生成笔记· $filename',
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
      final updatedAi =
          aiMsg.copyWith(status: MessageStatus.error, error: err);
      _patchAi(cid, aiMsg.id, updatedAi);
      await db.putMessage(updatedAi);
    } finally {
      state = state.copyWith(sending: false);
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
    Message msg,
  ) async {
    final cid = contact.id;
    bool saved = false;
    try {
      if (contact.folderPath == null || contact.folderPath!.isEmpty) {
        saved = false;
      } else {
        await NoteWriter.saveMdNote(
          folderPath: contact.folderPath!,
          filename: filename,
          content: content,
        );
        saved = true;
      }
    } catch (e) {
      // ignore: avoid_print
      print('save md failed: $e');
      saved = false;
    }
    final updated = msg.copyWith(saved: saved);
    await db.putMessage(updated);
    _patchAi(cid, msg.id, updated);
  }

  // ---------- helpers ----------

  String _randomEmoji() {
    final idx = DateTime.now().millisecondsSinceEpoch % avatarEmojis.length;
    return avatarEmojis[idx];
  }

  int _randomHue() {
    final idx = DateTime.now().microsecondsSinceEpoch % avatarHues.length;
    return avatarHues[idx];
  }
}
