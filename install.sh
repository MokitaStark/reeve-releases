#!/bin/sh
# Reeve Cross-Platform Environment Check & Desktop Installer (macOS / Linux)
#
# Install latest Reeve Desktop:
#   curl -fsSL https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.sh | sh
#   (Auto fallback from GitHub to Gitee):
#   curl -fsSL https://gitee.com/mokitaCheng/reeve-releases/raw/main/install.sh | REEVE_SOURCE=auto sh
#   (China mirror via Gitee):
#   curl -fsSL https://gitee.com/mokitaCheng/reeve-releases/raw/main/install.sh | REEVE_SOURCE=gitee sh
#
# Install missing recommended dependencies automatically and install Reeve:
#   curl -fsSL https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.sh | sh -s -- --install-deps
#
# Run host environment diagnostics only:
#   curl -fsSL https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.sh | sh -s -- --check-only
#
# Uninstall Reeve Desktop (keeps user projects and conversation data):
#   curl -fsSL https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.sh | sh -s -- --uninstall

set -eu

APP_NAME="Reeve"
SLUG="reeve"
BUNDLE="Reeve.app"
SOURCE="${REEVE_SOURCE:-github}"
CUSTOM_RELEASE_REPO="${REEVE_RELEASE_REPO:-}"
CUSTOM_GITHUB_BASE="${REEVE_GITHUB_BASE:-}"
RELEASE_REPO="${CUSTOM_RELEASE_REPO:-MokitaStark/reeve-releases}"
GITHUB_BASE="${CUSTOM_GITHUB_BASE:-https://github.com}"
UPDATE_PUBLIC_KEY="${REEVE_UPDATE_PUBLIC_KEY:-ZkdQ9//91Bgho1v91l2J/cd5LYI4htz58Lml9YZ7uvw=}"
INSTALL_DIR="${REEVE_INSTALL_DIR:-}"
NO_OPEN="${REEVE_NO_OPEN:-}"
AUTO_INSTALL_DEPS="${REEVE_INSTALL_DEPS:-0}"
CHECK_ONLY=0
UNINSTALL=0
STANDALONE_CLI_CMD="curl -fsSL https://github.com/MokitaStark/reeve-releases/raw/main/install-cli.sh | sh"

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
		cat <<EOF
用法: sh install.sh [选项]

说明:
  本脚本安装 Reeve 桌面客户端（macOS 安装后自动将随包旗舰 CLI 软链为 ~/.local/bin/reeve，不覆盖已有独立 CLI）。
  纯 CLI 独立安装（含 Intel Mac / Linux arm64 / 无头服务器）请运行:
    $STANDALONE_CLI_CMD
  个人云站部署请使用 scripts/install-station.sh。

选项:
  --source <SRC>   指定下载源（auto、github 或 gitee，默认 github；auto 优先 GitHub 失败回退 Gitee）
  --install-deps   自动调用系统包管理器 (brew/apt/dnf/pacman) 安装缺失的推荐环境依赖
  --check-only     仅执行宿主机环境检测，不下载或安装 $APP_NAME
  --no-open        安装完成后不自动启动 $APP_NAME
  --uninstall      卸载已安装的 ${APP_NAME}（保留用户配置、项目数据与独立安装的 CLI）
  -h, --help       显示本帮助信息

环境变量:
  REEVE_SOURCE=auto|github|gitee  指定默认下载源（支持 auto 自动回退 Gitee）
  REEVE_LANG=en|zh-CN             覆盖安装脚本提示语言（默认自动跟随终端 locale）
  REEVE_INSTALL_DEPS=1            等同于 --install-deps
  REEVE_INSTALL_DIR=...           自定义安装目录（macOS 默认 /Applications 或 ~/Applications，Linux 默认 ~/.local/reeve.app）
  REEVE_NO_OPEN=1                 等同于 --no-open
EOF
	else
		cat <<EOF
Usage: sh install.sh [options]

Description:
  Installs the Reeve Desktop client (on macOS, links the bundled flagship CLI to
  ~/.local/bin/reeve without overwriting an existing standalone CLI installation).
  For standalone CLI installation (including Intel Mac, Linux arm64, and headless servers):
    $STANDALONE_CLI_CMD
  For self-hosted Reeve Station deployment, use scripts/install-station.sh.

Options:
  --source <SRC>   Download source: auto, github, or gitee (default: github; auto falls back to Gitee)
  --install-deps   Automatically install missing recommended dependencies via brew/apt/dnf/pacman
  --check-only     Run host environment diagnostics without downloading or installing $APP_NAME
  --no-open        Do not launch $APP_NAME automatically after installation
  --uninstall      Uninstall $APP_NAME (preserves user settings, project data, and standalone CLI)
  -h, --help       Show this help message

Environment variables:
  REEVE_SOURCE=auto|github|gitee  Default download source
  REEVE_LANG=en|zh-CN             Override installer output language (auto-detected by default)
  REEVE_INSTALL_DEPS=1            Equivalent to --install-deps
  REEVE_INSTALL_DIR=...           Custom install directory (macOS: /Applications or ~/Applications; Linux: ~/.local/reeve.app)
  REEVE_NO_OPEN=1                 Equivalent to --no-open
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

fail_unsupported_gui_arch() {
	platform_desc_zh="$1"
	platform_desc_en="$2"
	if is_zh; then
		printf '\033[1;31m错误:\033[0m %s\n' "$platform_desc_zh" >&2
		printf '  请直接复制并运行以下独立旗舰 CLI 安装命令：\n' >&2
		printf '    %s\n' "$STANDALONE_CLI_CMD" >&2
	else
		printf '\033[1;31mError:\033[0m %s\n' "$platform_desc_en" >&2
		printf '  Install the standalone flagship Reeve CLI directly by running:\n' >&2
		printf '    %s\n' "$STANDALONE_CLI_CMD" >&2
	fi
	exit 1
}

has_cmd() {
	command -v "$1" >/dev/null 2>&1
}

fetch_text() {
	url="$1"
	if has_cmd curl; then
		case "$url" in
		https://*)
			curl -fsSL --connect-timeout 10 --max-time 30 --proto '=https' --tlsv1.2 "$url"
			;;
		*)
			curl -fsSL --connect-timeout 10 --max-time 30 "$url"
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
		[ "${UI_LANG:-zh}" = "zh" ] && fail "未检测到 curl 或 wget，请先安装其中之一"
		fail "Neither curl nor wget was found; please install one of them first"
	fi
}

fetch_file() {
	url="$1"
	dest="$2"
	if has_cmd curl; then
		case "$url" in
		https://*)
			curl -fL --proto '=https' --tlsv1.2 --progress-bar "$url" -o "$dest"
			;;
		*)
			curl -fL --progress-bar "$url" -o "$dest"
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
		[ "${UI_LANG:-zh}" = "zh" ] && fail "未检测到 curl 或 wget，请先安装其中之一"
		fail "Neither curl nor wget was found; please install one of them first"
	fi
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
			# Detect native arm64 even when running inside a Rosetta x86_64 terminal on Apple Silicon
			if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = "1" ]; then
				ARCH="arm64"
			else
				fail_unsupported_gui_arch \
					"Reeve macOS 桌面 GUI 安装包暂仅构建 Apple Silicon (darwin/arm64)，当前为 Intel Mac (darwin/amd64)。" \
					"Reeve Desktop GUI for macOS is currently built for Apple Silicon (darwin/arm64) only; detected Intel Mac (darwin/amd64)."
			fi
			;;
		*) fail "$(msg "不支持的 macOS 架构: $arch_name" "Unsupported macOS architecture: $arch_name")" ;;
		esac
		;;
	Linux)
		OS="linux"
		case "$arch_name" in
		x86_64 | amd64) ARCH="amd64" ;;
		aarch64 | arm64)
			fail_unsupported_gui_arch \
				"Reeve Linux 桌面 GUI 安装包暂仅构建 x86_64 (linux/amd64)，当前为 Linux ARM64 (linux/arm64)。" \
				"Reeve Desktop GUI for Linux is currently built for x86_64 (linux/amd64) only; detected Linux ARM64 (linux/arm64)."
			;;
		*) fail "$(msg "不支持的 Linux 架构: $arch_name" "Unsupported Linux architecture: $arch_name")" ;;
		esac
		;;
	*)
		fail "$(msg '当前脚本仅支持 macOS 与 Linux（Windows 请使用 PowerShell 运行 install.ps1）' 'This script supports macOS and Linux only (on Windows, run install.ps1 in PowerShell)')"
		;;
	esac
	TARGET="${OS}-${ARCH}"
}

