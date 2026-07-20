import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../domain/default_settings.dart';
import '../domain/filename.dart';
import '../domain/models.dart';

const String _settingsKey = 'app-settings';

class DatabaseService {
  DatabaseService._(this._db);

  final Database _db;

  static Future<DatabaseService> open() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'chat2note.db'));
    final db = sqlite3.open(file.path);

    db.execute('''
      CREATE TABLE IF NOT EXISTS contacts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        emoji TEXT NOT NULL,
        color TEXT NOT NULL,
        file_address TEXT NOT NULL,
        folder_path TEXT,
        config_file_path TEXT,
        has_dir_handle INTEGER NOT NULL DEFAULT 0,
        is_default INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        last_message TEXT,
        last_message_at INTEGER,
        message_count INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    // Migration: add folder_path column for existing DBs.
    final cols = db
        .select("PRAGMA table_info(contacts)")
        .map((r) => r['name'] as String)
        .toSet();
    if (!cols.contains('folder_path')) {
      db.execute('ALTER TABLE contacts ADD COLUMN folder_path TEXT');
    }
    if (!cols.contains('sort_order')) {
      db.execute(
        'ALTER TABLE contacts ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0',
      );
      final rows = db.select(
        'SELECT id FROM contacts ORDER BY created_at DESC',
      );
      for (var i = 0; i < rows.length; i++) {
        db.execute('UPDATE contacts SET sort_order = ? WHERE id = ?', [
          i,
          rows[i]['id'] as String,
        ]);
      }
    }
    if (!cols.contains('config_file_path')) {
      db.execute('ALTER TABLE contacts ADD COLUMN config_file_path TEXT');
    }
    db.execute('''
      CREATE TABLE IF NOT EXISTS messages (
        id TEXT PRIMARY KEY,
        contact_id TEXT NOT NULL,
        role TEXT NOT NULL,
        content TEXT NOT NULL DEFAULT '',
        file_name TEXT,
        saved INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'done',
        error TEXT,
        created_at INTEGER NOT NULL,
        image_path TEXT,
        image_preview TEXT,
        audio_path TEXT,
        audio_duration_ms INTEGER
      )
    ''');
    final messageCols = db
        .select("PRAGMA table_info(messages)")
        .map((r) => r['name'] as String)
        .toSet();
    if (!messageCols.contains('audio_path')) {
      db.execute('ALTER TABLE messages ADD COLUMN audio_path TEXT');
    }
    if (!messageCols.contains('audio_duration_ms')) {
      db.execute('ALTER TABLE messages ADD COLUMN audio_duration_ms INTEGER');
    }
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_messages_contact ON messages(contact_id)',
    );
    db.execute('''
      CREATE TABLE IF NOT EXISTS settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    return DatabaseService._(db);
  }

  void close() => _db.dispose();

  // ---------------- Contacts ----------------

  List<Contact> getAllContacts() {
    final rows = _db.select(
      'SELECT * FROM contacts ORDER BY sort_order ASC, created_at DESC',
    );
    return rows.map(_contactFromRow).toList();
  }

  Future<void> putContact(Contact c) async {
    _db.execute(
      '''
      INSERT INTO contacts (
        id, name, emoji, color, file_address, folder_path, config_file_path,
        has_dir_handle, is_default, created_at, last_message, last_message_at,
        message_count, sort_order
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        name=excluded.name,
        emoji=excluded.emoji,
        color=excluded.color,
        file_address=excluded.file_address,
        folder_path=excluded.folder_path,
        config_file_path=excluded.config_file_path,
        has_dir_handle=excluded.has_dir_handle,
        is_default=excluded.is_default,
        created_at=excluded.created_at,
        last_message=excluded.last_message,
        last_message_at=excluded.last_message_at,
        message_count=excluded.message_count,
        sort_order=excluded.sort_order
    ''',
      [
        c.id,
        c.name,
        c.emoji,
        c.color,
        c.fileAddress,
        c.folderPath,
        c.configFilePath,
        c.hasDirHandle ? 1 : 0,
        c.isDefault ? 1 : 0,
        c.createdAt,
        c.lastMessage,
        c.lastMessageAt,
        c.messageCount,
        c.sortOrder,
      ],
    );
  }

  Future<void> deleteContact(String id) async {
    _db.execute('DELETE FROM messages WHERE contact_id = ?', [id]);
    _db.execute('DELETE FROM contacts WHERE id = ?', [id]);
  }

  // ---------------- Messages ----------------

  List<Message> getMessagesByContact(String contactId) {
    final rows = _db.select(
      'SELECT * FROM messages WHERE contact_id = ? ORDER BY created_at ASC',
      [contactId],
    );
    return rows.map(_messageFromRow).toList();
  }

  List<Message> getAllMessages() {
    final rows = _db.select('SELECT * FROM messages ORDER BY created_at DESC');
    return rows.map(_messageFromRow).toList();
  }

  /// Full-text search on message content (LIKE-based, limited to 200 hits).
  List<Message> searchMessages(String query) {
    final q = query.trim();
    if (q.isEmpty) return const <Message>[];
    final rows = _db.select(
      'SELECT * FROM messages WHERE content LIKE ? ORDER BY created_at DESC LIMIT 200',
      ['%$q%'],
    );
    return rows.map(_messageFromRow).toList();
  }

  Future<void> putMessage(Message m) async {
    _db.execute(
      '''
      INSERT INTO messages (
        id, contact_id, role, content, file_name, saved, status, error,
        created_at, image_path, image_preview, audio_path, audio_duration_ms
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        contact_id=excluded.contact_id,
        role=excluded.role,
        content=excluded.content,
        file_name=excluded.file_name,
        saved=excluded.saved,
        status=excluded.status,
        error=excluded.error,
        created_at=excluded.created_at,
        image_path=excluded.image_path,
        image_preview=excluded.image_preview,
        audio_path=excluded.audio_path,
        audio_duration_ms=excluded.audio_duration_ms
    ''',
      [
        m.id,
        m.contactId,
        messageRoleToString(m.role),
        m.content,
        m.fileName,
        m.saved ? 1 : 0,
        messageStatusToString(m.status),
        m.error,
        m.createdAt,
        m.imagePath,
        m.imagePreview,
        m.audioPath,
        m.audioDurationMs,
      ],
    );
  }

  Future<void> deleteMessage(String id) async {
    _db.execute('DELETE FROM messages WHERE id = ?', [id]);
  }

  // ---------------- Settings ----------------

  Settings? getSettings() {
    final rows = _db.select('SELECT value FROM settings WHERE key = ?', [
      _settingsKey,
    ]);
    if (rows.isEmpty) return null;
    return _settingsFromJson(rows.first['value'] as String);
  }

  Future<void> saveSettings(Settings s) async {
    _db.execute(
      '''
      INSERT INTO settings (key, value) VALUES (?, ?)
      ON CONFLICT(key) DO UPDATE SET value=excluded.value
    ''',
      [_settingsKey, _settingsToJson(s)],
    );
  }

  // -------- helpers --------

  Contact _contactFromRow(Row r) {
    return Contact(
      id: r['id'] as String,
      name: r['name'] as String,
      emoji: r['emoji'] as String,
      color: r['color'] as String,
      fileAddress: r['file_address'] as String,
      folderPath: r['folder_path'] as String?,
      configFilePath: r['config_file_path'] as String?,
      hasDirHandle: (r['has_dir_handle'] as int) == 1,
      isDefault: (r['is_default'] as int) == 1,
      createdAt: r['created_at'] as int,
      sortOrder: (r['sort_order'] as int?) ?? 0,
      lastMessage: r['last_message'] as String?,
      lastMessageAt: r['last_message_at'] as int?,
      messageCount: r['message_count'] as int,
    );
  }

  Message _messageFromRow(Row r) {
    return Message(
      id: r['id'] as String,
      contactId: r['contact_id'] as String,
      role: parseMessageRole(r['role'] as String),
      content: (r['content'] as String?) ?? '',
      fileName: r['file_name'] as String?,
      saved: (r['saved'] as int) == 1,
      status: parseMessageStatus(r['status'] as String),
      error: r['error'] as String?,
      createdAt: r['created_at'] as int,
      imagePath: r['image_path'] as String?,
      imagePreview: r['image_preview'] as String?,
      audioPath: r['audio_path'] as String?,
      audioDurationMs: r['audio_duration_ms'] as int?,
    );
  }
}

