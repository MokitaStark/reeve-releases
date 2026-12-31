#!/usr/bin/env bash
set -euo pipefail

# Reeve Station (Self-Hosted Personal Cloud Station) Official One-Line Installer
# Targets: Linux VPS / Cloud VMs / Home Servers (Ubuntu / Debian / RHEL / Alpine).

VERSION_LABEL="v0.1.064"
MODE="docker"
DOMAIN=""
PORT="23021"
HOME_DIR="/var/lib/reeve-station"
WORKSPACE_DIR="/srv/reeve-workspace"
NODE_NAME="Reeve Station"
STATION_IMAGE="${REEVE_STATION_IMAGE:-ghcr.io/mokitastark/reeve-station:latest}"
AIDE_DESKTOP_IMAGE="${REEVE_AIDE_COMPUTER_IMAGE:-ghcr.io/mokitastark/reeve-aide-desktop:latest}"
REEVE_BIN_PATH="${REEVE_BIN:-/usr/local/bin/reeve}"
SYSTEMD_UNIT_PATH="${REEVE_SYSTEMD_UNIT_PATH:-/etc/systemd/system/reeve-station.service}"
ENABLE_TLS="1"
ENABLE_AIDE_COMPUTERS="0"
ACTION="install"
EXPORT_PATH=""
CONFIRM_WIPE="0"
SKIP_SERVICE="0"
DRY_RUN="0"

RAW_UI_LANG="${REEVE_LANG:-${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}}"
case "$RAW_UI_LANG" in
  zh*|ZH*) UI_LANG="zh" ;;
  *) UI_LANG="en" ;;
esac

is_zh() {
  [[ "$UI_LANG" == "zh" ]]
}

msg() {
  if is_zh; then
    printf '%s' "$1"
  else
    printf '%s' "$2"
  fi
}

print_help() {
  if is_zh; then
    cat <<'EOF'
Reeve Station（个人云站）官方一键部署脚本

用法:
  install-station.sh [选项]

选项:
  --mode <docker|systemd>   部署模式：docker（默认，推荐）或 systemd（宿主机原生服务）
  --domain <域名>           公网访问域名（配置后自动启用 Caddy Let's Encrypt HTTPS）
  --port <端口>             服务监听端口（默认 23021）
  --home <目录>             云站数据与 SQLite 存储目录（默认 /var/lib/reeve-station）
  --workspace <目录>        云端隔离 Git 工作区根目录（默认 /srv/reeve-workspace）
  --name <名称>             云站节点显示名称（默认 "Reeve Station"）
  --image <镜像地址>        覆盖容器镜像（默认 ghcr.io/mokitastark/reeve-station:latest）
  --bin <路径>              systemd 模式下 reeve 二进制路径（默认 /usr/local/bin/reeve）
  --no-tls                  禁用 Caddy TLS 反代（适用于 Tailscale / 内网直连）
  --enable-aide-computers   同时初始化 Per-Aide 专属云电脑隔离目录并启用桌面边车编排
  --upgrade                 平滑升级现有 Reeve Station（保留数据、令牌与 Per-Aide 云电脑目录）
  --export <归档.tar.gz>    将云站数据库、工作区与 Per-Aide 目录打包导出（自动排除令牌与密钥）
  --decommission            停用云站 -> 全量导出校验 -> 彻底擦除数据与工作区（须配合 --export 与 --confirm-wipe）
  --confirm-wipe            确认不可逆擦除本地云站数据与工作区目录（配合 --decommission 使用）
  --skip-service            跳过 docker/systemctl 服务启停与探活（用于离线备份或沙箱自检）
  --dry-run                 仅校验参数、探测环境并打印部署/运维计划，不修改系统文件
  -h, --help                显示帮助信息

隐私承诺:
  云站仅托管个人空间云同步上下文（cloud_sync）与已授权的工作区，本机标记为 local_only
  的隐私记忆与纯本地项目在客户端即被拦截，绝不上云。
EOF
  else
    cat <<'EOF'
Reeve Station (Self-Hosted Personal Cloud Station) Official Installer

Usage:
  install-station.sh [options]

Options:
  --mode <docker|systemd>   Deployment mode: docker (default, recommended) or systemd (host service)
  --domain <DOMAIN>         Public domain name (enables automatic Caddy Let's Encrypt HTTPS)
  --port <PORT>             Service listen port (default: 23021)
  --home <DIR>              Station data & SQLite directory (default: /var/lib/reeve-station)
  --workspace <DIR>         Isolated Git workspace root directory (default: /srv/reeve-workspace)
  --name <NAME>             Station display name (default: "Reeve Station")
  --image <IMAGE>           Override container image (default: ghcr.io/mokitastark/reeve-station:latest)
  --bin <PATH>              Path to reeve binary in systemd mode (default: /usr/local/bin/reeve)
  --no-tls                  Disable Caddy TLS reverse proxy (for Tailscale / private LAN access)
  --enable-aide-computers   Initialize Per-Aide isolated cloud desktop directories and sidecar profile
  --upgrade                 Upgrade an existing Reeve Station in place (preserves data, tokens, and Aide desktops)
  --export <FILE.tar.gz>    Export Station database, workspaces, and Per-Aide data (excludes tokens & secrets)
  --decommission            Stop service -> export & verify backup -> wipe data & workspaces (requires --export and --confirm-wipe)
  --confirm-wipe            Confirm irreversible wipe of local Station data and workspace directories
  --skip-service            Skip docker/systemctl start/stop and health checks (for offline backup or CI tests)
  --dry-run                 Validate arguments, probe host, and print plan without modifying files
  -h, --help                Show this help message

Privacy Guarantee:
  Reeve Station hosts only cloud_sync personal context and explicitly authorized workspaces.
  Memories and projects marked local_only are blocked on the client before any sync leaves your device.
EOF
  fi
}

log_info() {
  printf '[Reeve Station] %s\n' "$*"
}

log_warn() {
  printf '[Reeve Station][%s] %s\n' "$(msg '提示' 'WARN')" "$*" >&2
}

die() {
  printf '[Reeve Station][%s] %s\n' "$(msg '错误' 'ERROR')" "$*" >&2
  exit 2
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode)
      [[ $# -ge 2 ]] || die "$(msg '--mode 缺少参数' '--mode requires an argument')"
      MODE="$2"
      shift 2
      ;;
    --domain)
      [[ $# -ge 2 ]] || die "$(msg '--domain 缺少参数' '--domain requires an argument')"
      DOMAIN="$2"
      shift 2
      ;;
    --port)
      [[ $# -ge 2 ]] || die "$(msg '--port 缺少参数' '--port requires an argument')"
      PORT="$2"
      shift 2
      ;;
    --home)
      [[ $# -ge 2 ]] || die "$(msg '--home 缺少参数' '--home requires an argument')"
      HOME_DIR="$2"
      shift 2
      ;;
    --workspace)
      [[ $# -ge 2 ]] || die "$(msg '--workspace 缺少参数' '--workspace requires an argument')"
      WORKSPACE_DIR="$2"
      shift 2
      ;;
    --name)
      [[ $# -ge 2 ]] || die "$(msg '--name 缺少参数' '--name requires an argument')"
      NODE_NAME="$2"
      shift 2
      ;;
    --image)
      [[ $# -ge 2 ]] || die "$(msg '--image 缺少参数' '--image requires an argument')"
      STATION_IMAGE="$2"
      shift 2
      ;;
    --bin)
      [[ $# -ge 2 ]] || die "$(msg '--bin 缺少参数' '--bin requires an argument')"
      REEVE_BIN_PATH="$2"
      shift 2
      ;;
    --no-tls)
      ENABLE_TLS="0"
      shift
      ;;
    --enable-aide-computers)
      ENABLE_AIDE_COMPUTERS="1"
      shift
      ;;
    --upgrade)
      ACTION="upgrade"
      shift
      ;;
    --export)
      [[ $# -ge 2 ]] || die "$(msg '--export 缺少输出归档路径参数' '--export requires an output archive path')"
      if [[ "$ACTION" == "install" ]]; then
        ACTION="export"
      fi
      EXPORT_PATH="$2"
      shift 2
      ;;
    --decommission)
      ACTION="decommission"
      shift
      ;;
    --confirm-wipe)
      CONFIRM_WIPE="1"
      shift
      ;;
    --skip-service)
      SKIP_SERVICE="1"
      shift
      ;;
    --dry-run)
      DRY_RUN="1"
      shift
      ;;
    -h|--help)
      print_help
      exit 0
      ;;
    *)
      die "$(msg "未知参数: $1（使用 --help 查看帮助）" "Unknown option: $1 (run with --help for usage)")"
      ;;
  esac
done

case "$MODE" in
  docker|systemd) ;;
  *) die "$(msg "--mode 仅支持 docker 或 systemd，当前值为: $MODE" "--mode must be docker or systemd, got: $MODE")" ;;