detect_browser() {
	if [ "$OS" = "darwin" ]; then
		for app in \
			"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
			"$HOME/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
			"/Applications/Chromium.app/Contents/MacOS/Chromium" \
			"/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" \
			"/Applications/Brave Browser.app/Contents/MacOS/Brave Browser"; do
			if [ -x "$app" ]; then
				printf '%s' "$app"
				return 0
			fi
		done
	fi
	for bin in google-chrome google-chrome-stable chromium chromium-browser microsoft-edge brave-browser; do
		if has_cmd "$bin"; then
			command -v "$bin"
			return 0
		fi
	done
	return 1
}

run_root_pkg() {
	if [ "$(id -u)" = "0" ]; then
		"$@"
	elif has_cmd sudo; then
		sudo "$@"
	else
		warn "$(msg "需要 root 权限或 sudo 以执行: $*" "Root privileges or sudo are required to run: $*")"
		return 1
	fi
}

install_missing_deps() {
	missing_list="$1"
	if [ -z "$missing_list" ]; then
		return 0
	fi
	info "$(msg "正在自动安装缺失的环境依赖: $missing_list" "Automatically installing missing dependencies: $missing_list")"
	if [ "$OS" = "darwin" ]; then
		if ! has_cmd brew; then
			warn "$(msg '未检测到 Homebrew (brew)，跳过自动安装可选依赖。可前往 https://brew.sh 安装后重试。' 'Homebrew (brew) was not found; skipping automatic installation of optional dependencies. Install from https://brew.sh and retry.')"
			return 0
		fi
		for pkg in $missing_list; do
			case "$pkg" in
			git) brew install git || true ;;
			ripgrep) brew install ripgrep || true ;;
			node) brew install node || true ;;
			esac
		done
		return 0
	fi

	if has_cmd apt-get; then
		run_root_pkg apt-get update -y || true
		apt_pkgs=""
		for pkg in $missing_list; do
			case "$pkg" in
			git) apt_pkgs="$apt_pkgs git" ;;
			ripgrep) apt_pkgs="$apt_pkgs ripgrep" ;;
			node) apt_pkgs="$apt_pkgs nodejs npm" ;;
			gtk4) apt_pkgs="$apt_pkgs libgtk-4-1 libatspi2.0-0 xdg-utils" ;;
			esac
		done
		if [ -n "$apt_pkgs" ]; then
			# shellcheck disable=SC2086
			run_root_pkg apt-get install -y $apt_pkgs || true
		fi
	elif has_cmd dnf; then
		dnf_pkgs=""
		for pkg in $missing_list; do
			case "$pkg" in
			git) dnf_pkgs="$dnf_pkgs git" ;;
			ripgrep) dnf_pkgs="$dnf_pkgs ripgrep" ;;
			node) dnf_pkgs="$dnf_pkgs nodejs npm" ;;
			gtk4) dnf_pkgs="$dnf_pkgs gtk4 at-spi2-core xdg-utils" ;;
			esac
		done
		if [ -n "$dnf_pkgs" ]; then
			# shellcheck disable=SC2086
			run_root_pkg dnf install -y $dnf_pkgs || true
		fi
	elif has_cmd pacman; then
		pac_pkgs=""
		for pkg in $missing_list; do
			case "$pkg" in
			git) pac_pkgs="$pac_pkgs git" ;;
			ripgrep) pac_pkgs="$pac_pkgs ripgrep" ;;
			node) pac_pkgs="$pac_pkgs nodejs npm" ;;
			gtk4) pac_pkgs="$pac_pkgs gtk4 at-spi2-core xdg-utils" ;;
			esac
		done
		if [ -n "$pac_pkgs" ]; then
			# shellcheck disable=SC2086
			run_root_pkg pacman -Sy --noconfirm $pac_pkgs || true
		fi
	else
		warn "$(msg "未识别到 apt-get / dnf / pacman，请手动安装: $missing_list" "Could not find apt-get, dnf, or pacman; please install manually: $missing_list")"
	fi
}

check_environment() {
	info "$(msg "1/3 检测宿主机运行环境 ($TARGET)" "1/3 Checking host runtime environment ($TARGET)")"
	ok "$(msg "操作系统与架构" "OS & Architecture"): $(uname -s) $(uname -m) -> $TARGET"
	ok "$(msg 'Reeve 核心运行时: 安装包已内置独立 Go 后台与 SQLite 引擎（零外部运行时依赖）' 'Reeve core runtime: self-contained Go daemon & SQLite engine bundled (zero external runtime required)')"

	missing_deps=""

	if ! has_cmd tar || ! has_cmd gzip; then
		fail "$(msg '系统缺少基础解压工具 tar 或 gzip' 'Missing required archive utilities: tar or gzip')"
	fi

	# Linux GTK4 desktop runtime check
	if [ "$OS" = "linux" ]; then
		if has_cmd ldconfig && ldconfig -p 2>/dev/null | grep -q "libgtk-4.so"; then
			ok "$(msg 'Linux 图形运行时: 已就绪 (libgtk-4)' 'Linux GUI runtime: ready (libgtk-4)')"
		elif [ -f /usr/lib/x86_64-linux-gnu/libgtk-4.so.1 ] || [ -f /usr/lib64/libgtk-4.so.1 ] || [ -f /usr/lib/libgtk-4.so.1 ]; then
			ok "$(msg 'Linux 图形运行时: 已就绪 (libgtk-4)' 'Linux GUI runtime: ready (libgtk-4)')"
		else
			warn "$(msg 'Linux 图形运行时: 未检测到 libgtk-4（桌面窗口渲染需要 GTK4）' 'Linux GUI runtime: libgtk-4 not detected (GTK4 is required for desktop window rendering)')"
			missing_deps="$missing_deps gtk4"
		fi
	fi

	# Git check
	if has_cmd git; then
		git_ver="$(git --version 2>/dev/null | head -n 1)"
		ok "$(msg "Git 版本控制与多智能体 Worktree 隔离: $git_ver" "Git version control & multi-agent worktree isolation: $git_ver")"
	else
		warn "$(msg 'Git: 未安装（建议安装以启用代码变更审阅与多智能体 Worktree 沙箱）' 'Git: not installed (recommended for diff review and multi-agent Git worktree sandboxes)')"
		missing_deps="$missing_deps git"
	fi

	# Ripgrep check
	if has_cmd rg; then
		rg_ver="$(rg --version 2>/dev/null | head -n 1)"
		ok "$(msg "Ripgrep 高速代码搜索: $rg_ver" "Ripgrep fast code search: $rg_ver")"
	else
		warn "$(msg 'Ripgrep (rg): 未安装（将自动回退至内置 Go 文件检索；安装 rg 可获得更快大仓库搜索体验）' 'Ripgrep (rg): not installed (falls back to built-in Go search; install rg for faster search on large repos)')"
		missing_deps="$missing_deps ripgrep"
	fi

	# Node / Bun check (for JS plugin workers)
	if has_cmd bun; then
		bun_ver="$(bun --version 2>/dev/null | head -n 1)"
		ok "$(msg "插件脚本运行时: Bun $bun_ver" "Plugin script runtime: Bun $bun_ver")"
	elif has_cmd node; then
		node_ver="$(node --version 2>/dev/null | head -n 1)"
		ok "$(msg "插件脚本运行时: Node.js $node_ver" "Plugin script runtime: Node.js $node_ver")"
	else
		warn "$(msg 'Node.js / Bun: 未安装（基础对话与内置工具无需安装；运行 JS 插件 Worker 或 npm 安装外部 CLI 时需要）' 'Node.js / Bun: not installed (optional; only needed for JS plugin workers or installing external npm CLIs)')"
		missing_deps="$missing_deps node"
	fi

	# Chrome / Chromium check (for CDP browser automation)
	if browser_bin="$(detect_browser)"; then
		ok "$(msg "CDP 自动化浏览器: $browser_bin" "CDP automation browser: $browser_bin")"
	else
		warn "$(msg 'Chrome / Chromium: 未检测到（如需使用内置 CDP 自动化浏览器面板，可安装 Google Chrome 或 Chromium）' 'Chrome / Chromium: not detected (install Google Chrome or Chromium to enable the built-in CDP browser automation panel)')"
	fi

	# External coding Agent CLI probe
	detected_clis=""
	for cli in claude codex gemini aider agy opencode goose; do
		if has_cmd "$cli"; then
			detected_clis="$detected_clis $cli"
		fi
	done
	if [ -n "$detected_clis" ]; then
		ok "$(msg "已识别外部编码 CLI:${detected_clis}（可直接作为团队角色协同调度）" "Detected external coding CLIs:${detected_clis} (ready for multi-agent team orchestration)")"
	else
		ok "$(msg '外部编码 CLI: 暂未安装（启动 Reeve 后可在「设置 → Agent CLI」中一键安装）' 'External coding CLIs: none installed yet (can be installed anytime from Settings -> Agent CLI)')"
	fi

	if [ -n "$missing_deps" ]; then
		if [ "$AUTO_INSTALL_DEPS" = "1" ]; then
			install_missing_deps "$missing_deps"
		else
			if is_zh; then
				printf '  \033[0;36m提示:\033[0m 如需脚本自动补齐上述可选依赖，可追加 \033[1m--install-deps\033[0m 参数重新运行。\n'
			else
				printf '  \033[0;36mTip:\033[0m Re-run with \033[1m--install-deps\033[0m to install the missing dependencies above automatically.\n'
			fi
		fi
	fi
}

