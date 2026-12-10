#!/bin/bash
#
# Builds a distributable macOS app and packages it as zip + dmg.
#
# Default: ad-hoc signing. This can be distributed as a disclosed test build,
# but is neither Developer ID signed nor notarized.
# Distribution: set DEVELOPER_ID_APPLICATION and DEVELOPER_TEAM.
# Notarization: pass --notarize and set APPLE_ID / APPLE_TEAM_ID /
# APPLE_APP_PASSWORD (app-specific password). Nothing is uploaded anywhere
# except Apple's notary service when --notarize is explicitly used.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

NOTARIZE=0
if [[ "${1:-}" == "--notarize" ]]; then
  NOTARIZE=1
fi

PROJECT="GudengClock.xcodeproj"
SCHEME="GudengMac"
DERIVED="$ROOT/.build/ReleaseDerivedData"
APP="$DERIVED/Build/Products/Release/谷蹬.app"
DIST="$ROOT/dist"

if [[ ! -d "$PROJECT" ]]; then
  echo "缺少 $PROJECT，请先运行 make generate。" >&2
  exit 1
fi

SIGN_ID="${DEVELOPER_ID_APPLICATION:-}"
if [[ -n "$SIGN_ID" ]]; then
  if [[ -z "${DEVELOPER_TEAM:-}" ]]; then
    echo "设置 DEVELOPER_ID_APPLICATION 时也必须设置 DEVELOPER_TEAM。" >&2
    exit 1
  fi
  echo "使用 Developer ID 签名：$SIGN_ID"
else
  echo "未设置 DEVELOPER_ID_APPLICATION，使用 ad-hoc 签名（未使用 Developer ID，未公证）。"
fi

echo "构建 Release（arm64 + x86_64）…"
# Build unsigned, then sign explicitly. Xcode defaults to --timestamp=none for
# this target, which is not accepted by the notary service.
xcodebuild -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination 'generic/platform=macOS' \
  -derivedDataPath "$DERIVED" \
  ARCHS="arm64 x86_64" \
  ONLY_ACTIVE_ARCH=NO \
  CODE_SIGNING_ALLOWED=NO \
  build

if [[ ! -d "$APP" ]]; then
  echo "未找到构建产物：$APP" >&2
  exit 1
fi

BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Contents/Info.plist")"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")"
BUILD_NUMBER="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Contents/Info.plist")"
MIN_OS="$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' "$APP/Contents/Info.plist")"
SOURCE_URL="$(/usr/libexec/PlistBuddy -c 'Print :GudengRuleSourceBaseURL' "$APP/Contents/Info.plist" 2>/dev/null || true)"
EXECUTABLE_NAME="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$APP/Contents/Info.plist")"
BINARY="$APP/Contents/MacOS/$EXECUTABLE_NAME"

echo "Bundle：$BUNDLE_ID $VERSION ($BUILD_NUMBER)，最低系统 $MIN_OS"
if [[ -n "$SOURCE_URL" ]]; then
  echo "规则源：$SOURCE_URL"
else
  echo "警告：未配置 GudengRuleSourceBaseURL。" >&2
fi

ARCH_INFO="$(lipo -archs "$BINARY")"
echo "架构：$ARCH_INFO"
if [[ "$ARCH_INFO" != *arm64* || "$ARCH_INFO" != *x86_64* ]]; then
  echo "Release 产物不是通用二进制：$ARCH_INFO" >&2
  exit 1
fi

if [[ ! -f "$APP/Contents/Resources/Rules/manifest.json" ]]; then
  echo "应用包内缺少 Rules/manifest.json。" >&2
  exit 1
fi

echo "签名…"
if [[ -n "$SIGN_ID" ]]; then
  codesign --force --deep --sign "$SIGN_ID" \
    --options runtime \
    --timestamp \
    --entitlements "$ROOT/Apps/Mac/GudengMac.entitlements" \
    "$APP"
else
  codesign --force --deep --sign - \
    --options runtime \
    --entitlements "$ROOT/Apps/Mac/GudengMac.entitlements" \
    "$APP"
fi

codesign --verify --deep --strict --verbose=2 "$APP"

if [[ -n "$SIGN_ID" ]]; then
  SIGN_INFO="$(codesign -dv --verbose=4 "$APP" 2>&1)"
  if [[ "$SIGN_INFO" != *"Authority=Developer ID Application"* ]]; then
    echo "签名不是 Developer ID Application，无法用于分发。" >&2
    exit 1
  fi
  if [[ "$SIGN_INFO" != *"Timestamp="* ]]; then
    echo "签名缺少安全时间戳，无法公证。" >&2
    exit 1
  fi
fi

if [[ "$NOTARIZE" == "1" ]]; then
  if [[ -z "$SIGN_ID" ]]; then
    echo "公证需要 Developer ID 签名；请设置 DEVELOPER_ID_APPLICATION 与 DEVELOPER_TEAM。" >&2
    exit 1
  fi
  mkdir -p "$DIST"
  NOTARY_ZIP="$DIST/notarize-upload.zip"
  rm -f "$NOTARY_ZIP"
  ditto -c -k --sequesterRsrc --keepParent "$APP" "$NOTARY_ZIP"

  echo "提交 Apple 公证…"
  if [[ -n "${NOTARY_KEYCHAIN_PROFILE:-}" ]]; then
    xcrun notarytool submit "$NOTARY_ZIP" \
      --keychain-profile "$NOTARY_KEYCHAIN_PROFILE" \
      --wait
  else
    : "${APPLE_ID:?公证需要 APPLE_ID 或 NOTARY_KEYCHAIN_PROFILE}"
    : "${APPLE_TEAM_ID:?公证需要 APPLE_TEAM_ID 或 NOTARY_KEYCHAIN_PROFILE}"
    : "${APPLE_APP_PASSWORD:?公证需要 APPLE_APP_PASSWORD 或 NOTARY_KEYCHAIN_PROFILE}"
    xcrun notarytool submit "$NOTARY_ZIP" \
      --apple-id "$APPLE_ID" \
      --team-id "$APPLE_TEAM_ID" \
      --password "$APPLE_APP_PASSWORD" \
      --wait
  fi
  rm -f "$NOTARY_ZIP"

  echo "staple 并验证…"
  xcrun stapler staple "$APP"
  xcrun stapler validate "$APP"
  spctl -a -vv "$APP"
fi

STAGE="$(mktemp -d "${TMPDIR:-/tmp}/gudeng-stage.XXXXXX")"
cleanup() {
  rm -rf "$STAGE"
}
trap cleanup EXIT

cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

mkdir -p "$DIST"
DMG="$DIST/Gudeng-$VERSION.dmg"
ZIP="$DIST/Gudeng-$VERSION.zip"
rm -f "$DMG" "$ZIP"

echo "生成 DMG 与 zip…"
hdiutil create -volname "谷蹬" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"

(
  cd "$DIST"
  shasum -a 256 "$(basename "$DMG")" "$(basename "$ZIP")" > SHA256SUMS
)

echo
echo "已生成："
echo "  $DMG"
echo "  $ZIP"
echo "  $DIST/SHA256SUMS"
echo
echo "校验：cd dist && shasum -a 256 -c SHA256SUMS"
if [[ -z "$SIGN_ID" ]]; then
  echo
  echo "注意：当前为 ad-hoc 签名，macOS 可能拦截首次启动；分发说明必须披露未签名身份与未公证状态。"
fi
if [[ "$NOTARIZE" == "0" && -n "$SIGN_ID" ]]; then
  echo
  echo "注意：已用 Developer ID 签名，但未公证；Gatekeeper 仍可能拦截。"
fi
