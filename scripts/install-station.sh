#!/usr/bin/env bash
set -euo pipefail

# Reeve Station（自建个人云站）官方一键部署脚本
# 适用对象：任意用户自购 Linux VPS / 轻量云主机 / 家庭服务器（Ubuntu / Debian / RHEL / Alpine）。
# 核心能力：自动检测运行时与 OS 沙箱环境、初始化 0700/0600 凭据与配置、配置 TLS 反向代理并验证 /api/health 就绪。

VERSION_LABEL="v0.1.063"
MODE="docker"
DOMAIN=""
PORT="23021"
HOME_DIR="/var/lib/reeve-station"
WORKSPACE_DIR="/srv/reeve-workspace"
NODE_NAME="Reeve Station"
STATION_IMAGE="${REEVE_STATION_IMAGE:-ghcr.io/mokitastark/reeve-station:latest}"
AIDE_DESKTOP_IMAGE="${REEVE_AIDE_COMPUTER_IMAGE:-ghcr.io/mokitastark/reeve-aide-desktop:latest}"
REEVE_BIN_PATH="${REEVE_BIN:-/usr/local/bin/reeve}"
ENABLE_TLS="1"
ENABLE_AIDE_COMPUTERS="0"
ACTION="install"
EXPORT_PATH=""
CONFIRM_WIPE="0"
SKIP_SERVICE="0"
DRY_RUN="0"

print_help() {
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
}

log_info() {
  printf '[Reeve Station] %s\n' "$*"
}

log_warn() {
  printf '[Reeve Station][提示] %s\n' "$*" >&2
}