parse_json_top_field() {
	kind="$1"
	key="$2"
	json_text="$3"
	if has_cmd python3; then
		printf '%s' "$json_text" | python3 -c '
import json, sys
kind, key = sys.argv[1], sys.argv[2]
v = json.load(sys.stdin).get(key)
if kind == "string" and isinstance(v, str):
    sys.stdout.write(v)
elif kind == "int" and isinstance(v, int) and not isinstance(v, bool):
    sys.stdout.write(str(v))
' "$kind" "$key" 2>/dev/null && return 0
	elif has_cmd node; then
		printf '%s' "$json_text" | node -e '
const fs = require("fs");
const [kind, key] = process.argv.slice(1);
const v = JSON.parse(fs.readFileSync(0, "utf8"))[key];
if (kind === "string" && typeof v === "string") process.stdout.write(v);
else if (kind === "int" && typeof v === "number" && Number.isFinite(v)) process.stdout.write(String(Math.trunc(v)));
' "$kind" "$key" 2>/dev/null && return 0
	fi
	printf '%s' "$json_text" | awk -v kind="$kind" -v target="$key" '
	{ s = s $0 "\n" }
	END {
		n = length(s)
		depth = 0
		in_str = 0
		esc = 0
		expect_key = 0
		for (i = 1; i <= n; i++) {
			c = substr(s, i, 1)
			if (in_str) {
				if (esc) { esc = 0 }
				else if (c == "\\") { esc = 1 }
				else if (c == "\"") { in_str = 0 }
				continue
			}
			if (c == "{" || c == "[") {
				depth++
				expect_key = (depth == 1 && c == "{")
				continue
			}
			if (c == "}" || c == "]") {
				depth--
				expect_key = 0
				continue
			}
			if (c == "," && depth == 1) {
				expect_key = 1
				continue
			}
			if (depth == 1 && expect_key && c == "\"") {
				k = ""
				j = i + 1
				kesc = 0
				while (j <= n) {
					kc = substr(s, j, 1)
					if (kesc) { k = k kc; kesc = 0 }
					else if (kc == "\\") { k = k kc; kesc = 1 }
					else if (kc == "\"") { break }
					else { k = k kc }
					j++
				}
				i = j
				expect_key = 0
				p = i + 1
				while (p <= n && substr(s, p, 1) ~ /[ \t\r\n]/) p++
				if (substr(s, p, 1) == ":") {
					p++
					while (p <= n && substr(s, p, 1) ~ /[ \t\r\n]/) p++
					if (k == target) {
						vc = substr(s, p, 1)
						if (kind == "string" && vc == "\"") {
							val = ""
							q = p + 1
							vesc = 0
							while (q <= n) {
								vch = substr(s, q, 1)
								if (vesc) {
									if (vch == "\"" || vch == "\\" || vch == "/") val = val vch
									else val = val "\\" vch
									vesc = 0
								} else if (vch == "\\") {
									vesc = 1
								} else if (vch == "\"") {
									break
								} else {
									val = val vch
								}
								q++
							}
							printf "%s\n", val
							exit
						}
						if (kind == "int" && vc ~ /[0-9]/) {
							val = ""
							q = p
							while (q <= n && substr(s, q, 1) ~ /[0-9]/) {
								val = val substr(s, q, 1)
								q++
							}
							printf "%s\n", val
							exit
						}
						exit
					}
				}
				continue
			}
			if (c == "\"") {
				in_str = 1
			}
		}
	}'
}

parse_json_string() {
	parse_json_top_field "string" "$1" "$2"
}

parse_json_int() {
	parse_json_top_field "int" "$1" "$2"
}

validate_base_url() {
	base="${1%/}"
	case "$base" in
	https://*)
		return 0
		;;
	http://127.0.0.1 | http://127.0.0.1:* | http://localhost | http://localhost:*)
		return 0
		;;
	*)
		[ "${UI_LANG:-zh}" = "zh" ] && fail "拒绝非 HTTPS 安装源地址: $base"
		fail "Refusing non-HTTPS release source URL: $base"
		;;
	esac
}

validate_version_string() {
	case "$1" in
	"" | *[!0-9A-Za-z.-]* | .* | *.)
		[ "${UI_LANG:-zh}" = "zh" ] && fail "版本号格式非法: $1"
		fail "Invalid version string: $1"
		;;
	esac
	if ! printf '%s' "$1" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+(\.[0-9]+)?(-[0-9A-Za-z]+([.-][0-9A-Za-z]+)*)?$'; then
		[ "${UI_LANG:-zh}" = "zh" ] && fail "版本号格式不符合发布规范: $1"
		fail "Version format does not match release specification: $1"
	fi
}

compute_sha256_file() {
	file="$1"
	if has_cmd sha256sum; then
		sha256sum "$file" | awk '{print $1}'
	elif has_cmd shasum; then
		shasum -a 256 "$file" | awk '{print $1}'
	elif has_cmd openssl; then
		openssl dgst -sha256 -r "$file" | awk '{print $1}'
	elif has_cmd python3; then
		python3 -c '
import hashlib, sys
h = hashlib.sha256()
with open(sys.argv[1], "rb") as f:
    for chunk in iter(lambda: f.read(65536), b""):
        h.update(chunk)
sys.stdout.write(h.hexdigest())
' "$file"
	elif has_cmd node; then
		node -e '
const fs = require("fs"), crypto = require("crypto");
const h = crypto.createHash("sha256");
h.update(fs.readFileSync(process.argv[1]));
process.stdout.write(h.digest("hex"));
' "$file"
	else
		if [ "${UI_LANG:-zh}" = "zh" ]; then
			fail "未找到 SHA-256 计算工具（sha256sum/shasum/openssl/python3/node）"
		else
			fail "No SHA-256 tool found (sha256sum/shasum/openssl/python3/node)"
		fi
	fi
}

