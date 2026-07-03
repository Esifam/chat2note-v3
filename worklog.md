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

---
Task ID: rev-1
Agent: Z.ai Code (main)
Task: 4 项改动：1) 聊天输入框点击后展开占上半屏编辑；2) 绑定本地文件夹并自动保存 md（非聊天内下载）；3) 搜索含聊天记录文本；4) 自定义主题色。

Work Log:
- 输入框改造：chat-view 新增 editing 状态，聚焦小输入框 → 切换为 h-1/2 大编辑器（顶部工具栏：收起 / 字数 / 发送），Ctrl+Enter 发送、Esc 收起；保留小模式回车发送。
- 文件夹绑定强化：add-contact-dialog 重做为"点击选择本地文件夹"大卡片（点击即调 pickDirectory，显示文件夹名），store.addContact 改为接收 dirHandle；chat-view 顶部加绑定状态横幅（未绑定→"绑定"按钮；已绑定→文件夹名）；移除消息气泡"下载"按钮，预览弹窗改为"保存到文件夹"。trySaveMd 逻辑不变（有 handle 写文件夹，无则下载兜底）。
- 统一搜索：store 新增 searchMessages（遍历全部消息按内容匹配+生成 snippet）；address-view 搜索结果分"联系人""聊天记录"两段，记录项含联系人/时间/snippet 高亮，点击跳转聊天。
- 自定义主题色：新增 lib/theme.ts（applyThemeColor 由 hue 生成完整 M3 调色板 + hexToHue/hueToHex + 7 预设）；Settings 新增"主题色"区（预设色卡 + <input type=color> 自定义），Settings 加 themeHue 字段，applyTheme 调 applyThemeColor 实时换色。
- 自检：ESLint 通过；Agent Browser 验证——添加对话框文件夹卡片显示"点击选择本地文件夹"、未绑定横幅+绑定按钮、聚焦输入框展开半屏编辑器、Ctrl+Enter 发送成功生成笔记、搜索"番茄"返回聊天记录 2 条含高亮、点击跳转聊天、主题色切"珊瑚红"后 --primary 变为 oklch(0.52 0.13 25)、切回微信绿 oklch(0.52 0.13 150)；消息气泡无"下载"按钮。

Stage Summary:
- 4 项需求全部实现并端到端验证通过。
- 文件夹写入依赖 File System Access API（Chromium 内核），预览 iframe 内可能受限，已加横幅与提示引导用户用 Chrome/Edge 打开；未绑定时仍自动下载兜底以防丢失。
- 主题色为 hue 驱动的完整 M3 调色板，预设 + 任意自定义颜色实时生效。

---
Task ID: rev-2
Agent: Z.ai Code (main)
Task: 修复 4 个问题：1) 取色器无确定按钮/取色不生效；2) 编辑区不够大，应顶到顶栏；3) 绑定文件夹后仍提示未绑定且点击弹"已取消"；4) 给出能直接编译为 APK 的工程。

Work Log:
- 取色器：改为 onInput 实时应用 + onChange 提交；新增十六进制文本输入框 +「应用」按钮（确保有明确确认入口）；预设点击同步 hexInput。Agent Browser 验证：输入 #c0432a 点应用 → --primary 变为 oklch(0.52 0.13 10)，生效。
- 编辑区：chat-view 重构，editing 时隐藏消息列表+横幅，编辑器 flex-1 占满顶栏以下整屏（验证 h=650 top=113，vp=844）。
- 文件夹绑定：fileSystem.pickDirectory 改为仅在 AbortError/NotAllowedError 返回 null（取消，静默），其余 SecurityError 等抛 FolderPickerError；新增 inCrossOriginIframe() 检测嵌入预览窗口并抛出"请在新标签页打开"明确错误；store.rebindFolder 透传错误；chat-view bindFolder 用 try/catch 弹 destructive toast。验证：headless 点击→AbortError 静默（不再弹"已取消"）；跨域 iframe 路径会弹明确错误。
- APK 工程：安装 @capacitor/core/cli/android/filesystem/preferences；新增 capacitor.config.ts（appId com.moji.notes）、src/lib/native-fs.ts（Documents/<联系人名> 子文件夹写入）、src/lib/clientChat.ts（App 内直连 OpenAI 兼容接口，无服务端）；store.addContact/rebindFolder/trySaveMd 加 isNativePlatform 分支（native 自动绑定 文档/<名>）；add-contact 对话框 native 分支显示自动绑定卡片；next.config 加 BUILD_APK=1 → output:export；scripts/build-apk.sh（移除 api→export→还原→cap sync）；BUILD_APK.md 指南；eslint 忽略 android/。
- 验证：bun run apk:build 全流程通过——静态导出 out/ 生成、android/ 工程同步 web 资源 + 2 个 Capacitor 插件；bun run lint 通过；web 端 AI 发消息仍正常（生成"今日心情"笔记）。

Stage Summary:
- 4 个问题全部修复并在浏览器验证。
- APK 工程：android/ 已生成，`bun run apk:build` 一键构建同步；用户在 Android Studio 打开 android/ 即可 Build APK。App 内需关闭内置模型并填自定义 API Key；笔记自动写入设备 Documents/<联系人名>/。
