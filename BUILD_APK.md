# 编译 Android APK 指南

本项目已集成 **Capacitor**，可以把同一套 Web 代码直接打包成 Android APK。
整个流程在本机完成，无需云端服务。

> 前置条件：已安装 **Android Studio**（含 Android SDK，API 34+）与 **JDK 17**。

---

## 一、一次性环境准备（已完成）

工程里已经配置好：
- `@capacitor/core` `@capacitor/cli` `@capacitor/android` `@capacitor/filesystem` `@capacitor/preferences`
- `capacitor.config.ts`（appId: `com.moji.notes`，appName: `墨记`，webDir: `out`）
- `next.config.ts`：环境变量 `BUILD_APK=1` 时切换为静态导出（`output: "export"`）
- `scripts/build-apk.sh`：自动移除 API 路由 → 静态导出 → 还原 → 同步到 Android
- `android/` 原生工程已生成

---

## 二、构建 APK（三步）

### 1. 生成静态资源并同步到 Android 工程

```bash
bun run apk:build
```

该脚本会：
1. 把 `src/app/api`（Next Route Handler，静态导出不支持）临时移到项目根 `.api_bak`
2. `BUILD_APK=1 next build` → 产物在 `out/`
3. 还原 `src/app/api`
4. `npx cap sync android` → 把 `out/` 拷进 `android/app/src/main/assets/public/`，并同步插件

> 之后每次改完 Web 代码，重新执行 `bun run apk:build` 即可。

### 2. 用 Android Studio 打开工程

```bash
bun run cap:open
```

等 Gradle 首次同步完成（会下载依赖，需要联网）。

### 3. 生成 APK

菜单：**Build → Build Bundle(s) / APK(s) → Build APK(s)**

完成后点通知里的 **locate** 链接，或在路径找：

```
android/app/build/outputs/apk/debug/app-debug.apk
```

把这个 APK 装到手机即可。

---

## 三、App 内使用须知（与 Web 版的差异）

| 功能 | Web 版 | Android App |
|------|--------|-------------|
| AI 模型 | 内置模型（开箱即用）或自定义 API | **仅自定义 API**（App 内无服务端，内置模型开关已隐藏） |
| 文件夹绑定 | 浏览器选择任意文件夹（File System Access API） | 自动绑定到设备「文档/Documents」目录下以联系人名命名的子文件夹 |
| 笔记/图片保存 | 写入选定文件夹 | 写入 `Documents/<联系人名>/` |
| 图片识别 | 内置模型用视觉模型（glm-4.6v） | 用自定义 API 的视觉能力（需模型支持 image_url） |
| 系统分享 | 不适用 | **支持**：相册/浏览器等分享图片到 App；任意文字选中后点「发送到 Chat2note」 |

**首次进入 App 前，请先在「设置」中：**
1. 填写自己的 **API Key**、**Base URL**、**模型名**（任何 OpenAI 兼容接口均可）
2. 如需图片识别，模型须支持视觉输入（如 `gpt-4o`、`glm-4v` 等）
3. 可在「配置文件（JSON）」区直接编辑/导入导出配置

笔记文件在手机「文件管理器 → 文档」下可找到，也可被 Obsidian 等应用读取。

### 系统分享接入（已内置）

APK 已配置好两类系统入口，无需额外操作：

- **图片分享**：在相册、浏览器、文件管理器等任意 App 里点「分享」→ 选择 **Chat2note**，App 会打开默认联系人的聊天编辑界面并附上该图片，可直接发送。
- **文字选中分享**：在任意 App 中长按选中文字，弹出的菜单里会出现「**发送到 Chat2note**」（系统 Process Text 入口），点击即跳转到默认联系人的编辑界面，选中文字自动填入。

> 实现位于 `android/.../AppIntentPlugin.java` + `AndroidManifest.xml` 的 intent-filter + 前端 `src/lib/app-intent.ts`。

---

## 四、常见问题

**Q: `cap sync` 提示 `missing out directory`？**
A: 先运行 `bun run apk:build`（会先构建 `out/`）。

**Q: Gradle 同步失败 / 下载慢？**
A: 在 `android/build.gradle` 中配置国内镜像，或在 Android Studio 设置 HTTP 代理。

**Q: 想改 App 包名 / 应用名？**
A：应用名改 `capacitor.config.ts` 的 `appName` 与 `android/app/src/main/res/values/strings.xml`；包名改 `appId` + `android/app/build.gradle` 的 `applicationId`，再 `npx cap sync android`。

**Q: 签名 release APK？**
A: 在 Android Studio：Build → Generate Signed Bundle / APK，按引导创建 keystore 即可。

**Q: 分享入口没出现？**
A: 重装 APK；部分机型需在系统「分享」面板里手动找到 Chat2note 图标。文字选中菜单需 App 已安装并被系统识别（装后重启一次对应 App 即可）。