esac

if ! [[ "$PORT" =~ ^[0-9]+$ ]] || (( PORT < 1 || PORT > 65535 )); then
  die "$(msg "--port 必须为 1-65535 的整数，当前值为: $PORT" "--port must be an integer between 1 and 65535, got: $PORT")"
fi

if [[ -n "$DOMAIN" && "$DOMAIN" =~ [[:space:]] ]]; then
  die "$(msg "--domain 格式不合法（包含空白字符）: $DOMAIN" "Invalid --domain (contains whitespace): $DOMAIN")"
fi

PUBLIC_URL=""
if [[ -n "$DOMAIN" ]]; then
  if [[ "$ENABLE_TLS" == "1" ]]; then
    PUBLIC_URL="https://${DOMAIN}"
  else
    PUBLIC_URL="http://${DOMAIN}:${PORT}"
  fi
fi

detect_os_info() {
  local os_name="unknown"
  if [[ -f /etc/os-release ]]; then
    # shellcheck disable=SC1091
    source /etc/os-release
    os_name="${PRETTY_NAME:-${NAME:-linux}}"
  else
    os_name="$(uname -s 2>/dev/null || echo linux)"
  fi
  printf '%s' "$os_name"
}

detect_sandbox_status() {
  if command -v bwrap >/dev/null 2>&1; then
    msg 'ready (bubblewrap 已就绪)' 'ready (bubblewrap available)'
  elif [[ "$(uname -s 2>/dev/null || echo '')" == "Linux" ]]; then
    msg 'degraded (未检测到 bwrap，容器/Linux 下建议安装 bubblewrap 以启用强 OS 沙箱)' 'degraded (bwrap not found; install bubblewrap on Linux/containers for strong OS sandboxing)'
  else
    printf 'host-native (%s)' "$(uname -s 2>/dev/null || echo unknown)"
  fi
}

generate_hex_bytes() {
  local nbytes="${1:-24}"
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -hex "$nbytes" | tr -d ' \n'
  elif command -v python3 >/dev/null 2>&1; then
    python3 -c "import secrets; print(secrets.token_hex(${nbytes}), end='')"
  elif [[ -r /dev/urandom ]] && command -v od >/dev/null 2>&1; then
    od -An -N"${nbytes}" -tx1 /dev/urandom | tr -d ' \n'
  else
    die "$(msg '无法生成高熵安全凭据：请安装 openssl 或 python3' 'Cannot generate high-entropy credentials: install openssl or python3')"
  fi
}

