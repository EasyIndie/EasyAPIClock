#!/bin/bash
#
# 本地校验 Mac App Store 构建产物（.app / .xcarchive / .pkg）。
#
# 只读取产物：不联网、不上传、不修改签名，也不访问 App Store Connect。
# 归档、导出与上传见 Scripts/archive-mas.sh 与 docs/ops/mac-app-store-release.md。
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

EXPECTED_BUNDLE_ID="${EXPECTED_BUNDLE_ID:-com.easyindie.easyapiclock}"
EXPECTED_MIN_MACOS="${EXPECTED_MIN_MACOS:-13.0}"
EXPECTED_ARCHS="${EXPECTED_ARCHS-arm64 x86_64}"

fail() {
  echo "校验失败：$*" >&2
  exit 1
}

ok() { echo "  ✓ $*"; }
warn() { echo "  ! $*"; }

usage() {
  cat >&2 <<'USAGE'
用法：Scripts/validate-mas.sh <产物路径>

支持：
  .app       Archive 或导出目录中的 GudengMac.app
  .xcarchive Xcode Archive（读取 Products/Applications 与归档元数据）
  .pkg       App Store Connect 导出包（展开后校验其中的 app）

环境变量：
  EXPECTED_BUNDLE_ID  期望的 Bundle ID（默认 com.easyindie.easyapiclock）
  EXPECTED_MIN_MACOS  期望的最低 macOS 版本（默认 13.0）
  EXPECTED_ARCHS      期望的架构（默认 "arm64 x86_64"；设为空串跳过）

本脚本不做商店侧 Validate/上传；那一步需要 Apple 账号与 App Store Connect。
USAGE
  exit 2
}

[[ $# -eq 1 ]] || usage
TARGET="$1"
[[ -e "$TARGET" ]] || fail "路径不存在：$TARGET"

TEMP_DIRS=()
cleanup() {
  local dir
  for dir in ${TEMP_DIRS[@]+"${TEMP_DIRS[@]}"}; do
    [[ -n "$dir" ]] && rm -rf "$dir"
  done
}
trap cleanup EXIT

make_temp_dir() {
  local dir
  dir="$(mktemp -d "${TMPDIR:-/tmp}/gudeng-mas-verify.XXXXXX")"
  TEMP_DIRS+=("$dir")
  printf '%s' "$dir"
}

plist_raw() {
  # plist_raw <plist> <key path>
  plutil -extract "$2" raw -o - "$1" 2>/dev/null || true
}

entitlement_raw() {
  # entitlement_raw <plist> <key>
  # plutil 把 "." 当作 keypath 分隔符，而 entitlement 名称本身含点号；
  # 这里用 PlistBuddy 的 ":" 分隔语法读取，避免静默读到空值。
  /usr/libexec/PlistBuddy -c "Print :$2" "$1" 2>/dev/null || true
}

APP=""
ARCHIVE=""
PKG=""
# 自动签名时 Xcode 会用 Apple Development 签 Archive，导出阶段再重签为
# 商店分发证书。两阶段的签名/权限要求不同，必须分开判断。
STAGE="store"

case "$TARGET" in
  *.pkg) PKG="$TARGET" ;;
  *.xcarchive)
    ARCHIVE="$TARGET"
    STAGE="archive"
    ;;
  *.app) APP="$TARGET" ;;
  *) fail "无法识别的产物类型：${TARGET}（支持 .app / .xcarchive / .pkg）" ;;
esac

echo "产物：$TARGET"

# ---------------------------------------------------------------- 包签名 ----
if [[ -n "$PKG" ]]; then
  echo
  echo "安装包签名"
  PKG_SIGNATURE="$(pkgutil --check-signature "$PKG" 2>&1 || true)"
  echo "$PKG_SIGNATURE" | sed 's/^/  /'
  if echo "$PKG_SIGNATURE" | grep -Ei 'no signature|not signed|unsigned' >/dev/null; then
    fail "安装包未签名；App Store Connect 不接受未签名的 pkg。"
  fi
  if echo "$PKG_SIGNATURE" | grep -q 'Developer ID Installer'; then
    fail "安装包使用 Developer ID Installer 签名，这是站外分发产物，不是 App Store 构建。"
  fi
  ok "pkg 已签名，且不是 Developer ID 分发签名"

  EXTRACT="$(make_temp_dir)/expanded"
  pkgutil --expand-full "$PKG" "$EXTRACT" >/dev/null
  APP="$(find "$EXTRACT" -type d -name '*.app' -maxdepth 5 | head -n 1)"
  [[ -n "$APP" ]] || fail "pkg 中没有找到 .app 载荷。"
