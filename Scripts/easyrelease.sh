#!/usr/bin/env bash
# 按固定 commit 取一份 EasyRelease（Apple 发布/商店通用能力库），输出检出目录。
#
# 用法:
#   Scripts/easyrelease.sh home          # 打印检出目录(不存在则浅克隆一次)
#   EASYRELEASE_REF=<sha|tag> Scripts/easyrelease.sh home
#   EASYRELEASE_DIR=/path/to/EasyRelease Scripts/easyrelease.sh home
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EASYRELEASE_REF="${EASYRELEASE_REF:-68ac2375b2922c2e73108f10cdc4b05ff0469660}"
EASYRELEASE_REPO_URL="${EASYRELEASE_REPO_URL:-https://github.com/EasyIndie/EasyRelease.git}"
EASYRELEASE_CACHE="$ROOT/.build/easyrelease"

easyrelease_home() {
  local dir
  if [ -n "${EASYRELEASE_DIR:-}" ]; then
    dir="$EASYRELEASE_DIR"
    [ -f "$dir/apple-mas-archive/scripts/main.sh" ] || {
      echo "!! EASYRELEASE_DIR 不像 EasyRelease 检出: $dir" >&2
      return 1
    }
    printf '%s' "$dir"
    return 0
  fi
  dir="$EASYRELEASE_CACHE/$EASYRELEASE_REF"
  if [ -f "$dir/apple-mas-archive/scripts/main.sh" ]; then
    printf '%s' "$dir"
    return 0
  fi
  mkdir -p "$EASYRELEASE_CACHE"
  echo "==> 拉取 EasyRelease@$EASYRELEASE_REF 到 $dir(只需一次)" >&2
  rm -rf "$dir"
  mkdir -p "$dir"
  if ! git -C "$dir" init --quiet \
    || ! git -C "$dir" remote add origin "$EASYRELEASE_REPO_URL" \
    || ! git -C "$dir" fetch --quiet --depth 1 origin "$EASYRELEASE_REF" \
    || ! git -C "$dir" checkout --quiet FETCH_HEAD; then
    echo "!! 拉取 EasyRelease 失败。离线时先克隆一份并设 EASYRELEASE_DIR=<路径>" >&2
    return 1
  fi
  printf '%s' "$dir"
}

case "${1:-home}" in
  home) easyrelease_home ;;
  *) echo "用法: Scripts/easyrelease.sh home" >&2; exit 2 ;;
esac