generate_token() {
  printf 'rvn_%s' "$(generate_hex_bytes 24)"
}

generate_desktop_secret() {
  printf 'rvd_%s' "$(generate_hex_bytes 32)"
}

read_existing_env_value() {
  local key="$1"
  shift
  local file line val
  for file in "$@"; do
    [[ -f "$file" ]] || continue
    while IFS= read -r line || [[ -n "$line" ]]; do
      case "$line" in
        "${key}="*)
          val="${line#"${key}="}"
          val="${val%$'\r'}"
          if [[ -n "$val" ]]; then
            printf '%s' "$val"
            return 0
          fi
          ;;
      esac
    done < "$file"
  done
  return 1
}

resolve_or_create_desktop_secret() {
  local secret="${REEVE_DESKTOP_SECRET:-}"
  if [[ -z "$secret" ]]; then
    secret="$(read_existing_env_value "REEVE_DESKTOP_SECRET" "${HOME_DIR}/station.env" "${HOME_DIR}/.env" || true)"
  fi
  if [[ -z "$secret" ]]; then
    secret="$(generate_desktop_secret)"
  fi
  printf '%s' "$secret"
}

write_station_compose_file() {
  local out_file="$1"
  local desktop_secret="$2"
  if [[ -n "$TEMPLATE_DIR" && -f "${TEMPLATE_DIR}/docker-compose.yml" ]] && grep -q "REEVE_DESKTOP_SECRET" "${TEMPLATE_DIR}/docker-compose.yml"; then
    cp "${TEMPLATE_DIR}/docker-compose.yml" "$out_file"
  else
    cat > "$out_file" <<'EOF'
# Reeve Station Container Orchestration (7x24h Aide daemon, Per-Aide isolated cloud desktop & optional Caddy TLS)
services:
  reeve-station:
    image: ${REEVE_STATION_IMAGE:-ghcr.io/mokitastark/reeve-station:latest}
    container_name: reeve-station
    restart: unless-stopped
    environment:
      REEVE_HOME: /data
      REEVE_WORKSPACE: /workspace
      REEVE_PORT: ${REEVE_PORT:-23021}
      REEVE_NODE_NAME: ${REEVE_NODE_NAME:-Reeve Station}
      REEVE_PUBLIC_URL: ${REEVE_PUBLIC_URL:-}
      REEVE_AIDE_7X24: "1"
      REEVE_AIDE_COMPUTERS_DIR: /data/aide-computers
      REEVE_AIDE_COMPUTER_IMAGE: ${REEVE_AIDE_COMPUTER_IMAGE:-ghcr.io/mokitastark/reeve-aide-desktop:latest}
      REEVE_AIDE_COMPUTER_IDLE_SLEEP_MINUTES: ${REEVE_AIDE_COMPUTER_IDLE_SLEEP_MINUTES:-0}
      REEVE_DESKTOP_SECRET: ${REEVE_DESKTOP_SECRET}
      REEVE_CHROME_UID: ${REEVE_CHROME_UID:-1001}
      REEVE_CHROME_GID: ${REEVE_CHROME_GID:-1001}
    env_file:
      - path: ./station.env
        required: false
    ports:
      - "${REEVE_BIND_HOST:-127.0.0.1}:${REEVE_PORT:-23021}:${REEVE_PORT:-23021}"
    volumes:
      - ${REEVE_HOME_DIR:-./data}:/data
      - ${REEVE_WORKSPACE_DIR:-./workspace}:/workspace
    healthcheck:
      test: ["CMD-SHELL", "wget -qO- http://127.0.0.1:${REEVE_PORT:-23021}/api/health >/dev/null 2>&1 || curl -sf http://127.0.0.1:${REEVE_PORT:-23021}/api/health >/dev/null 2>&1"]
      interval: 15s
      timeout: 5s
      retries: 5
      start_period: 15s
    security_opt:
      - no-new-privileges:true
    networks:
      - reeve-net

  aide-desktop-template:
    image: ${REEVE_AIDE_COMPUTER_IMAGE:-ghcr.io/mokitastark/reeve-aide-desktop:latest}
    profiles: ["aide-desktop"]
    restart: unless-stopped
    environment:
      REEVE_AIDE_COMPUTERS_ROOT: /aide-computers
      REEVE_DESKTOP_SECRET: ${REEVE_DESKTOP_SECRET}
      REEVE_CHROME_UID: ${REEVE_CHROME_UID:-1001}
      REEVE_CHROME_GID: ${REEVE_CHROME_GID:-1001}
    volumes:
      - ${REEVE_HOME_DIR:-./data}/aide-computers:/aide-computers
    security_opt:
      - no-new-privileges:true
    networks:
      - reeve-net

  caddy:
    image: caddy:2-alpine
    container_name: reeve-station-tls
    profiles: ["tls"]
    restart: unless-stopped
    depends_on:
      reeve-station:
        condition: service_healthy
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile:ro
      - caddy_data:/data
      - caddy_config:/config
    networks:
      - reeve-net

volumes:
  caddy_data:
  caddy_config:

networks:
  reeve-net:
    driver: bridge
EOF
  fi
  chmod 600 "$out_file"
  _ = "$desktop_secret" 2>/dev/null || true
}