fi

if [[ -n "$ARCHIVE" ]]; then
  echo
  echo "Archive 元数据"
  ARCHIVE_PLIST="$ARCHIVE/Info.plist"
  [[ -f "$ARCHIVE_PLIST" ]] || fail "Archive 缺少 Info.plist：$ARCHIVE_PLIST"
  ARCHIVE_NAME="$(plist_raw "$ARCHIVE_PLIST" Name)"
  ARCHIVE_VERSION="$(plist_raw "$ARCHIVE_PLIST" ApplicationProperties.CFBundleShortVersionString)"
  ARCHIVE_BUILD="$(plist_raw "$ARCHIVE_PLIST" ApplicationProperties.CFBundleVersion)"
  ARCHIVE_IDENTITY="$(plist_raw "$ARCHIVE_PLIST" ApplicationProperties.SigningIdentity)"
  [[ -n "$ARCHIVE_VERSION" && -n "$ARCHIVE_BUILD" ]] || fail "Archive 缺少版本或构建号。"
  ok "Archive ${ARCHIVE_NAME}：$ARCHIVE_VERSION ($ARCHIVE_BUILD)"
  if [[ -n "$ARCHIVE_IDENTITY" ]]; then
    echo "  签名身份：$ARCHIVE_IDENTITY"
    if [[ "$ARCHIVE_IDENTITY" == *"Developer ID"* ]]; then
      fail "Archive 使用 Developer ID 签名，不是 App Store 分发签名。"
    fi
  else
    warn "Archive 未记录签名身份；请用 Organizer 复核。"
  fi
  APP="$(find "$ARCHIVE/Products/Applications" -maxdepth 1 -type d -name '*.app' | head -n 1)"
  [[ -n "$APP" ]] || fail "Archive 的 Products/Applications 中没有 .app。"
fi

[[ -n "$APP" ]] || fail "没有找到可校验的 .app。"
[[ -d "$APP/Contents" ]] || fail "不是有效的 macOS 应用包：$APP"

INFO="$APP/Contents/Info.plist"
[[ -f "$INFO" ]] || fail "应用缺少 Info.plist：$INFO"

BUNDLE_ID="$(plist_raw "$INFO" CFBundleIdentifier)"
VERSION="$(plist_raw "$INFO" CFBundleShortVersionString)"
BUILD="$(plist_raw "$INFO" CFBundleVersion)"
MIN_OS="$(plist_raw "$INFO" LSMinimumSystemVersion)"
EXECUTABLE="$(plist_raw "$INFO" CFBundleExecutable)"
[[ -n "$EXECUTABLE" ]] || fail "Info.plist 缺少 CFBundleExecutable。"

echo
echo "应用包：$APP"
echo "  Bundle：$BUNDLE_ID $VERSION ($BUILD)，最低系统 $MIN_OS"

# ------------------------------------------------------------------ 标识 ----
echo
echo "标识与版本"
[[ -n "$BUNDLE_ID" ]] || fail "Info.plist 缺少 Bundle ID。"
[[ "$BUNDLE_ID" == "$EXPECTED_BUNDLE_ID" ]] || fail "Bundle ID 为 ${BUNDLE_ID}，期望 ${EXPECTED_BUNDLE_ID}。"
ok "Bundle ID：$BUNDLE_ID"
[[ -n "$VERSION" ]] || fail "Info.plist 缺少 CFBundleShortVersionString。"
[[ -n "$BUILD" ]] || fail "Info.plist 缺少 CFBundleVersion（App Store Connect 要求递增的构建号）。"
[[ "$BUILD" =~ ^[0-9]+$ ]] || fail "构建号不是纯数字：$BUILD"
ok "版本：$VERSION ($BUILD)"

if [[ "$MIN_OS" == "$EXPECTED_MIN_MACOS" ]]; then
  ok "最低系统版本：$MIN_OS"
else
  fail "最低系统版本为 ${MIN_OS:-<缺失>}，期望 ${EXPECTED_MIN_MACOS}。"
fi

if [[ "$(plist_raw "$INFO" LSUIElement)" == "true" ]]; then
  ok "LSUIElement=true（菜单栏应用，无常驻主窗口）"
else
  warn "LSUIElement 不是 true；请确认产品形态与审核说明一致。"
fi

CATEGORY="$(plist_raw "$INFO" LSApplicationCategoryType)"
if [[ -n "$CATEGORY" ]]; then
  ok "类别：$CATEGORY"