verify_ed25519_digest_python() {
	digest_hex="$1"
	sig_b64="$2"
	pub_b64="$3"
	python3 -c '
import base64, hashlib, sys

digest = bytes.fromhex(sys.argv[1])
sig = base64.b64decode(sys.argv[2], validate=True)
pub = base64.b64decode(sys.argv[3], validate=True)
if len(digest) != 32 or len(sig) != 64 or len(pub) != 32:
    sys.exit(1)

q = 2**255 - 19
l = 2**252 + 27742317777372353535851937790883648493
d = (-121665 * pow(121666, q - 2, q)) % q
I = pow(2, (q - 1) // 4, q)

def ed_add(P, Q):
    X1, Y1, Z1, T1 = P
    X2, Y2, Z2, T2 = Q
    A = ((Y1 - X1) * (Y2 - X2)) % q
    B = ((Y1 + X1) * (Y2 + X2)) % q
    C = (2 * d * T1 * T2) % q
    D = (2 * Z1 * Z2) % q
    E = (B - A) % q
    F = (D - C) % q
    G = (D + C) % q
    H = (B + A) % q
    return ((E * F) % q, (G * H) % q, (F * G) % q, (E * H) % q)

def scalarmult(P, e):
    Q = (0, 1, 1, 0)
    while e > 0:
        if e & 1:
            Q = ed_add(Q, P)
        P = ed_add(P, P)
        e >>= 1
    return Q

def xrecover(y):
    xx = ((y * y - 1) * pow(d * y * y + 1, q - 2, q)) % q
    x = pow(xx, (q + 3) // 8, q)
    if (x * x - xx) % q != 0:
        x = (x * I) % q
    if (x * x - xx) % q != 0:
        raise ValueError("not on curve")
    if x % 2 != 0:
        x = q - x
    return x

def decodepoint(s):
    y = int.from_bytes(s, "little") & ((1 << 255) - 1)
    if y >= q:
        raise ValueError("y >= q")
    x = xrecover(y)
    sign = (s[31] >> 7) & 1
    if x == 0 and sign == 1:
        raise ValueError("non-canonical zero")
    if (x & 1) != sign:
        x = q - x
    return (x, y, 1, (x * y) % q)

def is_equal(P, Q):
    x1, y1, z1, _ = P
    x2, y2, z2, _ = Q
    return (x1 * z2 - x2 * z1) % q == 0 and (y1 * z2 - y2 * z1) % q == 0

try:
    Bx = (15112221349535400772501151409588531511454012693041857206046113283949847762202) % q
    By = (46316835694926478169428394003475163141307993866256225615783033603165251855960) % q
    B = (Bx, By, 1, (Bx * By) % q)
    A = decodepoint(pub)
    R = decodepoint(sig[:32])
    S = int.from_bytes(sig[32:], "little")
    if S >= l:
        sys.exit(1)
    h = int.from_bytes(hashlib.sha512(sig[:32] + pub + digest).digest(), "little") % l
    left = scalarmult(B, S)
    right = ed_add(R, scalarmult(A, h))
    sys.exit(0 if is_equal(left, right) else 1)
except Exception:
    sys.exit(1)
' "$digest_hex" "$sig_b64" "$pub_b64"
}

verify_ed25519_digest_node() {
	digest_hex="$1"
	sig_b64="$2"
	pub_b64="$3"
	node -e '
const crypto = require("crypto");
const digest = Buffer.from(process.argv[1], "hex");
const sig = Buffer.from(process.argv[2], "base64");
const pubRaw = Buffer.from(process.argv[3], "base64");
if (digest.length !== 32 || sig.length !== 64 || pubRaw.length !== 32) process.exit(1);
const spkiPrefix = Buffer.from("302a300506032b6570032100", "hex");
const key = crypto.createPublicKey({ key: Buffer.concat([spkiPrefix, pubRaw]), format: "der", type: "spki" });
if (!crypto.verify(null, digest, key, sig)) process.exit(1);
' "$digest_hex" "$sig_b64" "$pub_b64"
}

verify_ed25519_digest_openssl() {
	digest_hex="$1"
	sig_b64="$2"
	pub_b64="$3"
	ver="$(openssl version 2>/dev/null || true)"
	case "$ver" in
	OpenSSL\ *) ;;
	*) return 1 ;;
	esac
	vtmp="$(mktemp -d)"
	decode_err=0
	if has_cmd xxd; then
		printf '%s' "$digest_hex" | xxd -r -p >"$vtmp/msg.bin" 2>/dev/null || decode_err=1
	else
		rem="$digest_hex"
		: >"$vtmp/msg.bin"
		while [ -n "$rem" ]; do
			byte_hex="${rem%"${rem#??}"}"
			rem="${rem#??}"
			case "$byte_hex" in
			[0-9a-fA-F][0-9a-fA-F])
				printf '%b' "\\$(printf '%03o' "0x$byte_hex")" >>"$vtmp/msg.bin" || {
					decode_err=1
					break
				}
				;;
			*)
				decode_err=1
				break
				;;
			esac
		done
	fi
	if [ "$decode_err" = "0" ] && has_cmd base64; then
		printf '%s' "$sig_b64" | base64 -d >"$vtmp/sig.bin" 2>/dev/null || decode_err=1
		printf 'MCowBQYDK2VwAyEA' | base64 -d >"$vtmp/pub.der" 2>/dev/null || decode_err=1
		printf '%s' "$pub_b64" | base64 -d >>"$vtmp/pub.der" 2>/dev/null || decode_err=1
		if [ "$decode_err" = "0" ] && openssl pkeyutl -verify -pubin -inform DER -inkey "$vtmp/pub.der" -rawin -in "$vtmp/msg.bin" -sigfile "$vtmp/sig.bin" >/dev/null 2>&1; then
			rm -rf "$vtmp"
			return 0
		fi
	fi
	rm -rf "$vtmp"
	return 1
}

verify_archive_signature() {
	archive_file="$1"
	sig_b64="$2"
	pub_b64="$3"
	if [ -z "$sig_b64" ] || [ -z "$pub_b64" ]; then
		if [ "${UI_LANG:-zh}" = "zh" ]; then
			fail "缺少安装包 Ed25519 签名或公钥"
		else
			fail "Missing archive Ed25519 signature or public key"
		fi
	fi
	digest_hex="$(compute_sha256_file "$archive_file")"
	if [ "${UI_LANG:-zh}" = "zh" ]; then
		sig_ok_msg="安装包 Ed25519 密码学签名校验通过 (SHA-256: ${digest_hex})"
		sig_fail_msg="安装包 Ed25519 签名校验失败，文件可能已被篡改"
	else
		sig_ok_msg="Archive Ed25519 cryptographic signature verified (SHA-256: ${digest_hex})"
		sig_fail_msg="Archive Ed25519 signature verification failed; the file may have been tampered with"
	fi
	if has_cmd python3; then
		if verify_ed25519_digest_python "$digest_hex" "$sig_b64" "$pub_b64"; then
			ok "$sig_ok_msg"
			return 0
		fi
		fail "$sig_fail_msg"
	elif has_cmd node; then
		if verify_ed25519_digest_node "$digest_hex" "$sig_b64" "$pub_b64"; then
			ok "$sig_ok_msg"
			return 0
		fi
		fail "$sig_fail_msg"
	elif has_cmd openssl; then
		if verify_ed25519_digest_openssl "$digest_hex" "$sig_b64" "$pub_b64"; then
			ok "$sig_ok_msg"
			return 0
		fi
		if [ "${UI_LANG:-zh}" = "zh" ]; then
			fail "安装包 Ed25519 签名校验失败或 OpenSSL 版本过旧，文件可能已被篡改"
		else
			fail "Archive Ed25519 signature verification failed or OpenSSL is too old"
		fi
	else
		if [ "${UI_LANG:-zh}" = "zh" ]; then
			fail "未找到支持 Ed25519 验签的运行时 (python3 / node / OpenSSL)，已拒绝继续安装"
		else
			fail "No runtime capable of Ed25519 verification found (python3 / node / OpenSSL); aborting installation"
		fi
	fi
}

