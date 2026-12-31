#!/bin/sh
# Reeve CLI Standalone One-Line Installer (macOS / Linux, arm64 & amd64)
#
# Install latest Reeve CLI (bundles reeve-server local daemon, zero desktop dependency):
#   curl -fsSL https://github.com/MokitaStark/reeve-releases/raw/main/install-cli.sh | sh
#   (Auto fallback from GitHub to Gitee):
#   curl -fsSL https://gitee.com/mokitaCheng/reeve-releases/raw/main/install-cli.sh | REEVE_SOURCE=auto sh
#
# Specify version or install directory:
#   curl -fsSL https://github.com/MokitaStark/reeve-releases/raw/main/install-cli.sh | sh -s -- --version 0.1.063 --bin-dir ~/.local/bin
#
# Uninstall CLI (preserves $REEVE_HOME and ~/.config/reeve user data):
#   curl -fsSL https://github.com/MokitaStark/reeve-releases/raw/main/install-cli.sh | sh -s -- --uninstall

set -eu

SOURCE="${REEVE_SOURCE:-auto}"
TARGET_VERSION="${REEVE_CLI_VERSION:-}"
BIN_DIR="${REEVE_CLI_BIN_DIR:-$HOME/.local/bin}"
DRY_RUN=0
UNINSTALL=0
CUSTOM_API_BASE="${REEVE_CLI_API_BASE:-}"
CUSTOM_DL_BASE="${REEVE_CLI_DOWNLOAD_BASE:-}"

GITHUB_REPO="MokitaStark/reeve-releases"
GITEE_REPO="mokitaCheng/reeve-releases"

RAW_UI_LANG="${REEVE_LANG:-${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}}"
case "$RAW_UI_LANG" in
zh* | ZH*) UI_LANG="zh" ;;
*) UI_LANG="en" ;;
esac

is_zh() {
	[ "$UI_LANG" = "zh" ]
}

msg() {
	if is_zh; then
		printf '%s' "$1"
	else
		printf '%s' "$2"
	fi
}

usage() {
	if is_zh; then
		cat <<'EOF'
用法: sh install-cli.sh [选项]

说明:
  独立安装 Reeve CLI（reeve）及其伴随本地后台内核（reeve-server），
  适用于无头服务器、SSH 终端、Linux arm64/amd64 与 macOS 纯命令行用户。
  桌面客户端安装请改用 install.sh；个人云站（Docker/systemd）请使用 scripts/install-station.sh。

选项:
  --source <SRC>     下载源：auto（默认，GitHub 优先失败回退 Gitee）| github | gitee
  --version <VER>    指定 CLI 版本（如 0.1.063；默认安装最新非草稿 cli-v* 版本）
  --bin-dir <DIR>    安装目录（默认 ~/.local/bin）
  --dry-run          仅探测平台、解析版本并打印安装计划，不修改系统文件
  --uninstall        卸载已安装的 reeve 与 reeve-server（保留用户数据）
  -h, --help         显示本帮助信息

环境变量:
  REEVE_SOURCE=auto|github|gitee  指定下载源
  REEVE_LANG=en|zh-CN             覆盖安装脚本输出语言（默认跟随终端 locale）
  REEVE_CLI_VERSION=<VER>         同 --version
  REEVE_CLI_BIN_DIR=<DIR>         同 --bin-dir
EOF
	else
		cat <<'EOF'
Usage: sh install-cli.sh [options]

Description:
  Installs the standalone Reeve CLI (reeve) and its companion local daemon (reeve-server).
  Designed for headless servers, SSH sessions, Linux arm64/amd64, and macOS terminal users.
  For the Reeve Desktop GUI client, use install.sh; for Reeve Station, use scripts/install-station.sh.

Options:
  --source <SRC>     Download source: auto (default, GitHub first then Gitee) | github | gitee
  --version <VER>    Specific CLI version (e.g. 0.1.063; defaults to latest non-draft cli-v* release)
  --bin-dir <DIR>    Installation directory (default: ~/.local/bin)
  --dry-run          Detect platform, resolve version, and print plan without modifying files
  --uninstall        Remove installed reeve and reeve-server binaries (preserves user data)
  -h, --help         Show this help message

Environment variables:
  REEVE_SOURCE=auto|github|gitee  Download source
  REEVE_LANG=en|zh-CN             Override installer output language (auto-detected by default)
  REEVE_CLI_VERSION=<VER>         Same as --version
  REEVE_CLI_BIN_DIR=<DIR>         Same as --bin-dir
EOF
	fi
}

