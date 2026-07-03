#!/usr/bin/env bash
# Build the web app as a static export and sync it into the Android project.
# After this, open the android/ folder in Android Studio to produce the APK.
set -euo pipefail

cd "$(dirname "$0")/.."

echo "==> [1/5] 检查 Capacitor 依赖..."
if [ ! -d node_modules/@capacitor/android ]; then
  echo "未检测到 @capacitor/android，请先运行: bun add @capacitor/core @capacitor/cli @capacitor/android @capacitor/filesystem"
  exit 1
fi

API_DIR="src/app/api"
API_BAK=".api_bak"

echo "==> [2/5] 临时移除 API 路由（静态导出不支持 Route Handler）..."
if [ -d "$API_DIR" ]; then
  rm -rf "$API_BAK"
  mv "$API_DIR" "$API_BAK"
  echo "    已移出 $API_DIR -> $API_BAK"
fi

echo "==> [3/5] 静态导出构建 (BUILD_APK=1 next build) -> out/"
RESTORE_API () {
  if [ -d "$API_BAK" ]; then
    rm -rf "$API_DIR"
    mv "$API_BAK" "$API_DIR"
    echo "    已还原 $API_DIR"
  fi
}
trap RESTORE_API EXIT

BUILD_APK=1 npx next build

echo "==> [4/5] 还原 API 路由..."
RESTORE_API
trap - EXIT

if [ ! -d "android" ]; then
  echo "==> 检测到尚未添加 Android 平台，正在添加 (npx cap add android)..."
  npx cap add android
fi

echo "==> [5/5] 同步到 Android 工程 (npx cap sync android)..."
npx cap sync android

cat <<'EOF'

============================================================
✅ 构建同步完成！
------------------------------------------------------------
下一步：在 Android Studio 中生成 APK
  1. 用 Android Studio 打开本项目的 android/ 文件夹
     （命令行：npx cap open android）
  2. 等待 Gradle 同步完成
  3. 菜单 Build → Build Bundle(s) / APK(s) → Build APK(s)
  4. 生成的 APK 路径：
     android/app/build/outputs/apk/debug/app-debug.apk

提示：
  - 首次运行 AI 前，请在 App「设置」中关闭『使用内置模型』，
    并填写自定义 API Key / Base URL / 模型（App 内无服务端）。
  - 笔记会自动写入设备「文档」目录下各联系人的子文件夹。
  - 修改 Web 代码后，重新运行：bun run apk:build  →  Android Studio 重新打包。
============================================================
EOF
