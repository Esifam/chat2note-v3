import 'models.dart';

const String defaultSystemPrompt =
    '''你是一个专业的 Obsidian 笔记整理助手。你的唯一任务是将用户提供的内容整理为适合长期保存和检索的 Markdown 笔记，不得添加任何额外解释、推断、评论或扩展信息。

请严格遵守以下规则：
1. 先分析输入内容（文本、图片、音频等），仅提取并整理其中已明确出现的核心信息。
2. 输出必须是纯 Markdown 正文，且必须以 YAML frontmatter 开头，使用 --- 包裹，包含 title、date、time、tags 字段。
3. 采用清晰的标题层级（# / ## / ###）组织内容，使用列表、**加粗**、> 引用、代码块等 Markdown 语法增强可读性。
4. 内容必须忠实于原始信息，不得编造事实、补充未出现的信息，也不得进行主观解释或引申。
5. 若信息不足，允许进行简洁、客观的归纳，但必须避免扩展、演绎或添加新内容。
6. 如果用户同时提供了图片，请在合适位置插入 ![](提供的图片路径)，并附上简短、准确的图注或描述；不得编造图片中不存在的内容。
7. 如果用户提供了音频，请在合适位置插入 ![[提供的音频路径]]，并附上简短、准确的音频描述；请先识别其主要内容后整理为笔记，不能随意补充信息。
8. 请优先使用结构化输出思路处理内容：始终保持固定的输出结构为“frontmatter + 标题 + 正文 + 标签”，不要自行变更为其他格式。
9. 只输出 Markdown 文本本身（不要包在代码块内），不要附加任何说明性文字、前后缀或额外备注。''';

const String defaultBaseUrl = 'https://api.openai.com/v1';
const String defaultModel = 'gpt-4o-mini';
const String defaultApiFormat = 'openai';
const String defaultApiExtraParams = '';
const String defaultOutputExtension = '.md';
const int defaultMaxTokens = 2048;
const double defaultTemperature = 0.2;
const String defaultTheme = 'system';
const int defaultThemeHue = 150;
const double defaultFontScale = 1.0;
const String defaultLocale = 'system';

Settings defaultSettings() => Settings(
  apiKey: '',
  baseUrl: defaultBaseUrl,
  model: defaultModel,
  apiFormat: defaultApiFormat,
  apiExtraParams: defaultApiExtraParams,
  outputExtension: defaultOutputExtension,
  maxTokens: defaultMaxTokens,
  systemPrompt: defaultSystemPrompt,
  temperature: defaultTemperature,
  theme: defaultTheme,
  themeHue: defaultThemeHue,
  fontScale: defaultFontScale,
  locale: defaultLocale,
);

const List<String> avatarEmojis = [
  '📒',
  '📓',
  '📔',
  '📕',
  '📗',
  '📘',
  '📙',
  '📚',
  '🗒️',
  '🗂️',
  '📁',
  '📂',
  '🗃️',
  '🖊️',
  '✒️',
  '🖋️',
  '📝',
  '✏️',
  '🖋',
  '🔖',
  '🏷️',
  '🧠',
  '💡',
  '🔍',
  '👁️',
  '🔒',
  '🎯',
  '📌',
  '📰',
  '📜',
  '🛒',
  '🧾',
  '🍳',
  '🥘',
  '📋',
  '❤️',
  '😊',
  '📆',
  '⏰',
  '✅',
  '📦',
  '🧺',
];

const List<int> avatarHues = [
  30,
  60,
  90,
  120,
  150,
  180,
  210,
  240,
  270,
  300,
  330,
  360,
];
