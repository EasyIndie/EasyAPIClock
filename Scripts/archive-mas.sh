#!/bin/bash
#
# 归档并导出 Mac App Store 构建（委托 EasyRelease apple-mas-archive）。
# 全程使用 App Store 分发签名，不复用 Developer ID / 公证产物；不会上传任何内容。
#
# 需要：
#   - macOS + Xcode，已登录可用的 Apple Developer Program 账号
#   - 环境变量 DEVELOPMENT_TEAM（10 位团队 ID）
#   - 钥匙串中有该团队的 Apple Distribution / Mac Installer Distribution 证书
#
# 用法：
#   DEVELOPMENT_TEAM=ABCDE12345 make mas-archive
#   DEVELOPMENT_TEAM=ABCDE12345 Scripts/archive-mas.sh
#   DEVELOPMENT_TEAM=ABCDE12345 Scripts/archive-mas.sh --export-only
#
# 可选环境变量：
#   MAS_EXPORT_METHOD  导出方式，默认 app-store-connect（Xcode 15.3+）
#   MAS_SKIP_EXPORT=1  只归档与本地校验，不导出 pkg
#   EASYRELEASE_DIR    指向本地 EasyRelease 检出（离线开发用）
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PROJECT="GudengClock.xcodeproj"
SCHEME="GudengMac"
EXPORT_METHOD="${MAS_EXPORT_METHOD:-app-store-connect}"
SKIP_EXPORT=0
EXPORT_ONLY=0
[ "${MAS_SKIP_EXPORT:-0}" = "1" ] && SKIP_EXPORT=1
[ "${1:-}" = "--export-only" ] && EXPORT_ONLY=1

fail() { echo "归档失败：$*" >&2; exit 1; }

if [ -z "${DEVELOPMENT_TEAM:-}" ]; then
  cat >&2 <<'USAGE'
缺少 DEVELOPMENT_TEAM。

请使用拥有 App Store 分发证书与描述文件的 Apple Developer Program 团队，
例如：DEVELOPMENT_TEAM=ABCDE12345 make mas-archive
USAGE
  exit 2
fi
[ -d "$PROJECT" ] || fail "缺少 ${PROJECT}，请先运行 make generate。"
if ! xcodebuild -version >/dev/null 2>&1; then
  fail "找不到 xcodebuild；请安装并选中完整 Xcode。"
fi
if [ "$EXPORT_ONLY" = "1" ]; then
  [ -d ".build/MAS/谷蹬.xcarchive" ] || fail "没有可复用的 Archive：.build/MAS/谷蹬.xcarchive"
  echo "复用已有 Archive：.build/MAS/谷蹬.xcarchive"
fi

ER="$(bash "$ROOT/Scripts/easyrelease.sh" home)"
OUT_DIR="$ROOT/.build/MAS/easyrelease"
mkdir -p "$OUT_DIR"

env \
  GITHUB_OUTPUT="$OUT_DIR/mas-archive-output.txt" \
  EASYRELEASE_PROJECT="$ROOT/$PROJECT" \
  EASYRELEASE_SCHEME="$SCHEME" \
  EASYRELEASE_CONFIGURATION=Release \
  EASYRELEASE_TEAM_ID="$DEVELOPMENT_TEAM" \
  EASYRELEASE_ARCHIVE_PATH="$ROOT/.build/MAS/谷蹬.xcarchive" \
  EASYRELEASE_EXPORT_DIR="$ROOT/.build/MAS/export" \
  EASYRELEASE_EXPORT_METHOD="$EXPORT_METHOD" \
  EASYRELEASE_ARCHS="arm64 x86_64" \
  EASYRELEASE_BUNDLE_ID="com.easyindie.easyapiclock" \
  EASYRELEASE_ENTITLEMENTS="$ROOT/Apps/Mac/GudengMac.entitlements" \
  EASYRELEASE_MIN_MACOS="13.0" \
  EASYRELEASE_REQUIRED_FILES="Contents/Resources/Rules/manifest.json,Contents/Resources/PrivacyInfo.xcprivacy" \
  EASYRELEASE_REQUIRED_ENTITLEMENTS="com.apple.security.app-sandbox,com.apple.security.network.client" \
  EASYRELEASE_REQUIRE_PROFILE=true \
  EASYRELEASE_SKIP_EXPORT="$([ "$SKIP_EXPORT" = 1 ] && echo true || echo false)" \
  EASYRELEASE_EXPORT_ONLY="$([ "$EXPORT_ONLY" = 1 ] && echo true || echo false)" \
  EASYRELEASE_OUTPUT_DIR="$OUT_DIR" \
  bash "$ER/apple-mas-archive/scripts/main.sh"

echo
echo "下一步（需要维护者明确授权）："
echo "  1. 在 Xcode Organizer 中 Validate App，或用 Transporter / mas-release.yml 校验。"
echo "  2. 通过 Organizer / Transporter 或手动 workflow 上传到 App Store Connect。"
echo "  3. 逐项核对 docs/ops/mac-app-store-metadata.md 后，再由维护者提交审核。"
echo "本脚本不上传、不提交审核，也不创建任何 App Store Connect 记录。"
