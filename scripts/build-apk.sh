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

echo "==> [补丁] 修复 cordova.variables.gradle 相对路径问题（Windows 兼容）..."
# cap sync 会重新生成 app/capacitor.build.gradle，其中含
#   apply from: "../capacitor-cordova-android-plugins/cordova.variables.gradle"
# 在 Windows 上该相对路径解析失败（报 \cordova.variables.gradle 不存在）。
# 本项目不使用任何 Cordova 插件，故直接把 ext 块内联进去，移除 apply from。
CBG="android/app/capacitor.build.gradle"
if [ -f "$CBG" ] && grep -q 'apply from: "\.\./capacitor-cordova-android-plugins/cordova\.variables\.gradle"' "$CBG"; then
  python3 - "$CBG" <<'PY'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
inline = (
    "// Inlined from ../capacitor-cordova-android-plugins/cordova.variables.gradle\n"
    "// to avoid Windows relative-path resolution bug. No Cordova plugins are used.\n"
    "ext {\n"
    "    cdvMinSdkVersion = project.hasProperty('minSdkVersion') ? rootProject.ext.minSdkVersion : 24\n"
    "    cdvPluginPostBuildExtras = []\n"
    "    cordovaConfig = [:]\n"
    "}\n"
)
s2 = re.sub(
    r'apply from: "\.\./capacitor-cordova-android-plugins/cordova\.variables\.gradle"\n',
    inline,
    s,
)
open(p, "w", encoding="utf-8").write(s2)
print("    已修补 app/capacitor.build.gradle")
PY
else
  echo "    app/capacitor.build.gradle 无需修补（已是内联版本）"
fi

# 同样修补 capacitor-cordova-android-plugins/build.gradle（cap add 生成，sync 一般不改，但保险起见）
CPG="android/capacitor-cordova-android-plugins/build.gradle"
if [ -f "$CPG" ] && grep -q '^apply from: "cordova\.variables\.gradle"' "$CPG"; then
  python3 - "$CPG" <<'PY'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
inline = (
    "// Inlined from cordova.variables.gradle to avoid Windows relative-path bug.\n"
    "ext {\n"
    "    cdvMinSdkVersion = project.hasProperty('minSdkVersion') ? rootProject.ext.minSdkVersion : 24\n"
    "    cdvPluginPostBuildExtras = []\n"
    "    cordovaConfig = [:]\n"
    "}\n"
)
s2 = re.sub(r'^apply from: "cordova\.variables\.gradle"\n', inline, s, flags=re.M)
open(p, "w", encoding="utf-8").write(s2)
print("    已修补 capacitor-cordova-android-plugins/build.gradle")
PY
else
  echo "    capacitor-cordova-android-plugins/build.gradle 无需修补"
fi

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
  - 首次运行 AI 前，请在 App「设置」中填写自定义 API Key / Base URL / 模型。
  - 笔记会自动写入设备「文档」目录下各联系人的子文件夹。
  - 修改 Web 代码后，重新运行：bun run apk:build  →  Android Studio 重新打包。
============================================================
EOF