write_station_caddyfile() {
  local out_file="$1"
  local domain_val="$2"
  local port_val="$3"
  if [[ -n "$TEMPLATE_DIR" && -f "${TEMPLATE_DIR}/Caddyfile.template" ]]; then
    sed -e "s|\${REEVE_DOMAIN}|${domain_val}|g" -e "s|\${REEVE_PORT}|${port_val}|g" \
      "${TEMPLATE_DIR}/Caddyfile.template" > "$out_file"
  else
    cat > "$out_file" <<EOF
# Reeve Station Official TLS Reverse Proxy (Caddy 2)
${domain_val} {
    encode gzip zstd

    reverse_proxy reeve-station:${port_val} {
        flush_interval -1
        header_up X-Real-IP {remote_host}
        header_up X-Forwarded-Proto {scheme}
    }

    header {
        Strict-Transport-Security "max-age=31536000; includeSubDomains"
        X-Content-Type-Options "nosniff"
        Referrer-Policy "no-referrer"
    }
}
EOF
  fi
}

write_station_systemd_unit() {
  local out_file="$1"
  mkdir -p "$(dirname "$out_file")"
  if [[ -n "$TEMPLATE_DIR" && -f "${TEMPLATE_DIR}/reeve-station.service.template" ]]; then
    sed \
      -e "s|\${REEVE_HOME}|${HOME_DIR}|g" \
      -e "s|\${REEVE_WORKSPACE}|${WORKSPACE_DIR}|g" \
      -e "s|\${REEVE_PORT}|${PORT}|g" \
      -e "s|\${REEVE_NODE_NAME}|${NODE_NAME}|g" \
      -e "s|\${REEVE_BIN}|${REEVE_BIN_PATH}|g" \
      "${TEMPLATE_DIR}/reeve-station.service.template" > "$out_file"
  else
    cat > "$out_file" <<EOF
# Reeve Station Systemd Service (supports Aide 7x24h headless daemon)
[Unit]
Description=Reeve Station Personal Cloud & Aide 7x24h Daemon (${NODE_NAME})
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
WorkingDirectory=${HOME_DIR}
Environment=REEVE_HOME=${HOME_DIR}
Environment=REEVE_WORKSPACE=${WORKSPACE_DIR}
Environment=REEVE_PORT=${PORT}
Environment=REEVE_NODE_NAME=${NODE_NAME}
Environment=REEVE_AIDE_7X24=1
EnvironmentFile=-${HOME_DIR}/station.env
ExecStart=${REEVE_BIN_PATH} node up --foreground --home ${HOME_DIR}
Restart=always
RestartSec=5
TimeoutStopSec=30
UMask=0077
NoNewPrivileges=true
LimitNOFILE=65535

[Install]
WantedBy=multi-user.target
EOF
  fi
}