validate_install_dir() {
	dir="$1"
	if [ -z "$dir" ]; then
		[ "${UI_LANG:-zh}" = "zh" ] && fail "安装目录不能为空"
		fail "Install directory cannot be empty"
	fi
	nl="$(printf '\n_')"
	nl="${nl%_}"
	cr="$(printf '\r')"
	case "$dir" in
	*"$nl"* | *"$cr"*)
		[ "${UI_LANG:-zh}" = "zh" ] && fail "安装目录包含非法控制字符"
		fail "Install directory contains invalid control characters"
		;;
	*'$'* | *'`'* | *'"'* | *"'"* | *'\'* | *';'* | *'|'* | *'&'* | *'<'* | *'>'*)
		[ "${UI_LANG:-zh}" = "zh" ] && fail "安装目录包含不安全特殊字符: $dir"
		fail "Install directory contains unsafe special characters: $dir"
		;;
	esac
	norm="${dir%/}"
	if [ -z "$norm" ] || [ "$norm" = "/" ] || [ "$norm" = "." ] || [ "$norm" = ".." ] || [ "$norm" = "$HOME" ]; then
		[ "${UI_LANG:-zh}" = "zh" ] && fail "拒绝使用危险的安装目录: $dir"
		fail "Refusing unsafe install directory: $dir"
	fi
	case "$norm" in
	.. | ../* | */.. | */../*)
		[ "${UI_LANG:-zh}" = "zh" ] && fail "安装目录不允许包含 .. 路径片段: $dir"
		fail "Install directory must not contain '..' path segments: $dir"
		;;
	esac
}

verify_tar_archive_safety() {
	archive_file="$1"
	required_prefix="${2:-}"
	if ! entries="$(tar -tzf "$archive_file")"; then
		[ "${UI_LANG:-zh}" = "zh" ] && fail "读取归档目录失败: $archive_file"
		fail "Failed to list archive entries: $archive_file"
	fi
	if [ -z "$entries" ]; then
		[ "${UI_LANG:-zh}" = "zh" ] && fail "安装包归档内容为空"
		fail "Archive is empty"
	fi
	old_ifs="$IFS"
	IFS='
'
	for entry in $entries; do
		clean="${entry#./}"
		clean="${clean%/}"
		if [ -z "$clean" ] && [ "$entry" = "./" ]; then
			continue
		fi
		case "$entry" in
		/*)
			IFS="$old_ifs"
			[ "${UI_LANG:-zh}" = "zh" ] && fail "安装包包含非法的绝对路径成员: $entry"
			fail "Archive contains illegal absolute path entry: $entry"
			;;
		esac
		case "$clean" in
		.. | ../* | */.. | */../*)
			IFS="$old_ifs"
			[ "${UI_LANG:-zh}" = "zh" ] && fail "安装包包含路径穿越成员: $entry"
			fail "Archive contains path traversal entry: $entry"
			;;
		esac
		if [ -n "$required_prefix" ]; then
			case "$clean" in
			"$required_prefix" | "$required_prefix"/*) ;;
			*)
				IFS="$old_ifs"
				[ "${UI_LANG:-zh}" = "zh" ] && fail "安装包包含预期目录外的成员: $entry"
				fail "Archive contains entry outside expected bundle prefix: $entry"
				;;
			esac
		fi
	done
	IFS="$old_ifs"

	if [ "${UI_LANG:-zh}" = "zh" ]; then
		link_err_msg="安装包在解压前检测到危险符号链接或硬链接成员"
	else
		link_err_msg="Unsafe symlink or hardlink detected in archive before extraction"
	fi
	if has_cmd python3; then
		python3 -c '
import posixpath, sys, tarfile
with tarfile.open(sys.argv[1], "r:*") as tf:
    for m in tf.getmembers():
        if m.islnk():
            sys.stderr.write(f"hardlink member rejected: {m.name} -> {m.linkname}\n")
            sys.exit(1)
        if m.issym():
            target = m.linkname or ""
            if not target or target.startswith("/") or target.startswith("\\"):
                sys.stderr.write(f"absolute symlink rejected: {m.name} -> {target}\n")
                sys.exit(1)
            parent = posixpath.dirname(m.name.lstrip("./"))
            joined = posixpath.normpath(posixpath.join(parent, target))
            if joined == ".." or joined.startswith("../"):
                sys.stderr.write(f"escaping symlink rejected: {m.name} -> {target}\n")
                sys.exit(1)
' "$archive_file" || fail "$link_err_msg"
	else
		tar -tvzf "$archive_file" | awk '
			substr($1, 1, 1) == "h" { exit 1 }
			substr($1, 1, 1) == "l" {
				pos = index($0, " -> ")
				if (pos == 0) exit 1
				target = substr($0, pos + 4)
				if (target == "" || target ~ /^\// || target ~ /(^|\/)\.\.(\/|$)/) exit 1
			}
		' || fail "$link_err_msg"
	fi
}

verify_extracted_symlinks() {
	root_dir="$1"
	links="$(find "$root_dir" -type l 2>/dev/null || true)"
	if [ -z "$links" ]; then
		return 0
	fi
	if [ "${UI_LANG:-zh}" = "zh" ]; then
		escape_msg="安装包解压后包含越界符号链接"
	else
		escape_msg="Extracted archive contains an escaping symlink"
	fi
	if has_cmd python3; then
		python3 -c '
import os, sys
root = os.path.realpath(sys.argv[1])
for path in sys.stdin.read().splitlines():
    if not path:
        continue
    resolved = os.path.realpath(path)
    if resolved != root and not resolved.startswith(root + os.sep):
        sys.stderr.write(f"symlink escapes staging directory: {path} -> {resolved}\n")
        sys.exit(1)
' "$root_dir" <<EOF || fail "$escape_msg"
$links
EOF
	elif has_cmd node; then
		node -e '
const fs = require("fs"), path = require("path");
const root = fs.realpathSync(process.argv[1]);
const lines = fs.readFileSync(0, "utf8").split(/\r?\n/).filter(Boolean);
for (const p of lines) {
  let resolved;
  try { resolved = fs.realpathSync(p); } catch { process.exit(1); }
  if (resolved !== root && !resolved.startsWith(root + path.sep)) process.exit(1);
}
' "$root_dir" <<EOF || fail "$escape_msg"
$links
EOF
	else
		if [ "${UI_LANG:-zh}" = "zh" ]; then
			fail "安装包包含符号链接但缺少路径校验运行时"
		else
			fail "Archive contains symlinks, but neither python3 nor node is available to validate symlink safety"
		fi
	fi
}

configure_source_defaults() {
	active_source="$1"
	case "$active_source" in
	github)
		GITHUB_BASE="${CUSTOM_GITHUB_BASE:-https://github.com}"
		RELEASE_REPO="${CUSTOM_RELEASE_REPO:-MokitaStark/reeve-releases}"
		;;
	gitee)
		GITHUB_BASE="${CUSTOM_GITHUB_BASE:-https://gitee.com}"
		RELEASE_REPO="${CUSTOM_RELEASE_REPO:-mokitaCheng/reeve-releases}"
		;;
	*)
		if [ "${UI_LANG:-zh}" = "zh" ]; then
			fail "不支持的下载源: $active_source（可选值: auto, github, gitee）"
		else
			fail "Unsupported download source: $active_source (expected: auto, github, gitee)"
		fi
		;;
	esac
}

try_resolve_manifest_from_source() {
	active_source="$1"
	configure_source_defaults "$active_source"
	case "$RELEASE_REPO" in
	*/*) ;;
	*)
		if [ "${UI_LANG:-zh}" = "zh" ]; then
			fail "RELEASE_REPO 格式非法: $RELEASE_REPO"
		else
			fail "Invalid RELEASE_REPO format: $RELEASE_REPO"
		fi
		;;
	esac
	if ! printf '%s' "$RELEASE_REPO" | grep -Eq '^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$'; then
		if [ "${UI_LANG:-zh}" = "zh" ]; then
			fail "RELEASE_REPO 格式非法: $RELEASE_REPO"
		else
			fail "Invalid RELEASE_REPO format: $RELEASE_REPO"
		fi
	fi
	validate_base_url "$GITHUB_BASE"
	if [ "$active_source" = "gitee" ]; then
		latest_api="${GITHUB_BASE%/}/api/v5/repos/${RELEASE_REPO}/releases/latest"
		latest_tag=""
		if latest_json="$(fetch_text "$latest_api" 2>/dev/null)"; then
			cand_tag="$(parse_json_string "tag_name" "$latest_json")"
			if printf '%s' "$cand_tag" | grep -Eq '^desktop-v[0-9A-Za-z._-]+$'; then
				latest_tag="$cand_tag"
			fi
		fi
		# Fall back to /releases?per_page=20&direction=desc when /releases/latest returns cli-v* or fails
		if [ -z "$latest_tag" ]; then
			list_api="${GITHUB_BASE%/}/api/v5/repos/${RELEASE_REPO}/releases?per_page=20&direction=desc"
			list_json="$(fetch_text "$list_api" 2>/dev/null)" || return 1
			if has_cmd python3; then
				latest_tag="$(python3 -c '
