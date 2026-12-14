#!/bin/sh
# 在 Per-Aide 云电脑镜像构建期自动安装官方 Reeve CLI（/usr/local/bin/reeve）。
# 优先级：
#   1. 本地构建上下文已附带的预编译二进制（/tmp/aide-stage/reeve-cli），零外网依赖且与当前源码完全一致；
#   2. 从公开仓库 MokitaStark/reeve-releases（或国内镜像 mokitaCheng/reeve-releases）拉取 cli-v* 产物并校验 SHA-256。
set -eu

STAGE_BIN="${1:-/tmp/aide-stage/reeve-cli}"
TARGET_BIN="${REEVE_CLI_INSTALL_PATH:-/usr/local/bin/reeve}"
GITHUB_REPO="${REEVE_CLI_REPO:-MokitaStark/reeve-releases}"
GITEE_REPO="${REEVE_CLI_GITEE_REPO:-mokitaCheng/reeve-releases}"
CLI_VERSION="${REEVE_CLI_VERSION:-latest}"
USE_CHINA="${USE_CHINA_MIRROR:-0}"

log() {
  printf '[aide-desktop][reeve-cli] %s\n' "$*"
}

mkdir -p "$(dirname "$TARGET_BIN")"

# 1. 优先安装一键构建流程已上传的预编译 Linux 二进制
if [ -f "$STAGE_BIN" ] && [ -s "$STAGE_BIN" ]; then
  cp "$STAGE_BIN" "$TARGET_BIN"
  chmod 0755 "$TARGET_BIN"
  log "已从构建上下文安装预编译 Reeve CLI -> ${TARGET_BIN}"
  "$TARGET_BIN" --version 2>/dev/null || true
  exit 0
fi

# 2. 解析当前容器 CPU 架构
RAW_ARCH="$(uname -m 2>/dev/null || echo x86_64)"
case "$RAW_ARCH" in
  x86_64|amd64) ARCH="amd64" ;;
  aarch64|arm64) ARCH="arm64" ;;
  *)
    log "跳过远端下载：暂不支持的架构 ${RAW_ARCH}"
    exit 0
    ;;
esac

ASSET="reeve-linux-${ARCH}.tar.gz"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

resolve_github_tag() {
  if [ "$CLI_VERSION" != "latest" ] && [ -n "$CLI_VERSION" ]; then
    case "$CLI_VERSION" in
      cli-v*) printf '%s' "$CLI_VERSION" ;;
      v*) printf 'cli-%s' "$CLI_VERSION" ;;
      *) printf 'cli-v%s' "$CLI_VERSION" ;;
    esac
    return 0
  fi
  curl -fsSL --connect-timeout 8 --max-time 20 \
    "https://api.github.com/repos/${GITHUB_REPO}/releases?per_page=30" 2>/dev/null \
    | python3 -c '
import json, sys
try:
    items = json.load(sys.stdin)
    for it in items:
        tag = str(it.get("tag_name") or "")
        if tag.startswith("cli-v") and not it.get("draft"):
            print(tag)
            break
except Exception:
    pass
'
}

resolve_gitee_tag() {
  if [ "$CLI_VERSION" != "latest" ] && [ -n "$CLI_VERSION" ]; then
    case "$CLI_VERSION" in
      cli-v*) printf '%s' "$CLI_VERSION" ;;
      v*) printf 'cli-%s' "$CLI_VERSION" ;;
      *) printf 'cli-v%s' "$CLI_VERSION" ;;
    esac
    return 0
  fi
  curl -fsSL --connect-timeout 8 --max-time 20 \
    "https://gitee.com/api/v5/repos/${GITEE_REPO}/releases?per_page=30&direction=desc" 2>/dev/null \
    | python3 -c '
import json, sys
try:
    items = json.load(sys.stdin)
    for it in items:
        tag = str(it.get("tag_name") or "")
        if tag.startswith("cli-v"):
            print(tag)
            break
except Exception:
    pass
'
}

try_download_and_install() {
  SRC_NAME="$1"
  BASE_URL="$2"
  ARCHIVE_URL="${BASE_URL}/${ASSET}"
  SUMS_URL="${BASE_URL}/checksums.txt"

  log "尝试从 ${SRC_NAME} 下载 ${ASSET} (${ARCHIVE_URL})…"
  if ! curl -fsSL --connect-timeout 10 --max-time 90 "$ARCHIVE_URL" -o "${TMP_DIR}/${ASSET}"; then
    return 1
  fi
  if curl -fsSL --connect-timeout 8 --max-time 20 "$SUMS_URL" -o "${TMP_DIR}/checksums.txt" 2>/dev/null; then
    EXPECTED="$(awk -v f="$ASSET" '$2 == f || $2 == ("*" f) {print $1; exit}' "${TMP_DIR}/checksums.txt")"
    if [ -n "$EXPECTED" ]; then
      ACTUAL="$(sha256sum "${TMP_DIR}/${ASSET}" | awk '{print $1}')"
      if [ "$EXPECTED" != "$ACTUAL" ]; then
        log "SHA-256 校验失败（期望 ${EXPECTED}，实际 ${ACTUAL}），已丢弃"
        return 1
      fi
    fi
  fi
  tar -xzf "${TMP_DIR}/${ASSET}" -C "$TMP_DIR"
  if [ ! -f "${TMP_DIR}/reeve" ]; then
    return 1
  fi
  cp "${TMP_DIR}/reeve" "$TARGET_BIN"
  chmod 0755 "$TARGET_BIN"
  log "已从 ${SRC_NAME} 安装 Reeve CLI -> ${TARGET_BIN}"
  "$TARGET_BIN" --version 2>/dev/null || true
  return 0
}

try_github() {
  TAG="$(resolve_github_tag || true)"
  [ -n "$TAG" ] || return 1
  try_download_and_install "GitHub (${GITHUB_REPO}@${TAG})" "https://github.com/${GITHUB_REPO}/releases/download/${TAG}"
}

try_gitee() {
  TAG="$(resolve_gitee_tag || true)"
  [ -n "$TAG" ] || return 1
  try_download_and_install "Gitee (${GITEE_REPO}@${TAG})" "https://gitee.com/${GITEE_REPO}/releases/download/${TAG}"
}

if [ "$USE_CHINA" = "1" ]; then
  if try_gitee || try_github; then
    exit 0
  fi
else
  if try_github || try_gitee; then
    exit 0
  fi
fi

log "提示：未能从公网仓库下载 Reeve CLI（可能处于离线环境或尚未发布 cli-v* 标签），跳过安装，后续可在云电脑内手动安装或通过一键部署注入。"
exit 0