BASH_SRC="${BASH_SOURCE[0]:-}"
SCRIPT_DIR=""
REPO_ROOT=""
TEMPLATE_DIR=""
if [[ -n "$BASH_SRC" && -f "$BASH_SRC" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "$BASH_SRC")" && pwd)"
  REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
  if [[ -d "${REPO_ROOT}/deploy/station" ]]; then
    TEMPLATE_DIR="${REPO_ROOT}/deploy/station"
  fi
fi

OS_INFO="$(detect_os_info)"
SANDBOX_INFO="$(detect_sandbox_status)"

log_info "$(msg "目标环境: ${OS_INFO}" "Target OS: ${OS_INFO}")"
log_info "$(msg "沙箱状态: ${SANDBOX_INFO}" "Sandbox status: ${SANDBOX_INFO}")"
log_info "$(msg "部署模式: ${MODE} | 云站名称: ${NODE_NAME} | 监听端口: ${PORT}" "Mode: ${MODE} | Station name: ${NODE_NAME} | Port: ${PORT}")"
log_info "$(msg "数据目录: ${HOME_DIR} (权限 0700) | 工作区: ${WORKSPACE_DIR}" "Data dir: ${HOME_DIR} (mode 0700) | Workspace: ${WORKSPACE_DIR}")"
if [[ "$ENABLE_AIDE_COMPUTERS" == "1" ]]; then
  log_info "$(msg "Per-Aide 云电脑: 已启用 (${HOME_DIR}/aide-computers/<roleId>, 镜像 ${AIDE_DESKTOP_IMAGE}, 浏览器 UID=${REEVE_CHROME_UID:-1001})" "Per-Aide cloud desktops: enabled (${HOME_DIR}/aide-computers/<roleId>, image ${AIDE_DESKTOP_IMAGE}, browser UID=${REEVE_CHROME_UID:-1001})")"
fi
if [[ -n "$PUBLIC_URL" ]]; then
  log_info "$(msg "公网地址: ${PUBLIC_URL} (TLS=${ENABLE_TLS})" "Public URL: ${PUBLIC_URL} (TLS=${ENABLE_TLS})")"
else
  log_info "$(msg "接入方式: 内网/Tailscale 直连 (端口 ${PORT})" "Access: Private LAN / Tailscale direct (port ${PORT})")"
fi

export_station_bundle() {
  local out_path="$1"
  [[ -n "$out_path" ]] || die "$(msg '导出归档路径不能为空' 'Export archive path cannot be empty')"
  local out_dir
  out_dir="$(dirname "$out_path")"
  mkdir -p "$out_dir"
  local tmp_stage
  tmp_stage="$(mktemp -d)"
  mkdir -p "${tmp_stage}/data" "${tmp_stage}/workspace"
  if [[ -d "$HOME_DIR" ]]; then
    tar -cf - \
      --exclude='node.token' \
      --exclude='station.env' \
      --exclude='.env' \
      --exclude='desktop.secret' \
      --exclude='credentials.key' \
      --exclude='runtime.token' \
      --exclude='secrets' \
      -C "$HOME_DIR" . | tar -xf - -C "${tmp_stage}/data"
  fi
  if [[ -d "$WORKSPACE_DIR" ]]; then
    tar -cf - -C "$WORKSPACE_DIR" . | tar -xf - -C "${tmp_stage}/workspace"
  fi
  tar -czf "$out_path" -C "$tmp_stage" data workspace
  rm -rf "$tmp_stage"
  chmod 600 "$out_path"
  tar -tzf "$out_path" >/dev/null 2>&1 || die "$(msg "导出归档完整性校验失败: $out_path" "Export archive integrity check failed: $out_path")"
  log_info "$(msg "已完成全量数据导出并通过完整性校验: ${out_path} (权限 0600，已排除令牌与密钥)" "Exported station bundle and verified integrity: ${out_path} (mode 0600, tokens and secrets excluded)")"
}

stop_station_service() {
  if [[ "$SKIP_SERVICE" == "1" ]]; then
    log_info "$(msg '已按 --skip-service 跳过服务停用步骤' 'Skipped service stop (--skip-service)')"
    return 0
  fi
  if [[ "$MODE" == "docker" ]]; then
    if [[ -f "${HOME_DIR}/docker-compose.yml" ]] && command -v docker >/dev/null 2>&1; then
      docker compose --project-directory "$HOME_DIR" -f "${HOME_DIR}/docker-compose.yml" down --remove-orphans || true
    fi
  elif [[ "$MODE" == "systemd" ]]; then
    if command -v systemctl >/dev/null 2>&1; then
      systemctl disable --now reeve-station.service || true
    fi
  fi
}

wait_for_station_health() {
  local attempts="${1:-20}"
  local health_url="http://127.0.0.1:${PORT}/api/health"
  local ready="0"
  for _ in $(seq 1 "$attempts"); do
    if curl -sf "$health_url" >/dev/null 2>&1; then
      ready="1"
      break
    fi
    sleep 1
  done
  [[ "$ready" == "1" ]] || die "$(msg "Reeve Station 健康检查失败: ${health_url}" "Reeve Station health check failed: ${health_url}")"
  log_info "$(msg 'Reeve Station /api/health 已就绪' 'Reeve Station /api/health is ready')"
}

wipe_station_directories() {
  [[ -n "$HOME_DIR" && "$HOME_DIR" != "/" && -n "$WORKSPACE_DIR" && "$WORKSPACE_DIR" != "/" ]] || die "$(msg '安全保护：拒绝擦除根路径' 'Safety guard: refusing to wipe root directory')"
  rm -rf "$HOME_DIR" "$WORKSPACE_DIR"
  log_info "$(msg "已彻底擦除云站数据与工作区目录: ${HOME_DIR} , ${WORKSPACE_DIR}" "Completely wiped station data and workspace directories: ${HOME_DIR}, ${WORKSPACE_DIR}")"
}

if [[ "$ACTION" == "decommission" ]]; then
  [[ -n "$EXPORT_PATH" ]] || die "$(msg '--decommission 必须同时指定 --export <输出.tar.gz路径> 先行保留迁移备份' '--decommission requires --export <output.tar.gz> to preserve a migration backup first')"
  [[ "$CONFIRM_WIPE" == "1" ]] || die "$(msg '--decommission 涉及不可逆擦除，请显式追加 --confirm-wipe 后重试' '--decommission performs an irreversible wipe; pass --confirm-wipe explicitly to confirm')"
fi

if [[ "$DRY_RUN" == "1" ]]; then
  log_info "$(msg "--- DRY-RUN 预演计划（动作: ${ACTION}，未对宿主机做任何写入） ---" "--- DRY-RUN Plan (action: ${ACTION}, no files modified) ---")"
  case "$ACTION" in
    upgrade)
      if is_zh; then
        cat <<EOF
1. 保留现有 ${HOME_DIR}/node.token、station.env、REEVE_DESKTOP_SECRET、reeve.sqlite 与 ${HOME_DIR}/aide-computers
2. 平滑升级运行时:
   $(if [[ "$MODE" == "docker" ]]; then echo "更新 docker-compose.yml 并执行 docker compose pull && docker compose up -d --remove-orphans"; else echo "systemctl restart reeve-station.service"; fi)
3. 探测 http://127.0.0.1:${PORT}/api/health 返回 status=ready
EOF
      else
        cat <<EOF
1. Preserve existing ${HOME_DIR}/node.token, station.env, REEVE_DESKTOP_SECRET, reeve.sqlite, and ${HOME_DIR}/aide-computers
2. Upgrade runtime in place:
   $(if [[ "$MODE" == "docker" ]]; then echo "Refresh docker-compose.yml and run docker compose pull && docker compose up -d --remove-orphans"; else echo "systemctl restart reeve-station.service"; fi)
3. Verify http://127.0.0.1:${PORT}/api/health returns status=ready
EOF
      fi
      ;;
    export)
      if is_zh; then
        cat <<EOF
1. 导出 ${HOME_DIR} 与 ${WORKSPACE_DIR} 至 ${EXPORT_PATH} (chmod 0600，排除 node.token / station.env / .env / credentials.key / runtime.token / secrets)
2. 使用 tar -tzf 校验归档可读性
EOF
      else
        cat <<EOF
1. Export ${HOME_DIR} and ${WORKSPACE_DIR} to ${EXPORT_PATH} (chmod 0600, excluding node.token / station.env / .env / credentials.key / runtime.token / secrets)
2. Verify archive integrity via tar -tzf
EOF
      fi
      ;;
    decommission)
      if is_zh; then
        cat <<EOF
1. 停用 Reeve Station 服务 (${MODE})
2. 导出全量 SQLite、工作区与 Per-Aide 云电脑快照至 ${EXPORT_PATH} (chmod 0600) 并通过 tar -tzf 校验
3. 校验成功后彻底擦除 ${HOME_DIR} 与 ${WORKSPACE_DIR}
EOF
      else
        cat <<EOF
