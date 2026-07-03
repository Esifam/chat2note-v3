export interface Contact {
  id: string;
  name: string;
  emoji: string;
  color: string; // hue used to derive avatar color
  fileAddress: string; // display label for the bound local folder
  hasDirHandle: boolean; // whether a real FS directory handle is bound
  isDefault: boolean;
  createdAt: number;
  lastMessage?: string;
  lastMessageAt?: number;
  messageCount: number;
}

export type MessageRole = "user" | "assistant";

export type MessageStatus = "sending" | "done" | "error";

export interface Message {
  id: string;
  contactId: string;
  role: MessageRole;
  content: string; // raw user text or AI markdown output
  fileName?: string; // for assistant messages: saved md filename
  saved?: boolean; // whether md was written to the folder
  status?: MessageStatus;
  error?: string;
  createdAt: number;
}

export interface Settings {
  useBuiltIn: boolean; // use z-ai-web-dev-sdk built-in model
  apiKey: string;
  baseUrl: string; // e.g. https://api.openai.com/v1
  model: string;
  systemPrompt: string;
  temperature: number;
  theme: "light" | "dark" | "system";
  themeHue: number; // 0-360, primary color hue for M3 palette
}

export type TabKey = "address" | "chat" | "settings";

export const DEFAULT_SYSTEM_PROMPT = `你是一个专业的 Obsidian 笔记整理助手。请把用户发送的内容整理成结构清晰、适合在 Obsidian 中长期查阅的 Markdown 笔记。

要求：
1. 在开头使用 YAML frontmatter（用 --- 包裹），包含 title、date、tags 字段。
2. 使用合理的标题层级（# / ## / ###）组织内容。
3. 提取关键信息，使用列表、**加粗**、> 引用、代码块等 Markdown 语法增强可读性。
4. 在末尾添加 2-5 个相关的 #标签。
5. 严格保留用户原文的核心含义，不得编造内容；如信息不足可适度概括。
6. 只输出 Markdown 正文本身，不要附加任何解释性文字或前后缀。`;

export const DEFAULT_SETTINGS: Settings = {
  useBuiltIn: true,
  apiKey: "",
  baseUrl: "https://api.openai.com/v1",
  model: "gpt-4o-mini",
  systemPrompt: DEFAULT_SYSTEM_PROMPT,
  temperature: 0.6,
  theme: "system",
  themeHue: 150,
};

export interface MessageSearchHit {
  message: Message;
  contact: Contact;
  snippet: string;
}

export const AVATAR_EMOJIS = [
  "📒", "📓", "📔", "📕", "📗", "📘", "📙", "📚",
  "🗒️", "🗂️", "📁", "📂", "🗃️", "🖊️", "✒️", "🖋️",
  "📝", "✏️", "🖋", "🔖", "🏷️", "🧠", "💡", "🔍",
];

export const AVATAR_HUES = [150, 70, 30, 200, 280, 320, 100, 180];
