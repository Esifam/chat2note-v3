class Contact {
  final String id;
  final String name;
  final String emoji;
  final String color;
  final String fileAddress;
  final String? folderPath;
  final String? configFilePath;
  final bool hasDirHandle;
  final bool isDefault;
  final int createdAt;
  final int sortOrder;
  final String? lastMessage;
  final int? lastMessageAt;
  final int messageCount;

  Contact({
    required this.id,
    required this.name,
    required this.emoji,
    required this.color,
    required this.fileAddress,
    this.folderPath,
    this.configFilePath,
    required this.hasDirHandle,
    required this.isDefault,
    required this.createdAt,
    required this.sortOrder,
    this.lastMessage,
    this.lastMessageAt,
    required this.messageCount,
  });

  Contact copyWith({
    String? id,
    String? name,
    String? emoji,
    String? color,
    String? fileAddress,
    String? folderPath,
    bool clearFolderPath = false,
    String? configFilePath,
    bool clearConfigFilePath = false,
    bool? hasDirHandle,
    bool? isDefault,
    int? createdAt,
    int? sortOrder,
    String? lastMessage,
    int? lastMessageAt,
    int? messageCount,
    bool clearLastMessage = false,
  }) {
    return Contact(
      id: id ?? this.id,
      name: name ?? this.name,
      emoji: emoji ?? this.emoji,
      color: color ?? this.color,
      fileAddress: fileAddress ?? this.fileAddress,
      folderPath: clearFolderPath ? null : folderPath ?? this.folderPath,
      configFilePath:
          clearConfigFilePath ? null : configFilePath ?? this.configFilePath,
      hasDirHandle: hasDirHandle ?? this.hasDirHandle,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      sortOrder: sortOrder ?? this.sortOrder,
      lastMessage: clearLastMessage ? null : lastMessage ?? this.lastMessage,
      lastMessageAt: clearLastMessage ? null : lastMessageAt ?? this.lastMessageAt,
      messageCount: messageCount ?? this.messageCount,
    );
  }
}

enum MessageRole { user, assistant }

enum MessageStatus { sending, done, error }

MessageRole parseMessageRole(String s) {
  return s == 'assistant' ? MessageRole.assistant : MessageRole.user;
}

String messageRoleToString(MessageRole r) {
  return r == MessageRole.assistant ? 'assistant' : 'user';
}

MessageStatus parseMessageStatus(String s) {
  switch (s) {
    case 'done':
      return MessageStatus.done;
    case 'error':
      return MessageStatus.error;
    default:
      return MessageStatus.sending;
  }
}

String messageStatusToString(MessageStatus s) {
  switch (s) {
    case MessageStatus.done:
      return 'done';
    case MessageStatus.error:
      return 'error';
    case MessageStatus.sending:
      return 'sending';
  }
}

class Message {
  final String id;
  final String contactId;
  final MessageRole role;
  final String content;
  final String? fileName;
  final bool saved;
  final MessageStatus status;
  final String? error;
  final int createdAt;
  final String? imagePath;
  final String? imagePreview;
  final String? audioPath;
  final int? audioDurationMs;

  Message({
    required this.id,
    required this.contactId,
    required this.role,
    required this.content,
    this.fileName,
    required this.saved,
    required this.status,
    this.error,
    required this.createdAt,
    this.imagePath,
    this.imagePreview,
    this.audioPath,
    this.audioDurationMs,
  });

  Message copyWith({
    String? id,
    String? contactId,
    MessageRole? role,
    String? content,
    String? fileName,
    bool? saved,
    MessageStatus? status,
    String? error,
    int? createdAt,
    String? imagePath,
    String? imagePreview,
    String? audioPath,
    int? audioDurationMs,
    bool clearError = false,
  }) {
    return Message(
      id: id ?? this.id,
      contactId: contactId ?? this.contactId,
      role: role ?? this.role,
      content: content ?? this.content,
      fileName: fileName ?? this.fileName,
      saved: saved ?? this.saved,
      status: status ?? this.status,
      error: clearError ? null : error ?? this.error,
      createdAt: createdAt ?? this.createdAt,
      imagePath: imagePath ?? this.imagePath,
      imagePreview: imagePreview ?? this.imagePreview,
      audioPath: audioPath ?? this.audioPath,
      audioDurationMs: audioDurationMs ?? this.audioDurationMs,
    );
  }
}

class Settings {
  final String apiKey;
  final String baseUrl;
  final String model;
  final String apiFormat;
  final String apiExtraParams;
  final String outputExtension;
  final int maxTokens;
  final String systemPrompt;
  final double temperature;
  final String theme;
  final int themeHue;
  final double fontScale;
  final String locale;

  const Settings({
    required this.apiKey,
    required this.baseUrl,
    required this.model,
    required this.apiFormat,
    required this.apiExtraParams,
    required this.outputExtension,
    required this.maxTokens,
    required this.systemPrompt,
    required this.temperature,
    required this.theme,
    required this.themeHue,
    required this.fontScale,
    required this.locale,
  });

  Settings copyWith({
    String? apiKey,
    String? baseUrl,
    String? model,
    String? apiFormat,
    String? apiExtraParams,
    String? outputExtension,
    int? maxTokens,
    String? systemPrompt,
    double? temperature,
    String? theme,
    int? themeHue,
    double? fontScale,
    String? locale,
  }) {
    return Settings(
      apiKey: apiKey ?? this.apiKey,
      baseUrl: baseUrl ?? this.baseUrl,
      model: model ?? this.model,
      apiFormat: apiFormat ?? this.apiFormat,
      apiExtraParams: apiExtraParams ?? this.apiExtraParams,
      outputExtension: outputExtension ?? this.outputExtension,
      maxTokens: maxTokens ?? this.maxTokens,
      systemPrompt: systemPrompt ?? this.systemPrompt,
      temperature: temperature ?? this.temperature,
      theme: theme ?? this.theme,
      themeHue: themeHue ?? this.themeHue,
      fontScale: fontScale ?? this.fontScale,
      locale: locale ?? this.locale,
    );
  }
}