1. Stop Reeve Station service (${MODE})
2. Export SQLite, workspaces, and Per-Aide snapshots to ${EXPORT_PATH} (chmod 0600) and verify via tar -tzf
3. Wipe ${HOME_DIR} and ${WORKSPACE_DIR} after backup verification succeeds
EOF
      fi
      ;;
    *)
      if is_zh; then
        cat <<EOF
1. 初始化安全目录与权限:
   mkdir -p "${HOME_DIR}" "${WORKSPACE_DIR}" "${HOME_DIR}/aide-computers"
   chmod 700 "${HOME_DIR}" "${HOME_DIR}/aide-computers"
   生成高熵节点访问令牌 (${HOME_DIR}/node.token, chmod 600) 与云电脑边车鉴权密钥 REEVE_DESKTOP_SECRET
   启用 7x24h 无头 Aide 与每日简报调度: REEVE_AIDE_7X24=1
   $(if [[ "$ENABLE_AIDE_COMPUTERS" == "1" ]]; then echo "启用 Per-Aide 专属云电脑容器隔离目录: REEVE_AIDE_COMPUTERS_DIR=/data/aide-computers"; fi)
2. 写入运行配置:
   ${HOME_DIR}/station.env (chmod 600)
   $(if [[ "$MODE" == "docker" ]]; then echo "${HOME_DIR}/.env + ${HOME_DIR}/docker-compose.yml (+ 可选 ${HOME_DIR}/Caddyfile)"; else echo "${SYSTEMD_UNIT_PATH}"; fi)
3. 启动并健康检查:
   探测 http://127.0.0.1:${PORT}/api/health 返回 status=ready
4. 客户端零配置接入指引:
   - 桌面端 / 移动端: 设置 -> Reeve Station 个人云站 -> 输入节点地址 $(if [[ -n "$PUBLIC_URL" ]]; then echo "$PUBLIC_URL"; else echo "http://<服务器IP或Tailscale域名>:${PORT}"; fi) 与配对令牌
   - CLI 一键配对: reeve node pair --name "${NODE_NAME}" --url $(if [[ -n "$PUBLIC_URL" ]]; then echo "$PUBLIC_URL"; else echo "http://<服务器IP>:${PORT}"; fi) --token <见 ${HOME_DIR}/node.token>
EOF
      else
        cat <<EOF
1. Initialize secure directories & credentials:
   mkdir -p "${HOME_DIR}" "${WORKSPACE_DIR}" "${HOME_DIR}/aide-computers"
   chmod 700 "${HOME_DIR}" "${HOME_DIR}/aide-computers"
   Generate high-entropy node token (${HOME_DIR}/node.token, chmod 600) and sidecar secret REEVE_DESKTOP_SECRET
   Enable 7x24h headless Aide & daily briefing scheduler: REEVE_AIDE_7X24=1
   $(if [[ "$ENABLE_AIDE_COMPUTERS" == "1" ]]; then echo "Enable Per-Aide isolated cloud desktop root: REEVE_AIDE_COMPUTERS_DIR=/data/aide-computers"; fi)
2. Write runtime configuration:
   ${HOME_DIR}/station.env (chmod 600)
   $(if [[ "$MODE" == "docker" ]]; then echo "${HOME_DIR}/.env + ${HOME_DIR}/docker-compose.yml (+ optional ${HOME_DIR}/Caddyfile)"; else echo "${SYSTEMD_UNIT_PATH}"; fi)
3. Start service & verify health:
   Probe http://127.0.0.1:${PORT}/api/health -> status=ready
4. Client pairing:
   - Desktop / Mobile: Settings -> Reeve Station -> enter $(if [[ -n "$PUBLIC_URL" ]]; then echo "$PUBLIC_URL"; else echo "http://<SERVER_IP_OR_TAILSCALE>:${PORT}"; fi) and node token
   - CLI pairing: reeve node pair --name "${NODE_NAME}" --url $(if [[ -n "$PUBLIC_URL" ]]; then echo "$PUBLIC_URL"; else echo "http://<SERVER_IP>:${PORT}"; fi) --token <from ${HOME_DIR}/node.token>
EOF
      fi
      ;;
  esac
  log_info "$(msg 'DRY-RUN 完成。' 'DRY-RUN complete.')"
  exit 0
fi

