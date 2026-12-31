#!/bin/bash
#
# 本地校验 Mac App Store 构建产物（.app / .xcarchive / .pkg），委托
# EasyRelease apple-mas-validate。只读取产物，不联网、不上传。
#
# 用法：Scripts/validate-mas.sh <产物路径>
#
# 环境变量：
#   EXPECTED_BUNDLE_ID  期望的 Bundle ID（默认 com.easyindie.easyapiclock）
#   EXPECTED_MIN_MACOS  期望的最低 macOS 版本（默认 13.0）
#   EXPECTED_ARCHS      期望的架构（默认 "arm64 x86_64"；设为空串跳过）
#   REQUIRE_PROFILE=1   store 阶段缺少 embedded.provisionprofile 时失败
#   EASYRELEASE_DIR     指向本地 EasyRelease 检出（离线开发用）
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ "$#" -ne 1 ]; then
  cat >&2 <<'USAGE'
用法：Scripts/validate-mas.sh <产物路径>
支持 .app / .xcarchive / .pkg。
本脚本不做商店侧 Validate/上传；那一步需要 Apple 账号与 App Store Connect。
USAGE
  exit 2
fi

EXPECTED_BUNDLE_ID_OPT="${EXPECTED_BUNDLE_ID:-com.easyindie.easyapiclock}"
EXPECTED_MIN_MACOS_OPT="${EXPECTED_MIN_MACOS:-13.0}"
EXPECTED_ARCHS_OPT="${EXPECTED_ARCHS-arm64 x86_64}"
REQUIRE_PROFILE_OPT="${REQUIRE_PROFILE:-0}"
case "$(printf '%s' "$REQUIRE_PROFILE_OPT" | tr '[:upper:]' '[:lower:]')" in
  1|true|yes|on) REQUIRE_PROFILE_BOOL=true ;;
  *) REQUIRE_PROFILE_BOOL=false ;;
esac

ER="$(bash "$ROOT/Scripts/easyrelease.sh" home)"
OUT_DIR="$ROOT/.build/MAS/easyrelease"
mkdir -p "$OUT_DIR"

env \
  GITHUB_OUTPUT="$OUT_DIR/mas-validate-output.txt" \
  EASYRELEASE_VALIDATE_ARTIFACT="$1" \
  EASYRELEASE_BUNDLE_ID="$EXPECTED_BUNDLE_ID_OPT" \
  EASYRELEASE_MIN_MACOS="$EXPECTED_MIN_MACOS_OPT" \
  EASYRELEASE_ARCHS="$EXPECTED_ARCHS_OPT" \
  EASYRELEASE_REQUIRED_FILES="Contents/Resources/Rules/manifest.json,Contents/Resources/PrivacyInfo.xcprivacy" \
  EASYRELEASE_REQUIRED_ENTITLEMENTS="com.apple.security.app-sandbox,com.apple.security.network.client" \
  EASYRELEASE_REQUIRE_PROFILE="$REQUIRE_PROFILE_BOOL" \
  EASYRELEASE_OUTPUT_DIR="$OUT_DIR" \
  bash "$ER/apple-mas-validate/scripts/main.sh"