else
  warn "Info.plist 未设置 LSApplicationCategoryType。"
fi

ENCRYPTION="$(plist_raw "$INFO" ITSAppUsesNonExemptEncryption)"
if [[ "$ENCRYPTION" == "false" ]]; then
  ok "ITSAppUsesNonExemptEncryption=false（仅系统 HTTPS，无自研加密）"
elif [[ -z "$ENCRYPTION" ]]; then
  warn "未声明 ITSAppUsesNonExemptEncryption；App Store Connect 会要求填写出口合规。"
fi

# ------------------------------------------------------------------ 架构 ----
if [[ -n "$EXPECTED_ARCHS" ]]; then
  echo
  echo "架构"
  BINARY="$APP/Contents/MacOS/$EXECUTABLE"
  [[ -f "$BINARY" ]] || fail "找不到可执行文件：$BINARY"
  ARCHS="$(lipo -archs "$BINARY")"
  echo "  lipo：$ARCHS"
  for arch in $EXPECTED_ARCHS; do
    [[ "$ARCHS" == *"$arch"* ]] || fail "缺少 $arch 架构（实际：${ARCHS}）。"
  done
  ok "包含期望架构：$EXPECTED_ARCHS"
fi

# ------------------------------------------------------------------ 资源 ----
echo
echo "随包资源"
[[ -f "$APP/Contents/Resources/Rules/manifest.json" ]] || fail "应用包缺少 Rules/manifest.json。"
ok "Rules/manifest.json 存在"
if [[ -f "$APP/Contents/Resources/PrivacyInfo.xcprivacy" ]]; then
  plutil -lint "$APP/Contents/Resources/PrivacyInfo.xcprivacy" >/dev/null || fail "PrivacyInfo.xcprivacy 不是有效 plist。"
  ok "PrivacyInfo.xcprivacy 存在且格式有效"
else
  warn "应用包缺少 PrivacyInfo.xcprivacy。macOS 当前不强制 required-reason 声明，但需在隐私审查中记录原因。"
fi

# ------------------------------------------------------------------ 签名 ----
echo
echo "代码签名"
SIGN_INFO="$(codesign -dvvv "$APP" 2>&1 || true)"
if ! codesign --verify --deep --strict "$APP" >/dev/null 2>&1; then
  echo "$SIGN_INFO" | sed 's/^/  /' >&2
  fail "codesign --verify --deep --strict 未通过。"
fi
ok "codesign 校验通过"

if echo "$SIGN_INFO" | grep -q 'Authority=Developer ID Application'; then
  fail "使用 Developer ID Application 签名；这是站外分发产物，不是 App Store 构建。"
fi
IS_TESTFLIGHT=0
if echo "$SIGN_INFO" | grep -q 'Authority=TestFlight Beta Distribution'; then
  IS_TESTFLIGHT=1
fi
if echo "$SIGN_INFO" | grep -qE 'Authority=(Apple Distribution|3rd Party Mac Developer Application|TestFlight Beta Distribution)'; then
  ok "签名身份为 App Store / TestFlight 分发证书"
elif [[ "$STAGE" == "archive" ]] && echo "$SIGN_INFO" | grep -q 'Authority=Apple Development'; then
  ok "Archive 使用 Apple Development 签名（自动签名的正常行为）；导出 pkg 时必须重签为分发证书"
else
  echo "$SIGN_INFO" | sed 's/^/  /' >&2
  fail "未找到 Apple Distribution / 3rd Party Mac Developer Application 签名。"
fi
TEAM_ID="$(echo "$SIGN_INFO" | sed -n 's/^TeamIdentifier=//p' | head -n 1)"
if [[ -n "$TEAM_ID" && "$TEAM_ID" != "not set" ]]; then
  ok "TeamIdentifier：$TEAM_ID"
else
  warn "codesign 输出没有 TeamIdentifier。"
fi

ENTITLEMENTS="$(make_temp_dir)/entitlements.plist"
if ! codesign -d --entitlements :- "$APP" >"$ENTITLEMENTS" 2>/dev/null; then
  fail "无法读取应用 entitlements。"
fi
if ! plutil -lint "$ENTITLEMENTS" >/dev/null 2>&1; then
  fail "entitlements 不是有效 plist。"
fi