case "$ACTION" in
  export)
    export_station_bundle "$EXPORT_PATH"
    exit 0
    ;;
  decommission)
    stop_station_service
    export_station_bundle "$EXPORT_PATH"
    wipe_station_directories
    exit 0
    ;;
  upgrade)
    [[ -d "$HOME_DIR" ]] || die "$(msg "未检测到现有云站数据目录: ${HOME_DIR}" "Existing station data directory not found: ${HOME_DIR}")"
    TOKEN_FILE="${HOME_DIR}/node.token"
    [[ -s "$TOKEN_FILE" ]] || die "$(msg "缺少现有节点令牌: ${TOKEN_FILE}，为避免升级后设备全部失去授权，已停止操作" "Missing existing node token: ${TOKEN_FILE}; aborting upgrade to protect paired devices")"
    EXISTING_TOKEN="$(tr -d '[:space:]' < "$TOKEN_FILE")"
    [[ "$EXISTING_TOKEN" =~ ^rvn_[A-Za-z0-9_-]{16,}$ ]] || die "$(msg '现有节点令牌格式异常，已停止升级以保护设备授权' 'Existing node token format is invalid; aborting upgrade to protect paired devices')"
    if [[ "$SKIP_SERVICE" != "1" ]]; then
      DESKTOP_SECRET="$(resolve_or_create_desktop_secret)"
      if [[ -f "${HOME_DIR}/station.env" ]] && ! grep -q '^REEVE_DESKTOP_SECRET=' "${HOME_DIR}/station.env"; then
        printf 'REEVE_DESKTOP_SECRET=%s\n' "$DESKTOP_SECRET" >> "${HOME_DIR}/station.env"
        chmod 600 "${HOME_DIR}/station.env"
      fi
      if [[ "$MODE" == "docker" ]]; then
        [[ -f "${HOME_DIR}/docker-compose.yml" ]] || die "$(msg "缺少 ${HOME_DIR}/docker-compose.yml" "Missing ${HOME_DIR}/docker-compose.yml")"
        if [[ -f "${HOME_DIR}/.env" ]] && ! grep -q '^REEVE_DESKTOP_SECRET=' "${HOME_DIR}/.env"; then
          printf 'REEVE_DESKTOP_SECRET=%s\n' "$DESKTOP_SECRET" >> "${HOME_DIR}/.env"
          chmod 600 "${HOME_DIR}/.env"
        fi
        write_station_compose_file "${HOME_DIR}/docker-compose.yml" "$DESKTOP_SECRET"
        COMPOSE_ARGS=(--project-directory "$HOME_DIR" -f "${HOME_DIR}/docker-compose.yml")
        [[ ! -f "${HOME_DIR}/Caddyfile" ]] || COMPOSE_ARGS+=(--profile tls)
        [[ "$ENABLE_AIDE_COMPUTERS" != "1" ]] || COMPOSE_ARGS+=(--profile aide-desktop)
        docker compose "${COMPOSE_ARGS[@]}" pull
        docker compose "${COMPOSE_ARGS[@]}" up -d --remove-orphans
      else
        systemctl restart reeve-station.service
      fi
      wait_for_station_health 30
    fi
    [[ "$(tr -d '[:space:]' < "$TOKEN_FILE")" == "$EXISTING_TOKEN" ]] || die "$(msg '升级后节点令牌发生变化，已拒绝报告成功' 'Node token changed unexpectedly after upgrade')"
    log_info "$(msg 'Reeve Station 平滑升级完成（令牌、数据库与 Per-Aide 目录已完整保留）' 'Reeve Station upgraded successfully (node token, database, and Per-Aide directories preserved)')"
    exit 0
    ;;
esac

if [[ "$SKIP_SERVICE" != "1" ]]; then
  if [[ "$MODE" == "docker" ]]; then
    command -v docker >/dev/null 2>&1 || die "$(msg '未检测到 docker，请先安装 Docker Engine（curl -fsSL https://get.docker.com | sh）' 'docker was not found; install Docker Engine first (curl -fsSL https://get.docker.com | sh)')"
    docker compose version >/dev/null 2>&1 || die "$(msg '未检测到 docker compose 插件' 'docker compose plugin was not found')"
  elif [[ "$MODE" == "systemd" ]]; then
    command -v systemctl >/dev/null 2>&1 || die "$(msg 'systemd 模式需要 systemctl' 'systemd mode requires systemctl')"
    [[ -x "$REEVE_BIN_PATH" ]] || die "$(msg "未找到可执行 reeve 二进制: ${REEVE_BIN_PATH}（请先安装 CLI 或指定 --bin）" "Executable reeve binary not found at ${REEVE_BIN_PATH} (install Reeve CLI first or pass --bin)")"
  fi
fi

umask 077
mkdir -p "$HOME_DIR" "$WORKSPACE_DIR" "${HOME_DIR}/aide-computers"
chmod 700 "$HOME_DIR" "${HOME_DIR}/aide-computers"

TOKEN_FILE="${HOME_DIR}/node.token"
if [[ -f "$TOKEN_FILE" && -s "$TOKEN_FILE" ]]; then
  NODE_TOKEN="$(tr -d '[:space:]' < "$TOKEN_FILE")"
  log_info "$(msg "检测到既有节点令牌，沿用 ${TOKEN_FILE}" "Reusing existing node token at ${TOKEN_FILE}")"
else
  NODE_TOKEN="$(generate_token)"
  printf '%s\n' "$NODE_TOKEN" > "$TOKEN_FILE"
  chmod 600 "$TOKEN_FILE"
  log_info "$(msg "已生成高熵节点访问令牌并写入 ${TOKEN_FILE} (0600)" "Generated high-entropy node token at ${TOKEN_FILE} (0600)")"
fi

DESKTOP_SECRET="$(resolve_or_create_desktop_secret)"

ENV_HOME_VALUE="${HOME_DIR}"
ENV_WORKSPACE_VALUE="${WORKSPACE_DIR}"
ENV_AIDE_COMPUTERS_VALUE="${HOME_DIR}/aide-computers"
if [[ "$MODE" == "docker" ]]; then
  ENV_HOME_VALUE="/data"
  ENV_WORKSPACE_VALUE="/workspace"
  ENV_AIDE_COMPUTERS_VALUE="/data/aide-computers"
fi

cat > "${HOME_DIR}/station.env" <<EOF
REEVE_HOME=${ENV_HOME_VALUE}
REEVE_WORKSPACE=${ENV_WORKSPACE_VALUE}
REEVE_PORT=${PORT}
REEVE_NODE_NAME=${NODE_NAME}
REEVE_NODE_TOKEN=${NODE_TOKEN}
REEVE_PUBLIC_URL=${PUBLIC_URL}
REEVE_AIDE_7X24=1
REEVE_AIDE_COMPUTERS_DIR=${ENV_AIDE_COMPUTERS_VALUE}
REEVE_AIDE_COMPUTER_IMAGE=${AIDE_DESKTOP_IMAGE}
REEVE_DESKTOP_SECRET=${DESKTOP_SECRET}
REEVE_CHROME_UID=${REEVE_CHROME_UID:-1001}
REEVE_CHROME_GID=${REEVE_CHROME_GID:-1001}
REEVE_STATION_IMAGE=${STATION_IMAGE}
EOF
chmod 600 "${HOME_DIR}/station.env"