info() {
	printf '\033[1;34m==>\033[0m %s\n' "$*"
}

ok() {
	printf '  \033[1;32m✓\033[0m %s\n' "$*"
}

warn() {
	printf '  \033[1;33m!\033[0m %s\n' "$*" >&2
}

fail() {
	printf '\033[1;31m%s:\033[0m %s\n' "$(msg '错误' 'Error')" "$*" >&2
	exit 1
}

has_cmd() {
	command -v "$1" >/dev/null 2>&1
}

detect_platform() {
	os_name="$(uname -s)"
	arch_name="$(uname -m)"
	case "$os_name" in
	Darwin)
		OS="darwin"
		case "$arch_name" in
		arm64 | aarch64) ARCH="arm64" ;;
		x86_64 | amd64)
			if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = "1" ]; then
				ARCH="arm64"
			else
				ARCH="amd64"
			fi
			;;
		*) fail "$(msg "不支持的 macOS 架构: $arch_name" "Unsupported macOS architecture: $arch_name")" ;;
		esac
		;;
	Linux)
		OS="linux"
		case "$arch_name" in
		x86_64 | amd64) ARCH="amd64" ;;
		aarch64 | arm64) ARCH="arm64" ;;
		*) fail "$(msg "不支持的 Linux 架构: $arch_name" "Unsupported Linux architecture: $arch_name")" ;;
		esac
		;;
	*)
		fail "$(msg '当前脚本仅支持 macOS 与 Linux（Windows 请使用 install-cli.ps1）' 'This script supports macOS and Linux only (on Windows, run install-cli.ps1 in PowerShell)')"
		;;
	esac
	TARGET="${OS}-${ARCH}"
	ASSET_NAME="reeve-${TARGET}.tar.gz"
}

validate_version() {
	ver="$1"
	ver="${ver#v}"
	ver="${ver#cli-v}"
	if ! printf '%s' "$ver" | grep -Eq '^[0-9]+(\.[0-9]+){1,3}(-[0-9A-Za-z._-]+)?$'; then
		fail "$(msg "无效的版本号格式: $1" "Invalid version format: $1")"
	fi
	printf '%s' "$ver"
}

fetch_text() {
	url="$1"
	if has_cmd curl; then
		case "$url" in
		https://*)
			curl -fsSL --connect-timeout 10 --max-time 30 --proto '=https' --tlsv1.2 \
				-H "User-Agent: reeve-cli-installer/1.0" \
				-H "Accept: application/vnd.github+json, application/json" "$url"
			;;
		*)
			curl -fsSL --connect-timeout 10 --max-time 30 \
				-H "User-Agent: reeve-cli-installer/1.0" "$url"
			;;
		esac
	elif has_cmd wget; then
		case "$url" in
		https://*)
			wget -qO- --timeout=25 --tries=1 --https-only "$url"
			;;
		*)
			wget -qO- --timeout=25 --tries=1 "$url"
			;;
		esac
	else
		fail "$(msg '未检测到 curl 或 wget，请先安装其中之一' 'Neither curl nor wget was found; please install one of them first')"
	fi
}

fetch_file() {
	url="$1"
	dest="$2"
	if has_cmd curl; then
		case "$url" in
		https://*)
			curl -fL --connect-timeout 15 --proto '=https' --tlsv1.2 --progress-bar "$url" -o "$dest"
			;;
		*)
			curl -fL --connect-timeout 15 --progress-bar "$url" -o "$dest"
			;;
		esac
	elif has_cmd wget; then
		case "$url" in
		https://*)
			wget -q --https-only --show-progress -O "$dest" "$url" || wget -q --https-only -O "$dest" "$url"
			;;
		*)
			wget -q --show-progress -O "$dest" "$url" || wget -qO "$dest" "$url"
			;;
		esac
	else
		fail "$(msg '未检测到 curl 或 wget，请先安装其中之一' 'Neither curl nor wget was found; please install one of them first')"
	fi
}

compute_sha256() {
	file="$1"
	if has_cmd sha256sum; then
		sha256sum "$file" | awk '{print tolower($1)}'
	elif has_cmd shasum; then
		shasum -a 256 "$file" | awk '{print tolower($1)}'
	elif has_cmd openssl; then
		openssl dgst -sha256 "$file" | awk '{print tolower($NF)}'
	else
		fail "$(msg '未检测到 sha256sum / shasum / openssl，出于安全已拒绝跳过校验' 'Neither sha256sum, shasum, nor openssl was found; refusing to skip checksum verification')"
	fi
}