import json, re, sys
data = json.load(sys.stdin)
for rel in (data if isinstance(data, list) else []):
    if isinstance(rel, dict) and not rel.get("draft") and not rel.get("prerelease"):
        tag = str(rel.get("tag_name") or "").strip()
        if re.match(r"^desktop-v[0-9A-Za-z._-]+$", tag):
            print(tag)
            break
' <<EOF 2>/dev/null || true
$list_json
EOF
)"
			elif has_cmd node; then
				latest_tag="$(node -e '
  const fs = require("fs");
  for (const rel of (JSON.parse(fs.readFileSync(0, "utf8")) || [])) {
    if (rel && !rel.draft && !rel.prerelease) {
      const tag = String(rel.tag_name || "").trim();
      if (/^desktop-v[0-9A-Za-z._-]+$/.test(tag)) { console.log(tag); break; }
    }
  }
' <<EOF 2>/dev/null || true
$list_json
EOF
)"
			else
				latest_tag="$(printf '%s\n' "$list_json" | awk '
				  BEGIN { RS = "\\{"; FS = "\n" }
				  /"tag_name"[[:space:]]*:[[:space:]]*"desktop-v/ {
					if ($0 ~ /"prerelease"[[:space:]]*:[[:space:]]*true/) next
					if ($0 ~ /"draft"[[:space:]]*:[[:space:]]*true/) next
					s = $0
					sub(/.*"tag_name"[[:space:]]*:[[:space:]]*"/, "", s)
					sub(/".*/, "", s)
					if (s ~ /^desktop-v[0-9A-Za-z._-]+$/) { print s; exit }
				  }')"
			fi
		fi
		if ! printf '%s' "$latest_tag" | grep -Eq '^desktop-v[0-9A-Za-z._-]+$'; then
			return 1
		fi
		manifest_url="${GITHUB_BASE%/}/${RELEASE_REPO}/releases/download/${latest_tag}/update-${TARGET}.json"
	else
		manifest_url="${GITHUB_BASE%/}/${RELEASE_REPO}/releases/latest/download/update-${TARGET}.json"
	fi
	if [ "${UI_LANG:-zh}" = "zh" ]; then
		info "2/3 获取最新发行版清单 ($manifest_url)"
	else
		info "2/3 Fetching latest release manifest ($manifest_url)"
	fi
	manifest_json="$(fetch_text "$manifest_url" 2>/dev/null)" || return 1
	VERSION="$(parse_json_string "version" "$manifest_json")"
	ARCHIVE_URL="$(parse_json_string "url" "$manifest_json")"
	SIGNATURE="$(parse_json_string "signature" "$manifest_json")"
	EXPECTED_SIZE="$(parse_json_int "size" "$manifest_json")"
	if [ -z "$VERSION" ] || [ -z "$ARCHIVE_URL" ] || [ -z "$SIGNATURE" ]; then
		return 1
	fi
	validate_version_string "$VERSION"
	expected_archive_url="${GITHUB_BASE%/}/${RELEASE_REPO}/releases/download/desktop-v${VERSION}/${SLUG}-${VERSION}-${TARGET}.tar.gz"
	trusted_github_url="https://github.com/MokitaStark/reeve-releases/releases/download/desktop-v${VERSION}/${SLUG}-${VERSION}-${TARGET}.tar.gz"
	if [ "$ARCHIVE_URL" != "$expected_archive_url" ] && [ "$ARCHIVE_URL" != "$trusted_github_url" ]; then
		if [ "${UI_LANG:-zh}" = "zh" ]; then
			fail "更新清单中的安装包地址异常: ${ARCHIVE_URL}（期望 ${expected_archive_url}）"
		else
			fail "Unexpected archive URL in manifest: ${ARCHIVE_URL} (expected ${expected_archive_url})"
		fi
	fi
	if [ "$active_source" = "gitee" ]; then
		ARCHIVE_URL="$expected_archive_url"
	fi
	SOURCE="$active_source"
	if [ "${UI_LANG:-zh}" = "zh" ]; then
		ok "最新版本: v${VERSION}（源: ${active_source}）"
	else
		ok "Latest version: v${VERSION} (source: ${active_source})"
	fi
	return 0
}

resolve_latest_manifest() {
	normalized_source="$(printf '%s' "${SOURCE:-github}" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')"
	case "$normalized_source" in
	auto)
		if try_resolve_manifest_from_source "github"; then
			return 0
		fi
		if [ "${UI_LANG:-zh}" = "zh" ]; then
			warn "GitHub 更新源暂不可达，自动切换为 Gitee 镜像源重试..."
		else
			warn "GitHub release source is unreachable; falling back to Gitee mirror..."
		fi
		if try_resolve_manifest_from_source "gitee"; then
			return 0
		fi
		if [ "${UI_LANG:-zh}" = "zh" ]; then
			fail "无法从 GitHub 或 Gitee 获取 $TARGET 的更新清单，请检查网络连接"
		else
			fail "Failed to fetch update manifest for $TARGET from GitHub or Gitee; please check your network connection"
		fi
		;;
	"" | github)
		if ! try_resolve_manifest_from_source "github"; then
			if [ "${UI_LANG:-zh}" = "zh" ]; then
				fail "无法获取 $TARGET 的更新清单，请检查网络连接"
			else
				fail "Failed to fetch update manifest for $TARGET; please check your network connection"
			fi
		fi
		;;
	gitee)
		if ! try_resolve_manifest_from_source "gitee"; then
			if [ "${UI_LANG:-zh}" = "zh" ]; then
				fail "无法从 Gitee 镜像源获取 $TARGET 的更新清单，请检查网络连接或仓库公开状态"
			else
				fail "Failed to fetch update manifest for $TARGET from Gitee mirror; please check your network connection"
			fi
		fi
		;;
	*)
		if [ "${UI_LANG:-zh}" = "zh" ]; then
			fail "不支持的下载源: $SOURCE（可选值: auto, github, gitee）"
		else
			fail "Unsupported download source: $SOURCE (expected: auto, github, gitee)"
		fi
		;;
	esac
}