SANDBOX="$(entitlement_raw "$ENTITLEMENTS" com.apple.security.app-sandbox)"
NETWORK="$(entitlement_raw "$ENTITLEMENTS" com.apple.security.network.client)"
[[ "$SANDBOX" == "true" ]] || fail "未启用 App Sandbox（com.apple.security.app-sandbox）。"
ok "App Sandbox 已启用"
[[ "$NETWORK" == "true" ]] || fail "未启用网络客户端权限（com.apple.security.network.client）。"
ok "网络客户端权限已启用（规则更新）"
if [[ "$(entitlement_raw "$ENTITLEMENTS" com.apple.security.get-task-allow)" == "true" ]]; then
  if [[ "$STAGE" == "archive" ]]; then
    warn "Archive 包含 get-task-allow（Apple Development 开发描述文件）；导出后必须消失，商店构建不允许。"
  else
    fail "构建包含 get-task-allow；这是调试构建，不能提交商店。"
  fi
else
  ok "不含 get-task-allow"
fi

PROFILE="$APP/Contents/embedded.provisionprofile"
if [[ -f "$PROFILE" ]]; then
  echo
  echo "描述文件"
  PROFILE_PLIST="$(make_temp_dir)/profile.plist"
  security cms -D -i "$PROFILE" >"$PROFILE_PLIST" 2>/dev/null || fail "无法解析 embedded.provisionprofile。"
  PROFILE_NAME="$(plist_raw "$PROFILE_PLIST" Name)"
  PROFILE_TEAM="$(plist_raw "$PROFILE_PLIST" TeamIdentifier.0)"
  PROFILE_APP_ID="$(plist_raw "$PROFILE_PLIST" Entitlements.application-identifier)"
  PROFILE_EXPIRY="$(plist_raw "$PROFILE_PLIST" ExpirationDate)"
  PROFILE_GET_TASK_ALLOW="$(plist_raw "$PROFILE_PLIST" Entitlements.get-task-allow)"
  [[ -n "$PROFILE_NAME" ]] && echo "  名称：$PROFILE_NAME"
  [[ -n "$PROFILE_APP_ID" ]] && echo "  application-identifier：$PROFILE_APP_ID"
  [[ -n "$PROFILE_EXPIRY" ]] && echo "  到期：$PROFILE_EXPIRY"
  if [[ -n "$PROFILE_TEAM" && -n "$TEAM_ID" && "$PROFILE_TEAM" != "$TEAM_ID" ]]; then
    fail "描述文件团队 $PROFILE_TEAM 与签名团队 $TEAM_ID 不一致。"
  fi
  if [[ -n "$PROFILE_APP_ID" && "$PROFILE_APP_ID" != *".$BUNDLE_ID" ]]; then
    fail "描述文件 application-identifier 与 $BUNDLE_ID 不匹配。"
  fi
  if [[ "$PROFILE_GET_TASK_ALLOW" == "true" ]]; then
    if [[ "$STAGE" == "archive" ]]; then
      warn "Archive 使用开发描述文件（get-task-allow=true）；导出后会换成商店分发描述文件。"
    else
      fail "描述文件允许 get-task-allow；不能提交商店。"
    fi
  fi
  if [[ -n "$PROFILE_EXPIRY" ]]; then
    EXPIRY_EPOCH="$(date -j -u -f '%Y-%m-%dT%H:%M:%SZ' "$PROFILE_EXPIRY" +%s 2>/dev/null || echo 0)"
    NOW_EPOCH="$(date -u +%s)"
    if [[ "$EXPIRY_EPOCH" -le "$NOW_EPOCH" ]]; then
      fail "描述文件已过期（${PROFILE_EXPIRY}）。"
    fi
    ok "描述文件未过期"
  else
    warn "描述文件缺少 ExpirationDate。"
  fi
elif [[ "$IS_TESTFLIGHT" == "1" ]]; then
  ok "TestFlight 安装的构建由系统重签，不嵌入描述文件（预期）"
else
  warn "应用包没有 embedded.provisionprofile；App Store 分发通常应包含它，请用 Organizer 复核。"
fi

echo
if [[ "$STAGE" == "archive" ]]; then
  echo "Archive 本地校验通过（开发签名 + 开发描述文件属预期）。"
  echo "下一步：用 xcodebuild -exportArchive 或 Scripts/archive-mas.sh 导出 pkg，再对 pkg 复验。"
else
  echo "本地校验通过。"
  echo "下一步是商店侧动作，需要 Apple 账号：Xcode Organizer 的 Validate App，或 Transporter 校验/上传。"
fi
echo "本脚本不联网、不上传；见 docs/ops/mac-app-store-release.md。"