lookup_checksum() {
	sums_file="$1"
	want_name="$2"
	awk -v want="$want_name" '
		NF >= 2 {
			hash = tolower($1)
			name = $2
			sub(/^\*/, "", name)
			sub(/^.*\//, "", name)
			if (name == want && hash ~ /^[0-9a-f]{64}$/) {
				print hash
				exit
			}
		}
	' "$sums_file"
}

parse_latest_cli_tag() {
	json_body="$1"
	if has_cmd python3; then
		python3 -c '
import json, sys
data = json.load(sys.stdin)
items = data if isinstance(data, list) else []
for rel in items:
    if rel.get("draft") or rel.get("prerelease"):
        continue
    tag = str(rel.get("tag_name") or "").strip()
    if tag.startswith("cli-v"):
        print(tag)
        sys.exit(0)
sys.exit(1)
' <<EOF
$json_body
EOF
	elif has_cmd node; then
		node -e '
const fs = require("fs");
const items = JSON.parse(fs.readFileSync(0, "utf8"));
for (const rel of Array.isArray(items) ? items : []) {
  if (rel.draft || rel.prerelease) continue;
  const tag = String(rel.tag_name || "").trim();
  if (tag.startsWith("cli-v")) { console.log(tag); process.exit(0); }
}
process.exit(1);
' <<EOF
$json_body
EOF
	else
		printf '%s\n' "$json_body" | tr ',' '\n' | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\(cli-v[^"]*\)".*/\1/p' | head -n 1
	fi
}

verify_tar_safety() {
	archive_file="$1"
	unsafe_msg="$(msg '安装包在解压前检测到危险路径、硬链接或符号链接成员' 'Unsafe path, hardlink, or symlink detected in archive before extraction')"
	if has_cmd python3; then
		python3 -c '
import posixpath, sys, tarfile
with tarfile.open(sys.argv[1], "r:*") as tf:
    for m in tf.getmembers():
        if m.islnk() or m.issym():
            sys.stderr.write(f"link member rejected: {m.name}\n")
            sys.exit(1)
        if m.name.startswith("/") or m.name.startswith("\\"):
            sys.stderr.write(f"absolute path rejected: {m.name}\n")
            sys.exit(1)
        norm = posixpath.normpath(m.name.lstrip("./"))
        if norm == ".." or norm.startswith("../"):
            sys.stderr.write(f"path traversal rejected: {m.name}\n")
            sys.exit(1)
' "$archive_file" || fail "$unsafe_msg"
	else
		tar -tvzf "$archive_file" | awk '
			substr($1, 1, 1) == "h" || substr($1, 1, 1) == "l" { exit 1 }
			{
				p = $NF
				if (p ~ /^\// || p ~ /(^|\/)\.\.(\/|$)/) exit 1
			}
		' || fail "$unsafe_msg"
	fi
}

try_resolve_source() {
	src="$1"
	case "$src" in
	github)
		api_base="${CUSTOM_API_BASE:-https://api.github.com}"
		dl_base="${CUSTOM_DL_BASE:-https://github.com}"
		repo="$GITHUB_REPO"
		api_url="${api_base%/}/repos/${repo}/releases?per_page=30"
		;;
	gitee)
		api_base="${CUSTOM_API_BASE:-https://gitee.com}"
		dl_base="${CUSTOM_DL_BASE:-https://gitee.com}"
		repo="$GITEE_REPO"
		api_url="${api_base%/}/api/v5/repos/${repo}/releases?per_page=30"
		;;
	*)
		fail "$(msg "不支持的下载源: $src（可选: auto, github, gitee）" "Unsupported download source: $src (expected: auto, github, gitee)")"
		;;
	esac

	if [ -n "$TARGET_VERSION" ]; then
		clean_ver="$(validate_version "$TARGET_VERSION")"
		RESOLVED_TAG="cli-v${clean_ver}"
	else
		rels_json="$(fetch_text "$api_url" 2>/dev/null)" || return 1
		RESOLVED_TAG="$(parse_latest_cli_tag "$rels_json" 2>/dev/null || true)"
		[ -n "$RESOLVED_TAG" ] || return 1
		clean_ver="$(validate_version "$RESOLVED_TAG")"
	fi

	RESOLVED_VERSION="$clean_ver"
	ACTIVE_SOURCE="$src"
	ARCHIVE_URL="${dl_base%/}/${repo}/releases/download/${RESOLVED_TAG}/${ASSET_NAME}"
	CHECKSUMS_URL="${dl_base%/}/${repo}/releases/download/${RESOLVED_TAG}/checksums.txt"
	return 0
}

resolve_release() {
	norm_src="$(printf '%s' "$SOURCE" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')"
	case "$norm_src" in
	auto | "")
		if try_resolve_source "github"; then
			return 0
		fi
		warn "$(msg 'GitHub 发布源暂不可达或未找到 cli-v* 版本，尝试回退 Gitee 源...' 'GitHub release source is unreachable or no cli-v* tag was found; falling back to Gitee...')"
		if try_resolve_source "gitee"; then
			return 0
		fi
		fail "$(msg '无法从 GitHub 或 Gitee 解析 Reeve CLI 发布版本（标签 cli-v*）' 'Failed to resolve Reeve CLI release (tag cli-v*) from GitHub or Gitee')"
		;;
	github)
		try_resolve_source "github" || fail "$(msg '无法从 GitHub 解析 Reeve CLI 发布版本（标签 cli-v*）' 'Failed to resolve Reeve CLI release (tag cli-v*) from GitHub')"
		;;
	gitee)
		try_resolve_source "gitee" || fail "$(msg '无法从 Gitee 解析 Reeve CLI 发布版本（标签 cli-v*）' 'Failed to resolve Reeve CLI release (tag cli-v*) from Gitee')"
		;;
	*)
		fail "$(msg "不支持的下载源: $SOURCE（可选: auto, github, gitee）" "Unsupported download source: $SOURCE (expected: auto, github, gitee)")"
		;;
	esac
}