if [[ "$MODE" == "docker" ]]; then
  write_station_compose_file "${HOME_DIR}/docker-compose.yml" "$DESKTOP_SECRET"
  COMPOSE_ARGS=(--project-directory "$HOME_DIR" -f "${HOME_DIR}/docker-compose.yml")
  if [[ -n "$DOMAIN" && "$ENABLE_TLS" == "1" ]]; then
    write_station_caddyfile "${HOME_DIR}/Caddyfile" "$DOMAIN" "$PORT"
    BIND_HOST="127.0.0.1"
    COMPOSE_ARGS+=(--profile tls)
  else
    BIND_HOST="0.0.0.0"
  fi
  if [[ "$ENABLE_AIDE_COMPUTERS" == "1" ]]; then
    COMPOSE_ARGS+=(--profile aide-desktop)
  fi
  cat > "${HOME_DIR}/.env" <<EOF
REEVE_HOME_DIR=${HOME_DIR}
REEVE_WORKSPACE_DIR=${WORKSPACE_DIR}
REEVE_PORT=${PORT}
REEVE_NODE_NAME=${NODE_NAME}
REEVE_PUBLIC_URL=${PUBLIC_URL}
REEVE_BIND_HOST=${BIND_HOST}
REEVE_STATION_IMAGE=${STATION_IMAGE}
REEVE_AIDE_COMPUTER_IMAGE=${AIDE_DESKTOP_IMAGE}
REEVE_DESKTOP_SECRET=${DESKTOP_SECRET}
REEVE_CHROME_UID=${REEVE_CHROME_UID:-1001}
REEVE_CHROME_GID=${REEVE_CHROME_GID:-1001}
EOF
  chmod 600 "${HOME_DIR}/.env"

  if [[ "$SKIP_SERVICE" != "1" ]]; then
    log_info "$(msg '拉起 Reeve Station 容器...' 'Starting Reeve Station containers...')"
    docker compose "${COMPOSE_ARGS[@]}" up -d
  fi
else
  if [[ "$SKIP_SERVICE" != "1" && ! -f "${HOME_DIR}/node.json" ]]; then
    LISTEN_HOST="0.0.0.0"
    if [[ -n "$DOMAIN" && "$ENABLE_TLS" == "1" ]]; then
      LISTEN_HOST="127.0.0.1"
    fi
    init_args=(node init --home "$HOME_DIR" --name "$NODE_NAME" --listen "$LISTEN_HOST" --port "$PORT" --workspace "$WORKSPACE_DIR")
    if [[ -n "$PUBLIC_URL" ]]; then
      init_args+=(--public-url "$PUBLIC_URL")
    fi
    "$REEVE_BIN_PATH" "${init_args[@]}"
  fi
  write_station_systemd_unit "$SYSTEMD_UNIT_PATH"
  if [[ "$SKIP_SERVICE" != "1" ]]; then
    systemctl daemon-reload
    systemctl enable --now reeve-station.service
  fi
fi

if [[ "$SKIP_SERVICE" != "1" ]]; then
  log_info "$(msg '等待 /api/health 就绪...' 'Waiting for /api/health to become ready...')"
  READY=0
  for _ in $(seq 1 20); do
    if curl -sf "http://127.0.0.1:${PORT}/api/health" >/dev/null 2>&1; then
      READY=1
      break
    fi
    sleep 1
  done
  [[ "$READY" == "1" ]] || log_warn "$(msg '尚未探测到 /api/health 200，请检查日志（docker compose logs 或 journalctl -u reeve-station）' '/api/health has not returned 200 yet; check logs via docker compose logs or journalctl -u reeve-station')"
fi

if is_zh; then
  ACCESS_URL="${PUBLIC_URL:-http://<服务器IP或Tailscale地址>:${PORT}}"
  cat <<EOF

==========================================================
  Reeve Station 个人云站部署完成 (${VERSION_LABEL})
==========================================================
  接入地址 : ${ACCESS_URL}
  云站名称 : ${NODE_NAME}
  令牌文件 : ${TOKEN_FILE} (权限 0600，请妥善保管)
  工作区   : ${WORKSPACE_DIR}
  7x24 Aide: 已启用（桌面合盖后仍自动执行简报与连接器监控）

下一步（客户端配对）：
  1. 在本机执行 CLI 配对：
     reeve node pair --name "${NODE_NAME}" --url "${ACCESS_URL}" --token "\$(cat ${TOKEN_FILE})"
  2. 在桌面端「设置 -> 个人云站」或手机端扫码接入后，开启默认同步策略；
     本机标记为 local_only 的隐私记忆与纯本地项目仍严格留存本机。
==========================================================
EOF
else
  ACCESS_URL="${PUBLIC_URL:-http://<SERVER_IP_OR_TAILSCALE>:${PORT}}"
  cat <<EOF

==========================================================
  Reeve Station Deployment Complete (${VERSION_LABEL})
==========================================================
  Endpoint : ${ACCESS_URL}
  Name     : ${NODE_NAME}
  Token    : ${TOKEN_FILE} (mode 0600, keep private)
  Workspace: ${WORKSPACE_DIR}
  7x24 Aide: Enabled (briefings and connectors run while laptop is asleep)

Next steps (Client Pairing):
  1. Pair from Reeve CLI:
     reeve node pair --name "${NODE_NAME}" --url "${ACCESS_URL}" --token "\$(cat ${TOKEN_FILE})"
  2. Or pair in Reeve Desktop (Settings -> Reeve Station) / Reeve Mobile via QR code.
     Items marked local_only remain strictly on your local device.
==========================================================
EOF
fi