# Returns 0 if entry_path is a symlink pointing inside Reeve.app or a legacy `open -a '.../Reeve.app'` wrapper script.
# Never returns 0 for a standalone Reeve CLI binary installed via install-cli.sh / Homebrew.
is_desktop_owned_bin_entry() {
	entry_path="$1"
	if [ -L "$entry_path" ]; then
		link_target="$(readlink "$entry_path" 2>/dev/null || true)"
		case "$link_target" in
		*"/$BUNDLE" | *"/$BUNDLE/"* | "$BUNDLE" | "$BUNDLE/"*)
			return 0
			;;
		esac
		return 1
	fi
	if [ -f "$entry_path" ]; then
		file_sz="$(wc -c <"$entry_path" 2>/dev/null | tr -d '[:space:]' || echo 99999)"
		case "$file_sz" in
		"" | *[!0-9]*) return 1 ;;
		esac
		if [ "$file_sz" -le 4096 ] && grep -Eq "open -a .*Reeve\.app" "$entry_path" 2>/dev/null; then
			return 0
		fi
	fi
	return 1
}

uninstall_reeve() {
	detect_platform
	if [ -n "$INSTALL_DIR" ]; then
		validate_install_dir "$INSTALL_DIR"
	fi
	if [ "$OS" = "darwin" ]; then
		for dir in "${INSTALL_DIR:-}" "/Applications" "$HOME/Applications"; do
			if [ -n "$dir" ] && [ -d "$dir/$BUNDLE" ]; then
				rm -rf "$dir/$BUNDLE"
				ok "$(msg "已移除 $dir/$BUNDLE" "Removed $dir/$BUNDLE")"
			fi
		done
		cli_bin="$HOME/.local/bin/$SLUG"
		if is_desktop_owned_bin_entry "$cli_bin"; then
			rm -f "$cli_bin"
			ok "$(msg "已移除桌面随包命令软链 $cli_bin" "Removed desktop-managed command link $cli_bin")"
		elif [ -e "$cli_bin" ] || [ -L "$cli_bin" ]; then
			ok "$(msg "已保留用户独立安装的 CLI 二进制: $cli_bin" "Preserved standalone CLI binary: $cli_bin")"
		fi
		desktop_launcher="$HOME/.local/bin/${SLUG}-desktop"
		if is_desktop_owned_bin_entry "$desktop_launcher"; then
			rm -f "$desktop_launcher"
			ok "$(msg "已移除 $desktop_launcher" "Removed $desktop_launcher")"
		fi
		ok "$(msg "$APP_NAME 已卸载（个人配置与项目数据保留在 ~/Library/Application Support/Reeve）" "$APP_NAME uninstalled (user settings and project data preserved in ~/Library/Application Support/Reeve)")"
	else
		app_dir="${INSTALL_DIR:-$HOME/.local/$SLUG.app}"
		validate_install_dir "$app_dir"
		data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
		rm -rf "$app_dir"
		if [ -L "$HOME/.local/bin/$SLUG" ]; then
			link_target="$(readlink "$HOME/.local/bin/$SLUG" 2>/dev/null || true)"
			case "$link_target" in
			"$app_dir/"*) rm -f "$HOME/.local/bin/$SLUG" ;;
			esac
		fi
		rm -f "$HOME/.local/bin/${SLUG}-desktop" "$data_home/applications/$SLUG.desktop"
		ok "$(msg "$APP_NAME 已卸载（个人配置与项目数据保留在 ~/.config/Reeve）" "$APP_NAME uninstalled (user settings and project data preserved in ~/.config/Reeve)")"
	fi
}

install_macos() {
	dest_root="$INSTALL_DIR"
	if [ -z "$dest_root" ]; then
		if [ -w "/Applications" ]; then
			dest_root="/Applications"
		else
			dest_root="$HOME/Applications"
		fi
	fi
	validate_install_dir "$dest_root"
	mkdir -p "$dest_root"

	work_dir="$(mktemp -d)"
	staging_app="${dest_root}/.${BUNDLE}.staging.$$"
	backup_app="${dest_root}/.${BUNDLE}.backup.$$"
	trap 'rm -rf "$work_dir" "$staging_app"' EXIT INT TERM
	archive_file="$work_dir/${SLUG}-${VERSION}-${TARGET}.tar.gz"

	info "$(msg "3/3 下载并安装 $APP_NAME v${VERSION} -> ${dest_root}/${BUNDLE}" "3/3 Downloading and installing $APP_NAME v${VERSION} -> ${dest_root}/${BUNDLE}")"
	fetch_file "$ARCHIVE_URL" "$archive_file"

	if [ -n "$EXPECTED_SIZE" ]; then
		actual_size="$(wc -c <"$archive_file" | tr -d '[:space:]')"
		if [ "$actual_size" != "$EXPECTED_SIZE" ]; then
			fail "$(msg "安装包字节大小校验不匹配（期望 ${EXPECTED_SIZE}，实际 ${actual_size}）" "Archive byte size mismatch (expected ${EXPECTED_SIZE}, got ${actual_size})")"
		fi
		ok "$(msg "安装包字节长度校验通过 (${actual_size} 字节)" "Archive byte length verified (${actual_size} bytes)")"
	fi

	verify_archive_signature "$archive_file" "$SIGNATURE" "$UPDATE_PUBLIC_KEY"
	verify_tar_archive_safety "$archive_file" "$BUNDLE"

	tar -xzf "$archive_file" -C "$work_dir"
	verify_extracted_symlinks "$work_dir"
	if [ ! -d "$work_dir/$BUNDLE" ]; then
		fail "$(msg "归档中未找到 $BUNDLE" "Bundle $BUNDLE not found in archive")"
	fi

	xattr -dr com.apple.quarantine "$work_dir/$BUNDLE" 2>/dev/null || true

	target_app="${dest_root}/${BUNDLE}"
	rm -rf "$staging_app" "$backup_app"
	mv "$work_dir/$BUNDLE" "$staging_app"
	if [ -d "$target_app" ]; then
		mv "$target_app" "$backup_app"
	fi
	if mv "$staging_app" "$target_app"; then
		rm -rf "$backup_app"
	else
		if [ -d "$backup_app" ]; then
			mv "$backup_app" "$target_app" || true
		fi
		fail "$(msg "写入安装目录失败: $target_app" "Failed to move bundle into install directory: $target_app")"
	fi
	ok "$(msg "已安装应用至: $target_app" "Installed application bundle: $target_app")"

	# `reeve` belongs exclusively to the flagship CLI; link bundled reeve-cli when no standalone CLI exists,
	# and expose `reeve-desktop` to launch Reeve.app from the terminal.
	if mkdir -p "$HOME/.local/bin" 2>/dev/null; then
		bundled_cli="${target_app}/Contents/Resources/bin/reeve-cli"
		cli_bin="$HOME/.local/bin/$SLUG"
		if [ -f "$bundled_cli" ]; then
			chmod +x "$bundled_cli" 2>/dev/null || true
			if { [ ! -e "$cli_bin" ] && [ ! -L "$cli_bin" ]; } || is_desktop_owned_bin_entry "$cli_bin"; then
				ln -sf "$bundled_cli" "$cli_bin"
				ok "$(msg "已链接随包旗舰 CLI: ~/.local/bin/$SLUG -> $bundled_cli" "Linked bundled flagship CLI: ~/.local/bin/$SLUG -> $bundled_cli")"
			else
				ok "$(msg "检测到已有独立安装的 ~/.local/bin/$SLUG，已保留不变" "Detected existing standalone ~/.local/bin/$SLUG; left untouched")"
			fi
		fi

		desktop_launcher="$HOME/.local/bin/${SLUG}-desktop"
		if { [ ! -e "$desktop_launcher" ] && [ ! -L "$desktop_launcher" ]; } || is_desktop_owned_bin_entry "$desktop_launcher"; then
			cat >"$desktop_launcher" <<EOF
#!/bin/sh
exec open -a '$target_app' "\$@"
EOF
			chmod +x "$desktop_launcher"
			ok "$(msg "已创建桌面端启动命令: ~/.local/bin/${SLUG}-desktop" "Created desktop launcher command: ~/.local/bin/${SLUG}-desktop")"
		fi
	fi

	if is_zh; then
		printf '\n\033[1;32m🎉 %s v%s 安装完成，现在可以直接使用！\033[0m\n' "$APP_NAME" "$VERSION"
	else
		printf '\n\033[1;32m🎉 %s v%s installed successfully!\033[0m\n' "$APP_NAME" "$VERSION"
	fi
	if [ -z "$NO_OPEN" ]; then
		info "$(msg "正在启动 $APP_NAME..." "Launching $APP_NAME...")"
		open "$target_app" || true
	fi
}