die() {
  printf '[Reeve Station][错误] %s\n' "$*" >&2
  exit 2
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode)
      [[ $# -ge 2 ]] || die "--mode 缺少参数"
      MODE="$2"
      shift 2
      ;;
    --domain)
      [[ $# -ge 2 ]] || die "--domain 缺少参数"
      DOMAIN="$2"
      shift 2
      ;;
    --port)
      [[ $# -ge 2 ]] || die "--port 缺少参数"
      PORT="$2"
      shift 2
      ;;
    --home)
      [[ $# -ge 2 ]] || die "--home 缺少参数"
      HOME_DIR="$2"
      shift 2
      ;;
    --workspace)
      [[ $# -ge 2 ]] || die "--workspace 缺少参数"
      WORKSPACE_DIR="$2"
      shift 2
      ;;
    --name)
      [[ $# -ge 2 ]] || die "--name 缺少参数"
      NODE_NAME="$2"
      shift 2
      ;;
    --image)
      [[ $# -ge 2 ]] || die "--image 缺少参数"
      STATION_IMAGE="$2"
      shift 2
      ;;
    --bin)
      [[ $# -ge 2 ]] || die "--bin 缺少参数"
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
      [[ $# -ge 2 ]] || die "--export 缺少输出归档路径参数"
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
      die "未知参数: $1（使用 --help 查看帮助）"
      ;;
  esac
done

case "$MODE" in
  docker|systemd) ;;
  *) die "--mode 仅支持 docker 或 systemd，当前值为: $MODE" ;;
esac

if ! [[ "$PORT" =~ ^[0-9]+$ ]] || (( PORT < 1 || PORT > 65535 )); then
  die "--port 必须为 1-65535 的整数，当前值为: $PORT"
fi

if [[ -n "$DOMAIN" && "$DOMAIN" =~ [[:space:]] ]]; then
  die "--domain 格式不合法（包含空白字符）: $DOMAIN"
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
    printf 'ready (bubblewrap 已就绪)'
  elif [[ "$(uname -s 2>/dev/null || echo '')" == "Linux" ]]; then
    printf 'degraded (未检测到 bwrap，容器/Linux 下建议安装 bubblewrap 以启用强 OS 沙箱)'
  else
    printf 'host-native (%s)' "$(uname -s 2>/dev/null || echo unknown)"
  fi
}

generate_token() {
  if command -v openssl >/dev/null 2>&1; then
    printf 'rvn_%s' "$(openssl rand -hex 24)"
  elif command -v python3 >/dev/null 2>&1; then
    python3 -c 'import secrets; print("rvn_" + secrets.token_hex(24))'
  elif [[ -r /dev/urandom ]] && command -v od >/dev/null 2>&1; then
    printf 'rvn_%s' "$(od -An -N24 -tx1 /dev/urandom | tr -d ' \n')"
  else
    die "无法生成高熵节点令牌：请安装 openssl 或 python3"
  fi
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
TEMPLATE_DIR="${REPO_ROOT}/deploy/station"
OS_INFO="$(detect_os_info)"
SANDBOX_INFO="$(detect_sandbox_status)"

log_info "目标环境: ${OS_INFO}"
log_info "沙箱状态: ${SANDBOX_INFO}"
log_info "部署模式: ${MODE} | 云站名称: ${NODE_NAME} | 监听端口: ${PORT}"
log_info "数据目录: ${HOME_DIR} (权限 0700) | 工作区: ${WORKSPACE_DIR}"
if [[ "$ENABLE_AIDE_COMPUTERS" == "1" ]]; then
  log_info "Per-Aide 云电脑: 已启用 (${HOME_DIR}/aide-computers/<roleId>, 镜像 ${AIDE_DESKTOP_IMAGE}, 浏览器 UID=${REEVE_CHROME_UID:-1001})"
fi
if [[ -n "$PUBLIC_URL" ]]; then
  log_info "公网地址: ${PUBLIC_URL} (TLS=${ENABLE_TLS})"
else
  log_info "接入方式: 内网/Tailscale 直连 (端口 ${PORT})"
fi

export_station_bundle() {
  local out_path="$1"
  [[ -n "$out_path" ]] || die "导出归档路径不能为空"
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
  tar -tzf "$out_path" >/dev/null 2>&1 || die "导出归档完整性校验失败: $out_path"
  log_info "已完成全量数据导出并通过完整性校验: ${out_path} (权限 0600，已排除令牌与密钥)"
}

stop_station_service() {
  if [[ "$SKIP_SERVICE" == "1" ]]; then
    log_info "已按 --skip-service 跳过服务停用步骤"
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
  [[ "$ready" == "1" ]] || die "Reeve Station 健康检查失败: ${health_url}"
  log_info "Reeve Station /api/health 已就绪"
}

wipe_station_directories() {
  [[ -n "$HOME_DIR" && "$HOME_DIR" != "/" && -n "$WORKSPACE_DIR" && "$WORKSPACE_DIR" != "/" ]] || die "安全保护：拒绝擦除根路径"
  rm -rf "$HOME_DIR" "$WORKSPACE_DIR"
  log_info "已彻底擦除云站数据与工作区目录: ${HOME_DIR} , ${WORKSPACE_DIR}"
}

if [[ "$ACTION" == "decommission" ]]; then
  [[ -n "$EXPORT_PATH" ]] || die "--decommission 必须同时指定 --export <输出.tar.gz路径> 先行保留迁移备份"
  [[ "$CONFIRM_WIPE" == "1" ]] || die "--decommission 涉及不可逆擦除，请显式追加 --confirm-wipe 后重试"
fi

if [[ "$DRY_RUN" == "1" ]]; then
  log_info "--- DRY-RUN 预演计划（动作: ${ACTION}，未对宿主机做任何写入） ---"
  case "$ACTION" in
    upgrade)
      cat <<EOF
1. 保留现有 ${HOME_DIR}/node.token、station.env、reeve.sqlite 与 ${HOME_DIR}/aide-computers
2. 平滑升级运行时:
   $(if [[ "$MODE" == "docker" ]]; then echo "docker compose pull && docker compose up -d --remove-orphans"; else echo "systemctl restart reeve-station.service"; fi)
3. 探测 http://127.0.0.1:${PORT}/api/health 返回 status=ready
EOF
      ;;
    export)
      cat <<EOF
1. 导出 ${HOME_DIR} 与 ${WORKSPACE_DIR} 至 ${EXPORT_PATH} (chmod 0600，排除 node.token / station.env / credentials.key / runtime.token / secrets)
2. 使用 tar -tzf 校验归档可读性
EOF
      ;;
    decommission)
      cat <<EOF
1. 停用 Reeve Station 服务 (${MODE})
2. 导出全量 SQLite、工作区与 Per-Aide 云电脑快照至 ${EXPORT_PATH} (chmod 0600) 并通过 tar -tzf 校验
3. 校验成功后彻底擦除 ${HOME_DIR} 与 ${WORKSPACE_DIR}
EOF
      ;;
    *)
      cat <<EOF
1. 初始化安全目录与权限:
   mkdir -p "${HOME_DIR}" "${WORKSPACE_DIR}" "${HOME_DIR}/aide-computers"
   chmod 700 "${HOME_DIR}" "${HOME_DIR}/aide-computers"
   生成高熵节点访问令牌 (${HOME_DIR}/node.token, chmod 600)
   启用 7x24h 无头 Aide 与每日简报调度: REEVE_AIDE_7X24=1
   $(if [[ "$ENABLE_AIDE_COMPUTERS" == "1" ]]; then echo "启用 Per-Aide 专属云电脑容器隔离目录（默认 7x24 常驻不自动休眠）: REEVE_AIDE_COMPUTERS_DIR=/data/aide-computers"; fi)
2. 写入运行配置:
   ${HOME_DIR}/station.env
   $(if [[ "$MODE" == "docker" ]]; then echo "${HOME_DIR}/docker-compose.yml (+ 可选 ${HOME_DIR}/Caddyfile)"; else echo "/etc/systemd/system/reeve-station.service"; fi)
3. 启动并健康检查:
   探测 http://127.0.0.1:${PORT}/api/health 返回 status=ready
4. 客户端零配置接入指引:
   - 桌面端 / 移动端: 设置 -> Reeve Station 个人云站 -> 输入节点地址 $(if [[ -n "$PUBLIC_URL" ]]; then echo "$PUBLIC_URL"; else echo "http://<服务器IP或Tailscale域名>:${PORT}"; fi) 与配对令牌
   - CLI 一键配对: reeve node pair --name "${NODE_NAME}" --url $(if [[ -n "$PUBLIC_URL" ]]; then echo "$PUBLIC_URL"; else echo "http://<服务器IP>:${PORT}"; fi) --token <见 ${HOME_DIR}/node.token 或一次配对输出>
EOF
      ;;
  esac
  log_info "DRY-RUN 完成。"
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
    [[ -d "$HOME_DIR" ]] || die "未检测到现有云站数据目录: ${HOME_DIR}"
    TOKEN_FILE="${HOME_DIR}/node.token"
    [[ -s "$TOKEN_FILE" ]] || die "缺少现有节点令牌: ${TOKEN_FILE}，为避免升级后设备全部失去授权，已停止操作"
    EXISTING_TOKEN="$(tr -d '[:space:]' < "$TOKEN_FILE")"
    [[ "$EXISTING_TOKEN" =~ ^rvn_[A-Za-z0-9_-]{16,}$ ]] || die "现有节点令牌格式异常，已停止升级以保护设备授权"
    if [[ "$SKIP_SERVICE" != "1" ]]; then
      if [[ "$MODE" == "docker" ]]; then
        [[ -f "${HOME_DIR}/docker-compose.yml" ]] || die "缺少 ${HOME_DIR}/docker-compose.yml"
        cp "${TEMPLATE_DIR}/docker-compose.yml" "${HOME_DIR}/docker-compose.yml"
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
    [[ "$(tr -d '[:space:]' < "$TOKEN_FILE")" == "$EXISTING_TOKEN" ]] || die "升级后节点令牌发生变化，已拒绝报告成功"
    log_info "Reeve Station 平滑升级完成（令牌、数据库与 Per-Aide 目录已完整保留）"
    exit 0
    ;;
esac

# 非 dry-run 模式执行真实部署（需要 root 或对目标目录具备写权限）
if [[ "$MODE" == "docker" ]]; then
  command -v docker >/dev/null 2>&1 || die "未检测到 docker，请先安装 Docker Engine（curl -fsSL https://get.docker.com | sh）"
  docker compose version >/dev/null 2>&1 || die "未检测到 docker compose 插件"
elif [[ "$MODE" == "systemd" ]]; then
  command -v systemctl >/dev/null 2>&1 || die "systemd 模式需要 systemctl"
  [[ -x "$REEVE_BIN_PATH" ]] || die "未找到可执行 reeve 二进制: ${REEVE_BIN_PATH}（请先安装 CLI 或指定 --bin）"
fi

umask 077
mkdir -p "$HOME_DIR" "$WORKSPACE_DIR" "${HOME_DIR}/aide-computers"
chmod 700 "$HOME_DIR" "${HOME_DIR}/aide-computers"

TOKEN_FILE="${HOME_DIR}/node.token"
if [[ -f "$TOKEN_FILE" && -s "$TOKEN_FILE" ]]; then
  NODE_TOKEN="$(tr -d '[:space:]' < "$TOKEN_FILE")"
  log_info "检测到既有节点令牌，沿用 ${TOKEN_FILE}"
else
  NODE_TOKEN="$(generate_token)"
  printf '%s\n' "$NODE_TOKEN" > "$TOKEN_FILE"
  chmod 600 "$TOKEN_FILE"
  log_info "已生成高熵节点访问令牌并写入 ${TOKEN_FILE} (0600)"
fi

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
REEVE_CHROME_UID=${REEVE_CHROME_UID:-1001}
REEVE_CHROME_GID=${REEVE_CHROME_GID:-1001}
REEVE_STATION_IMAGE=${STATION_IMAGE}
EOF
chmod 600 "${HOME_DIR}/station.env"

if [[ "$MODE" == "docker" ]]; then
  [[ -f "${TEMPLATE_DIR}/docker-compose.yml" ]] || die "缺少模板文件: ${TEMPLATE_DIR}/docker-compose.yml"
  cp "${TEMPLATE_DIR}/docker-compose.yml" "${HOME_DIR}/docker-compose.yml"
  COMPOSE_ARGS=(--project-directory "$HOME_DIR" -f "${HOME_DIR}/docker-compose.yml")
  if [[ -n "$DOMAIN" && "$ENABLE_TLS" == "1" ]]; then
    [[ -f "${TEMPLATE_DIR}/Caddyfile.template" ]] || die "缺少模板文件: ${TEMPLATE_DIR}/Caddyfile.template"
    sed -e "s|\${REEVE_DOMAIN}|${DOMAIN}|g" -e "s|\${REEVE_PORT}|${PORT}|g" \
      "${TEMPLATE_DIR}/Caddyfile.template" > "${HOME_DIR}/Caddyfile"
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
REEVE_CHROME_UID=${REEVE_CHROME_UID:-1001}
REEVE_CHROME_GID=${REEVE_CHROME_GID:-1001}
EOF
  chmod 600 "${HOME_DIR}/.env"

  log_info "拉起 Reeve Station 容器..."
  docker compose "${COMPOSE_ARGS[@]}" up -d
else
  [[ -f "${TEMPLATE_DIR}/reeve-station.service.template" ]] || die "缺少模板文件: ${TEMPLATE_DIR}/reeve-station.service.template"
  if [[ ! -f "${HOME_DIR}/node.json" ]]; then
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
  sed \
    -e "s|\${REEVE_HOME}|${HOME_DIR}|g" \
    -e "s|\${REEVE_WORKSPACE}|${WORKSPACE_DIR}|g" \
    -e "s|\${REEVE_PORT}|${PORT}|g" \
    -e "s|\${REEVE_NODE_NAME}|${NODE_NAME}|g" \
    -e "s|\${REEVE_BIN}|${REEVE_BIN_PATH}|g" \
    "${TEMPLATE_DIR}/reeve-station.service.template" > /etc/systemd/system/reeve-station.service
  systemctl daemon-reload
  systemctl enable --now reeve-station.service
fi

log_info "等待 /api/health 就绪..."
READY=0
for _ in $(seq 1 20); do
  if curl -sf "http://127.0.0.1:${PORT}/api/health" >/dev/null 2>&1; then
    READY=1
    break
  fi
  sleep 1
done
[[ "$READY" == "1" ]] || log_warn "尚未探测到 /api/health 200，请检查日志（docker compose logs 或 journalctl -u reeve-station）"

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
