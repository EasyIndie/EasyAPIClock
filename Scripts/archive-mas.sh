#!/bin/bash
#
# 归档并导出 Mac App Store 构建。全程使用 App Store 分发签名，不复用
# Developer ID / 公证产物；不会上传任何内容到 App Store Connect。
#
# 需要：
#   - macOS + Xcode，已登录可用的 Apple Developer Program 账号
#   - 环境变量 DEVELOPMENT_TEAM（10 位团队 ID）
#   - 钥匙串中有该团队的 “Apple Distribution” 证书
#
# 用法：
#   DEVELOPMENT_TEAM=ABCDE12345 make mas-archive
#   DEVELOPMENT_TEAM=ABCDE12345 Scripts/archive-mas.sh
#
# 可选环境变量：
#   MAS_EXPORT_METHOD  导出方式，默认 app-store-connect（Xcode 15.3+）
#   MAS_SKIP_EXPORT=1  只归档与本地校验，不导出 pkg
#
# 用法补充：--export-only 复用已有 Archive 只做导出与复验（不重新归档）。
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PROJECT="GudengClock.xcodeproj"
SCHEME="GudengMac"
CONFIGURATION="Release"
OUT_DIR="$ROOT/.build/MAS"
EXPORT_METHOD="${MAS_EXPORT_METHOD:-app-store-connect}"
SKIP_EXPORT="${MAS_SKIP_EXPORT:-0}"
EXPORT_ONLY=0

if [[ "${1:-}" == "--export-only" ]]; then
  EXPORT_ONLY=1
fi

fail() {
  echo "归档失败：$*" >&2
  exit 1
}

note() { echo "  ✓ $*"; }

if [[ -z "${DEVELOPMENT_TEAM:-}" ]]; then
  cat >&2 <<'USAGE'
缺少 DEVELOPMENT_TEAM。

请使用拥有 App Store 分发证书与描述文件的 Apple Developer Program 团队，
例如：DEVELOPMENT_TEAM=ABCDE12345 make mas-archive

本脚本不会创建证书、上传构建或提交审核。
USAGE
  exit 2
fi

if [[ ! -d "$PROJECT" ]]; then
  fail "缺少 ${PROJECT}，请先运行 make generate。"
fi

if ! xcodebuild -version >/dev/null 2>&1; then
  fail "找不到 xcodebuild；请安装并选中完整 Xcode。"
fi

mkdir -p "$OUT_DIR"

if [[ "$EXPORT_ONLY" == "1" ]]; then
  [[ -d "$OUT_DIR/GudengMac.xcarchive" ]] || fail "没有可复用的 Archive：$OUT_DIR/GudengMac.xcarchive"
  echo "复用已有 Archive：$OUT_DIR/GudengMac.xcarchive"
fi

echo "检查分发证书…"
IDENTITIES="$(security find-identity -v -p codesigning 2>/dev/null || true)"
if ! echo "$IDENTITIES" | grep -q 'Apple Distribution'; then
  if echo "$IDENTITIES" | grep -q '3rd Party Mac Developer Application'; then
    note "找到旧式 3rd Party Mac Developer Application 证书；Xcode 会按团队自动选择。"
  else
    echo "$IDENTITIES" | sed 's/^/  /' >&2
    fail "钥匙串中没有 Apple Distribution 证书；请先在 Xcode 账号设置中创建/下载。"
  fi
else
  note "找到 Apple Distribution 证书"
fi

ARCHIVE="$OUT_DIR/GudengMac.xcarchive"

if [[ "$EXPORT_ONLY" == "1" ]]; then
  echo
  echo "校验已有 Archive…"
  "$ROOT/Scripts/validate-mas.sh" "$ARCHIVE"
else
  rm -rf "$ARCHIVE"

  echo
  echo "归档 Release（自动签名，团队 ${DEVELOPMENT_TEAM}）…"
  # 归档不能关闭签名：App Store 构建必须签名并带描述文件。
  # 自动签名会先用 Apple Development 签 Archive，导出时再重签为分发证书。
  # ARCHS 保持通用二进制策略，与站外发布一致。
  xcodebuild -project "$PROJECT" \
    -scheme "$SCHEME" \
    -configuration "$CONFIGURATION" \
    -destination 'generic/platform=macOS' \
    -archivePath "$ARCHIVE" \
    DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" \
    CODE_SIGN_STYLE=Automatic \
    ARCHS="arm64 x86_64" \
    ONLY_ACTIVE_ARCH=NO \
    -allowProvisioningUpdates \
    archive

  [[ -d "$ARCHIVE" ]] || fail "归档未生成：$ARCHIVE"

  echo
  echo "校验 Archive…"
  "$ROOT/Scripts/validate-mas.sh" "$ARCHIVE"
fi

if [[ "$SKIP_EXPORT" == "1" ]]; then
  echo
  echo "已按 MAS_SKIP_EXPORT=1 跳过导出。Archive：$ARCHIVE"
  exit 0
fi

EXPORT_DIR="$OUT_DIR/export"
EXPORT_OPTIONS="$OUT_DIR/ExportOptions-app-store.plist"
rm -rf "$EXPORT_DIR"
mkdir -p "$EXPORT_DIR"

cat >"$EXPORT_OPTIONS" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>$EXPORT_METHOD</string>
	<key>signingStyle</key>
	<string>automatic</string>
	<key>teamID</key>
	<string>$DEVELOPMENT_TEAM</string>
	<key>uploadSymbols</key>
	<true/>
	<key>stripSwiftSymbols</key>
	<true/>
</dict>
</plist>
PLIST

echo
echo "导出 App Store 包（method=${EXPORT_METHOD}）…"
if ! xcodebuild -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportPath "$EXPORT_DIR" \
  -exportOptionsPlist "$EXPORT_OPTIONS" \
  -allowProvisioningUpdates; then
  cat >&2 <<'HINT'
导出失败。常见原因：
  - 团队没有 App Store 分发证书或描述文件：用 Xcode 打开工程，在
    Signing & Capabilities 勾选 Automatically manage signing 并选择团队。
  - Xcode 版本较旧：设置 MAS_EXPORT_METHOD=app-store 后重试。
  - 账号未登录或需要交互授权：在图形界面终端重新运行。
HINT
  exit 1
fi

PKG="$(find "$EXPORT_DIR" -maxdepth 1 -name '*.pkg' | head -n 1)"
[[ -n "$PKG" ]] || fail "导出目录中没有 pkg：$EXPORT_DIR"

echo
echo "校验导出包…"
"$ROOT/Scripts/validate-mas.sh" "$PKG"

echo
echo "已生成："
echo "  $ARCHIVE"
echo "  $PKG"
echo
echo "下一步（需要维护者明确授权）："
echo "  1. 在 Xcode Organizer 中 Validate App，或用 Transporter 校验。"
echo "  2. 通过 Organizer / Transporter 上传到 App Store Connect，走 TestFlight 验收。"
echo "  3. 逐项核对 docs/ops/mac-app-store-metadata.md 后，再由维护者提交审核。"
echo
echo "本脚本不上传、不提交审核，也不创建任何 App Store Connect 记录。"