install_linux() {
	app_dir="${INSTALL_DIR:-$HOME/.local/$SLUG.app}"
	validate_install_dir "$app_dir"
	bin_dir="$HOME/.local/bin"
	data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
	desktop_file="$data_home/applications/$SLUG.desktop"

	work_dir="$(mktemp -d)"
	staging_dir="${app_dir}.staging.$$"
	backup_dir="${app_dir}.backup.$$"
	trap 'rm -rf "$work_dir" "$staging_dir"' EXIT INT TERM
	archive_file="$work_dir/${SLUG}-${VERSION}-${TARGET}.tar.gz"

	info "$(msg "3/3 下载并安装 $APP_NAME v${VERSION} -> $app_dir" "3/3 Downloading and installing $APP_NAME v${VERSION} -> $app_dir")"
	fetch_file "$ARCHIVE_URL" "$archive_file"

	if [ -n "$EXPECTED_SIZE" ]; then
		actual_size="$(wc -c <"$archive_file" | tr -d '[:space:]')"
		if [ "$actual_size" != "$EXPECTED_SIZE" ]; then
			fail "$(msg "安装包字节大小校验不匹配（期望 ${EXPECTED_SIZE}，实际 ${actual_size}）" "Archive byte size mismatch (expected ${EXPECTED_SIZE}, got ${actual_size})")"
		fi
		ok "$(msg "安装包字节长度校验通过 (${actual_size} 字节)" "Archive byte length verified (${actual_size} bytes)")"
	fi

	verify_archive_signature "$archive_file" "$SIGNATURE" "$UPDATE_PUBLIC_KEY"
	verify_tar_archive_safety "$archive_file"

	mkdir -p "$staging_dir"
	tar -xzf "$archive_file" -C "$staging_dir"
	verify_extracted_symlinks "$staging_dir"
	chmod +x "$staging_dir/$SLUG" 2>/dev/null || true
	if [ -f "$staging_dir/resources/bin/reeve" ]; then
		chmod +x "$staging_dir/resources/bin/reeve" 2>/dev/null || true
	fi
	if [ -f "$staging_dir/resources/bin/reeve-cli" ]; then
		chmod +x "$staging_dir/resources/bin/reeve-cli" 2>/dev/null || true
	fi

	mkdir -p "$(dirname "$app_dir")" "$bin_dir" "$data_home/applications"
	rm -rf "$backup_dir"
	if [ -e "$app_dir" ]; then
		mv "$app_dir" "$backup_dir"
	fi
	if mv "$staging_dir" "$app_dir"; then
		rm -rf "$backup_dir"
	else
		if [ -e "$backup_dir" ]; then
			mv "$backup_dir" "$app_dir" || true
		fi
		fail "$(msg "写入安装目录失败: $app_dir" "Failed to move bundle into install directory: $app_dir")"
	fi
	ok "$(msg "已安装应用目录: $app_dir" "Installed application directory: $app_dir")"

	ln -sf "$app_dir/$SLUG" "$bin_dir/${SLUG}-desktop"
	if [ -f "$app_dir/resources/bin/reeve-cli" ]; then
		if [ ! -e "$bin_dir/$SLUG" ] && [ ! -L "$bin_dir/$SLUG" ]; then
			ln -sf "$app_dir/resources/bin/reeve-cli" "$bin_dir/$SLUG"
			ok "$(msg "已链接随包旗舰 CLI: $bin_dir/$SLUG" "Linked bundled flagship CLI: $bin_dir/$SLUG")"
		fi
	elif [ ! -e "$bin_dir/$SLUG" ] && [ ! -L "$bin_dir/$SLUG" ]; then
		ln -sf "$app_dir/$SLUG" "$bin_dir/$SLUG"
	fi
	ok "$(msg "已创建桌面端启动入口: $bin_dir/${SLUG}-desktop" "Created desktop launcher command: $bin_dir/${SLUG}-desktop")"

	icon_path="$app_dir/$SLUG.png"
	cat >"$desktop_file" <<EOF
[Desktop Entry]
Type=Application
Name=$APP_NAME
Comment=Native Multi-Agent Engineering & Personal Workbench
Comment[zh_CN]=原生多智能体工程与个人工作台
Exec="$app_dir/$SLUG" %U
Icon=$icon_path
Terminal=false
Categories=Development;IDE;Utility;
StartupWMClass=$SLUG
EOF
	ok "$(msg "已注册桌面应用菜单: $desktop_file" "Registered desktop entry: $desktop_file")"

	case ":${PATH:-}:" in
	*":$bin_dir:"*) ;;
	*) warn "$(msg "请将 $bin_dir 加入 PATH，或直接运行 $app_dir/$SLUG 启动" "Add $bin_dir to your PATH, or launch directly via $app_dir/$SLUG")" ;;
	esac

	if is_zh; then
		printf '\n\033[1;32m🎉 %s v%s 安装完成，可从桌面菜单或运行 `%s-desktop` 启动桌面端（`%s` 为旗舰 CLI）！\033[0m\n' "$APP_NAME" "$VERSION" "$SLUG" "$SLUG"
	else
		printf '\n\033[1;32m🎉 %s v%s installed! Launch the GUI from your desktop menu or `%s-desktop` (`%s` runs the flagship CLI).\033[0m\n' "$APP_NAME" "$VERSION" "$SLUG" "$SLUG"
	fi
}

while [ $# -gt 0 ]; do
	case "$1" in
	--source)
		[ $# -ge 2 ] || fail "$(msg '--source 缺少参数（可选值: auto, github, gitee）' '--source requires an argument (auto, github, or gitee)')"
		SOURCE="$2"
		shift
		;;
	--source=*)
		SOURCE="${1#--source=}"
		;;
	--install-deps)
		AUTO_INSTALL_DEPS=1
		;;
	--check-only)
		CHECK_ONLY=1
		;;
	--no-open)
		NO_OPEN=1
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

if [ "$UNINSTALL" = "1" ]; then
	uninstall_reeve
	exit 0
fi

detect_platform
check_environment

if [ "$CHECK_ONLY" = "1" ]; then
	info "$(msg '环境检测完成（--check-only 模式未执行安装）' 'Environment check complete (--check-only mode; skipping installation)')"
	exit 0
fi

resolve_latest_manifest
if [ "$OS" = "darwin" ]; then
	install_macos
else
	install_linux
fi
