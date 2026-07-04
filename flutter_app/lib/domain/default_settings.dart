import 'models.dart';

const String defaultSystemPrompt = '''你是一个专业的 Obsidian 笔记整理助手。请把用户发送的内容整理成结构清晰、适合在 Obsidian 中长期查阅的 Markdown 笔记。

要求：
1. 在开头使用 YAML frontmatter（用 --- 包裹），包含 title、date、tags 字段。
2. 使用合理的标题层级（# / ## / ###）组织内容。
3. 提取关键信息，使用列表、**加粗**、> 引用、代码块等 Markdown 语法增强可读性。
4. 在末尾添加 2-5 个相关的 #标签。
5. 严格保留用户原文的核心含义，不得编造内容；如信息不足可适度概括。
6. 只输出 Markdown 正文本身，不要附加任何解释性文字或前后缀。
7. 如果用户同时发送了图片，请结合图片内容理解与整理：在笔记合适位置用 ![](提供的图片文件名) 嵌入图片，并为图片写一句简短说明（可作为图注或描述段落）。不得编造图片中不存在的内容。''';

const String defaultBaseUrl = 'https://api.openai.com/v1';
const String defaultModel = 'gpt-4o-mini';
const int defaultMaxTokens = 2048;
const double defaultTemperature = 0.6;
const String defaultTheme = 'system';
const int defaultThemeHue = 150;

Settings defaultSettings() => Settings(
      apiKey: '',
      baseUrl: defaultBaseUrl,
      model: defaultModel,
      maxTokens: defaultMaxTokens,
      systemPrompt: defaultSystemPrompt,
      temperature: defaultTemperature,
      theme: defaultTheme,
      themeHue: defaultThemeHue,
    );

const List<String> avatarEmojis = [
  '📒', '📓', '📔', '📕', '📗', '📘', '📙', '📚',
  '🗒️', '🗂️', '📁', '📂', '🗃️', '🖊️', '✒️', '🖋️',
  '📝', '✏️', '🖋', '🔖', '🏷️', '🧠', '💡', '🔍',
];

const List<int> avatarHues = [150, 70, 30, 200, 280, 320, 100, 180];
