# Reeve Station（自建个人云站）部署指南

本目录提供面向用户自购任意 Linux 云服务器（VPS / 轻量应用服务器 / 家庭 NAS）的 **Reeve Station** 官方一键部署模板。部署完成后，本地桌面端与移动端可随时离机接入，`AideService`、Sparks 灵感与定时简报引擎在云端 **7×24 小时在线**（本地标记为 `local_only` 的隐私记忆与本地专属项目仍严格留存本机，零字节上云）。

## 服务器配置要求

### 硬件选型建议（纯 CPU 即可，不强求 GPU）

| 档位 | 适用场景 | CPU | 内存 | 磁盘（SSD） | 带宽 |
| --- | --- | --- | --- | --- | --- |
| **最低可跑** | 7×24h 云端 Aide、Sparks/定时简报、轻代码任务（**不跑浏览器 / 不开云电脑**） | 1 vCPU | 1 GB | 10–20 GB | ≥ 3 Mbps |
| **标准推荐** | 完整个人云站：代码构建测试 + 内置 Chromium 浏览器自动化 + 多任务并发 | **2 vCPU** | **2–4 GB**（同时跑 Chromium + 编译推荐 4 GB） | **20–40 GB** | ≥ 5 Mbps |
| **云电脑增强** | 启用 `--enable-aide-computers`（Per-Aide 专属隔离虚拟桌面池与远控看屏） | **4 vCPU+** | **8 GB+**（按实际开启运行的云电脑数每台预留 `1–2 GB` / `0.5–1 vCPU`） | **40–80 GB+** | ≥ 10 Mbps |

> - Per-Aide 专属云电脑默认 **7×24 常驻在线、不自动休眠**（`REEVE_AIDE_COMPUTER_IDLE_SLEEP_MINUTES=0`）；也保留手动休眠与按需自定义闲置阈值的能力，按实际同时开启运行的云电脑数量预留配置即可。
> - 1–2 GB 小内存机器如会运行编译构建或无头浏览器，建议开启 `2 GB` Swap 以防突发 OOM。

### 系统、运行时与网络端口

- **操作系统与架构**：64 位 Linux（`amd64` / `arm64`），支持 Ubuntu 22.04 / 24.04 LTS、Debian 12 / 13、RHEL / Rocky / AlmaLinux 9 及 Alpine Linux。
- **部署运行时（二选一）**：
  - **Docker 模式（默认推荐）**：需安装 Docker Engine + Docker Compose v2；官方镜像内置 `bubblewrap`、Git、Node.js、Python 3、ripgrep 与可选 Chromium。
  - **Systemd 模式（`--mode systemd`）**：需 Systemd 支持（服务模板内置 `LimitNOFILE=65535`）；建议宿主机安装 `bubblewrap` 启用强 OS 级沙箱，未安装时会以降级沙箱提示运行。
- **网络与端口**：
  - **公网域名 HTTPS（默认 Caddy 反代）**：需公网 IP 与已解析域名，安全组放行 **`80/TCP` 与 `443/TCP`**（`8791` 默认仅绑定 `127.0.0.1`）。
  - **私网 / Tailscale（`--no-tls`）**：无需公网 IP 与域名，仅需客户端能访问 **`8791/TCP`**。
  - **出网访问**：需能稳定连接你配置的模型 API、Git 仓库与容器镜像源。

## 快速一键部署

```bash
# 1. 带自定义域名与自动 Let's Encrypt HTTPS（推荐公网 VPS）
curl -fsSL https://raw.githubusercontent.com/MokitaStark/reeve-releases/main/scripts/install-station.sh | \
  sudo bash -s -- --domain station.example.com --name "我的个人云站"

# 2. 先进行零修改本地预演（校验参数与渲染计划）
bash scripts/install-station.sh --dry-run --domain station.example.com --name "我的个人云站"

# 3. 内网 / Tailscale 私网模式（免公网域名 HTTPS）
bash scripts/install-station.sh --mode docker --no-tls --port 8791
# 4. 启用 Per-Aide 专属隔离云电脑池（同台云站多 Aide 零串扰）
bash scripts/install-station.sh --dry-run --domain station.example.com --enable-aide-computers

# 5. 平滑升级 / 全量数据导出（排除密钥）/ 安全停用与彻底擦除
bash scripts/install-station.sh --upgrade
bash scripts/install-station.sh --export /tmp/reeve-station-backup.tar.gz
bash scripts/install-station.sh --decommission --export /tmp/reeve-station-backup.tar.gz --confirm-wipe
```

## 目录资产说明

- [`../../scripts/install-station.sh`](../../scripts/install-station.sh)：官方一键安装与生命周期脚本（支持 `--mode docker|systemd`、`--enable-aide-computers`、`--upgrade`、`--export`、`--decommission --confirm-wipe`、`--skip-service`、Ubuntu/Debian/RHEL/Alpine 探测、`bwrap` OS 沙箱检查、`0700/0600` 目录与令牌初始化、Chromium 非 root UID 降权环境变量、`REEVE_AIDE_COMPUTERS_DIR` 隔离目录与 `/api/health` 就绪探测）。
- [`docker-compose.yml`](docker-compose.yml)：Reeve Station、Per-Aide 隔离桌面边车池与可选 Caddy TLS 反向代理容器编排。
- [`Caddyfile.template`](Caddyfile.template)：适配 SSE / WebSocket 无缓冲透传与安全响应头的 Caddy 模板。
- [`reeve-station.service.template`](reeve-station.service.template)：无容器场景的 Systemd 守护单元模板（内置 `UMask=0077` 与 `REEVE_AIDE_7X24=1`）。