atomic_install_bin() {
	src_file="$1"
	dst_file="$2"
	staging="${dst_file}.staging.$$"
	cp "$src_file" "$staging"
	chmod 0755 "$staging"
	if [ "$OS" = "darwin" ] && has_cmd xattr; then
		xattr -d com.apple.quarantine "$staging" 2>/dev/null || true
	fi
	mv -f "$staging" "$dst_file"
}

uninstall_cli() {
	removed=0
	for name in reeve reeve-server; do
		target="${BIN_DIR}/${name}"
		if [ -e "$target" ] || [ -L "$target" ]; then
			rm -f "$target"
			ok "$(msg "已移除 $target" "Removed $target")"
			removed=1
		fi
	done
	if [ "$removed" -eq 0 ]; then
		info "$(msg "在 $BIN_DIR 中未发现已安装的 reeve / reeve-server" "No installed reeve or reeve-server found in $BIN_DIR")"
	else
		ok "$(msg 'Reeve CLI 已卸载（用户配置与会话数据仍保留在 ~/.config/reeve 与 $REEVE_HOME）' 'Reeve CLI uninstalled (user settings and session data preserved in ~/.config/reeve and $REEVE_HOME)')"
	fi
}

while [ $# -gt 0 ]; do
	case "$1" in
	--source)
		[ $# -ge 2 ] || fail "$(msg '--source 缺少参数（可选: auto, github, gitee）' '--source requires an argument (auto, github, or gitee)')"
		SOURCE="$2"
		shift
		;;
	--source=*)
		SOURCE="${1#--source=}"
		;;
	--version)
		[ $# -ge 2 ] || fail "$(msg '--version 缺少版本号参数' '--version requires a version string')"
		TARGET_VERSION="$2"
		shift
		;;
	--version=*)
		TARGET_VERSION="${1#--version=}"
		;;
	--bin-dir)
		[ $# -ge 2 ] || fail "$(msg '--bin-dir 缺少目录参数' '--bin-dir requires a directory path')"
		BIN_DIR="$2"
		shift
		;;
	--bin-dir=*)
		BIN_DIR="${1#--bin-dir=}"
		;;
	--dry-run)
		DRY_RUN=1
		;;
	--uninstall)
		UNINSTALL=1
		;;
	-h | --help)
		usage
		exit 0
		;;
	*)
		fail "$(msg "未知参数: $1（使用 --help 查看帮助）" "Unknown option: $1 (run with --help for usage)")"
		;;
	esac
	shift
done

if [ "$UNINSTALL" -eq 1 ]; then
	uninstall_cli
	exit 0
fi

detect_platform
info "$(msg "1/3 解析 Reeve CLI 最新发行版 (${TARGET})" "1/3 Resolving latest Reeve CLI release (${TARGET})")"
resolve_release
ok "$(msg "目标版本: ${RESOLVED_TAG}（源: ${ACTIVE_SOURCE}）" "Target version: ${RESOLVED_TAG} (source: ${ACTIVE_SOURCE})")"
ok "$(msg "归档地址: ${ARCHIVE_URL}" "Archive URL: ${ARCHIVE_URL}")"

