# 墨记 · AI 笔记助手 — Worklog

---
Task ID: main
Agent: Z.ai Code (main)
Task: 构建微信风格 + Material Design 3 的 AI 笔记 PWA：每个联系人对应本地文件夹地址，聊天消息经 Prompt 整理为 Obsidian Markdown 笔记并保存；底部三按钮（地址/聊天/设置），右上角搜索与添加。

Work Log:
- 评估需求：当前沙箱为 Next.js 环境，无法编译原生 Android APK，改为交付可安装的 M3 PWA（"添加到主屏幕"即类原生应用），覆盖全部功能需求。
- 主题：在 globals.css 实现 Material Design 3 绿色（微信风）token 体系，含 light/dark 双色调与 surface tonal 层级、state-layer、自定义滚动条、markdown 渲染样式。
- 数据层：lib/idb.ts 封装 IndexedDB（contacts / messages / settings / dirHandles）；lib/fileSystem.ts 封装 File System Access API（选目录、权限校验、写 .md）+ 下载兜底。
- 状态：lib/store.ts (Zustand) 实现 hydrate、联系人增删/默认切换/重绑文件夹、发消息→调 /api/chat→生成 MD→写入文件夹/下载、重试/重存/清空、设置与主题。
- API：app/api/chat/route.ts 支持内置 z-ai-web-dev-sdk 与自定义 OpenAI 兼容接口两种模式。
- UI 组件：m3/{avatar,nav-bar(三标签药丸指示器),top-app-bar}、address/{address-view(列表+搜索+添加+右键菜单),add-contact-dialog}、chat/{chat-view(气泡+输入栏+菜单),message-bubble(可折叠 MD+预览/复制/下载/重存/重试)}、settings/settings-view(模型/Prompt/默认联系人/主题/关于)。
- 主页 page.tsx：手机框架布局（max-w-md + 100dvh），水合闪屏，主题随系统变化监听。
- PWA：manifest.webmanifest + icon.svg，可"添加到主屏幕"。
- 修复：ChatView 中 `useMoji` 选择器返回新 `[]` 导致 getSnapshot 无限循环 → 改用稳定常量 EMPTY_MESSAGES。
- 增强：安装 remark-gfm + remark-frontmatter 优化 Markdown 预览；长笔记气泡默认折叠 240px 带"展开/收起"。
- 自检：ESLint 通过；dev server 编译无错；Agent Browser 端到端验证：添加联系人→打开聊天→发送消息→内置模型返回结构化 Obsidian MD（frontmatter/标题/列表/引用/标签）→生成文件名→查看/复制/下载/重存/重试均可用；搜索过滤、深色主题切换、设置测试连接、底部"聊天"标签直开默认联系人均验证通过；VLM 复核确认 M3 元素与视觉质量达标。

Stage Summary:
- 产物：完整可运行的 M3 PWA（首页 / 路由）。
- 关键决策：APK 不可行 → PWA；内置模型默认开启开箱即用，可切自定义 OpenAI 兼容接口；文件夹写入用 File System Access API + 下载兜底。
- 已验证功能：联系人/地址管理、微信式聊天、AI→MD 生成与保存、Prompt/模型/Key/主题设置、搜索。
- 截图：address-preview.png / chat-preview.png / dark-preview.png。