String _settingsToJson(Settings s) {
  final map = <String, dynamic>{
    'apiKey': s.apiKey,
    'baseUrl': s.baseUrl,
    'model': s.model,
    'apiFormat': s.apiFormat,
    'apiExtraParams': s.apiExtraParams,
    'outputExtension': s.outputExtension,
    'maxTokens': s.maxTokens,
    'systemPrompt': s.systemPrompt,
    'temperature': s.temperature,
    'theme': s.theme,
    'themeHue': s.themeHue,
    'fontScale': s.fontScale,
    'locale': s.locale,
  };
  return jsonEncode(map);
}

Settings _settingsFromJson(String raw) {
  final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
  return Settings(
    apiKey: (map['apiKey'] as String?) ?? '',
    baseUrl: (map['baseUrl'] as String?) ?? defaultBaseUrl,
    model: (map['model'] as String?) ?? defaultModel,
    apiFormat: (map['apiFormat'] as String?) ?? defaultApiFormat,
    apiExtraParams: (map['apiExtraParams'] as String?) ?? defaultApiExtraParams,
    outputExtension: normalizeOutputExtension(
      (map['outputExtension'] as String?) ?? defaultOutputExtension,
    ),
    maxTokens: (map['maxTokens'] as num?)?.toInt() ?? defaultMaxTokens,
    systemPrompt: (map['systemPrompt'] as String?) ?? defaultSystemPrompt,
    temperature: (map['temperature'] as num?)?.toDouble() ?? defaultTemperature,
    theme: (map['theme'] as String?) ?? defaultTheme,
    themeHue: (map['themeHue'] as num?)?.toInt() ?? defaultThemeHue,
    fontScale: (map['fontScale'] as num?)?.toDouble() ?? defaultFontScale,
    locale: (map['locale'] as String?) ?? defaultLocale,
  );
}