if [ "$DRY_RUN" -eq 1 ]; then
	info "$(msg "预演模式（--dry-run）：计划安装至 ${BIN_DIR}/reeve（及随包 reeve-server），未修改系统文件" "Dry-run mode (--dry-run): would install to ${BIN_DIR}/reeve (with companion reeve-server); no files modified")"
	exit 0
fi

work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT INT TERM
archive_path="${work_dir}/${ASSET_NAME}"
sums_path="${work_dir}/checksums.txt"
stage_dir="${work_dir}/extract"

info "$(msg '2/3 下载并校验 SHA-256 完整性' '2/3 Downloading and verifying SHA-256 checksum')"
fetch_file "$CHECKSUMS_URL" "$sums_path"
expected_sha="$(lookup_checksum "$sums_path" "$ASSET_NAME")"
[ -n "$expected_sha" ] || fail "$(msg "checksums.txt 中未包含 ${ASSET_NAME} 的有效 SHA-256 摘要，已中止安装" "checksums.txt does not contain a valid SHA-256 entry for ${ASSET_NAME}; aborting installation")"

fetch_file "$ARCHIVE_URL" "$archive_path"
actual_sha="$(compute_sha256 "$archive_path")"
if [ "$actual_sha" != "$expected_sha" ]; then
	fail "$(msg "SHA-256 校验失败（期望 ${expected_sha}，实际 ${actual_sha}），已拒绝安装" "SHA-256 verification failed (expected ${expected_sha}, got ${actual_sha}); aborting installation")"
fi
ok "$(msg "SHA-256 校验通过 (${actual_sha})" "SHA-256 verified (${actual_sha})")"

verify_tar_safety "$archive_path"
mkdir -p "$stage_dir" "$BIN_DIR"
tar -xzf "$archive_path" -C "$stage_dir"

[ -f "${stage_dir}/reeve" ] || fail "$(msg '压缩包内未找到可执行文件 reeve' 'Executable reeve not found inside archive')"

info "$(msg "3/3 安装可执行文件至 ${BIN_DIR}" "3/3 Installing binaries to ${BIN_DIR}")"
atomic_install_bin "${stage_dir}/reeve" "${BIN_DIR}/reeve"
ok "$(msg "已安装 ${BIN_DIR}/reeve" "Installed ${BIN_DIR}/reeve")"

if [ -f "${stage_dir}/reeve-server" ]; then
	atomic_install_bin "${stage_dir}/reeve-server" "${BIN_DIR}/reeve-server"
	ok "$(msg "已安装伴随本地后台内核 ${BIN_DIR}/reeve-server" "Installed companion local daemon ${BIN_DIR}/reeve-server")"
else
	warn "$(msg '当前归档未包含 reeve-server（如为旧版本），纯本机离线模式请搭配 --remote 或桌面后台使用' 'Archive does not include reeve-server; use --remote or an active desktop daemon for local runs')"
fi

case ":${PATH:-}:" in
*":${BIN_DIR}:"*) ;;
*)
	warn "$(msg "目录 ${BIN_DIR} 尚未加入 PATH，请将下面这行追加到 ~/.zshrc 或 ~/.bashrc：" "Directory ${BIN_DIR} is not in your PATH yet. Add the following line to ~/.zshrc or ~/.bashrc:")"
	printf '    export PATH="%s:$PATH"\n' "$BIN_DIR" >&2
	;;
esac

if is_zh; then
	printf '\n\033[1;32m🎉 Reeve CLI %s 安装完成！\033[0m\n' "${RESOLVED_TAG}"
	printf '   • 首次启动 4 步引导（语言 / 主题 / 模型 / 安全）：reeve\n'
	printf '   • 一键探测并导入环境变量 API Key：reeve setup --detect-env\n'
	printf '   • OAuth 登录订阅账号：reeve login [chatgpt|copilot|opencode|kimi|qwen]\n'
else
	printf '\n\033[1;32m🎉 Reeve CLI %s installed successfully!\033[0m\n' "${RESOLVED_TAG}"
	printf '   • Launch 4-step interactive setup (language / theme / model / safety): reeve\n'
	printf '   • Auto-detect and import API keys from environment: reeve setup --detect-env\n'
	printf '   • Sign in via OAuth subscription: reeve login [chatgpt|copilot|opencode|kimi|qwen]\n'
fi
