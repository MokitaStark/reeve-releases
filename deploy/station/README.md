# Reeve Station（自建个人云站）部署指南

本目录提供面向用户自购任意 Linux 云服务器（VPS / 轻量应用服务器 / 家庭 NAS）的 **Reeve Station** 官方一键部署模板。部署完成后，本地桌面端与移动端可随时离机接入，`AideService`、Sparks 灵感与定时简报引擎在云端 **7×24 小时在线**（本地标记为 `local_only` 的隐私记忆与本地专属项目仍严格留存本机，零字节上云）。

## 服务器配置要求

## 跨平台 Station 接入与升级边界

| 宿主平台 | Station 形态 | 手机直连 | 升级方式 | 当前验证 |
| --- | --- | --- | --- | --- |
| Linux | 无头 Station，Docker 或 systemd | 支持局域网、Tailscale、HTTPS | `install-station.sh --upgrade`，保留节点令牌、SQLite、工作区和 Per-Aide 目录 | `scripts/test-install-station.sh` |
| macOS | 桌面 Station / 本地辅助程序 | 支持通过 Station 地址直连，桌面窗口可关闭 | 使用桌面发行包升级，配对档案和 Station 网络身份由应用数据目录保留 | 工程协议测试，实机升级待补 |
| Windows | 桌面 Station / Windows Host | 支持通过 Station 地址直连，桌面窗口可关闭 | 使用 Windows 发行包升级，配对档案和 Station 网络身份由应用数据目录保留 | 实机安装、自启、卸载、重装与身份保留已验证 |

Linux 一键脚本不会在 macOS 或 Windows 上伪装成 systemd/Docker 部署器。macOS 与 Windows 的 Station 由对应桌面发行包承载，手机通过 Station 自身的 HTTP/WebSocket 入口访问。跨平台自动接管只依赖稳定宿主 ID、Station 网络成员和授权令牌，不依赖桌面窗口是否打开。

### Windows Station 常驻与开机自启

Windows 桌面发行包安装时会注册后台自启任务。需要修复或手动迁移任务时，可以执行安装目录中的 `reeve-station/register-station-task.ps1`。仓库部署目录也保留同一份脚本供源码环境使用。脚本创建当前用户的 S4U `AtStartup` 任务，不保存密码，升级时只要继续使用同一个 `StationHome`，任务和节点身份就会保留。

```powershell
powershell -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\Programs\Reeve\reeve-station\register-station-task.ps1" `
  -BackendPath "$env:LOCALAPPDATA\Programs\Reeve\bin\reeve.exe" `
  -StationHome "$env:LOCALAPPDATA\Reeve" `
  -NodeTokenFile "$env:LOCALAPPDATA\Reeve\node.token" `
  -ListenHost 0.0.0.0 -Port 23010
```

检查或卸载任务使用同一脚本。

```powershell
powershell -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\Programs\Reeve\reeve-station\register-station-task.ps1" -Action Status
powershell -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\Programs\Reeve\reeve-station\register-station-task.ps1" -Action Uninstall
```

脚本不会覆盖 `node.token`。令牌文件不存在时，Station 首次启动会在 Station Home 中创建它。首次通过手机访问前需完成 Station 配对。只需要本机回环服务时，可以省略 `-NodeTokenFile` 并保留默认的 `127.0.0.1` 监听地址。

`--upgrade` 在真正重启服务前检查既有 `node.token`，重启后等待 `/api/health`，并再次核对令牌未变化。健康检查失败或令牌变化都会返回失败，避免手机端收到一个看似完成但已丢失授权的 Station。

### 硬件选型建议（纯 CPU 即可，不强求 GPU）

| 档位 | 适用场景 | CPU | 内存 | 磁盘（SSD） | 带宽 |
| --- | --- | --- | --- | --- | --- |
| **最低可跑** | 7×24h 云端 Aide、Sparks/定时简报、轻代码任务（**不跑浏览器 / 不开云电脑**） | 1 vCPU | 1 GB | 10–20 GB | ≥ 3 Mbps |
| **标准推荐** | 完整个人云站：代码构建测试 + 内置 Chromium 浏览器自动化 + 多任务并发 | **2 vCPU** | **2–4 GB**（同时跑 Chromium + 编译推荐 4 GB） | **20–40 GB** | ≥ 5 Mbps |
| **云电脑增强** | 启用 `--enable-aide-computers`（Per-Aide 专属隔离虚拟桌面池与远控看屏） | **4 vCPU+** | **8 GB+**（按实际开启运行的云电脑数每台预留 `1–2 GB` / `0.5–1 vCPU`） | **40–80 GB+** | ≥ 10 Mbps |

> - **统一口径**：Reeve Station（含原 Reeve Node）是唯一执行底座，隔离桌面容器（`reeve-aide-desktop`，原 Aide 云电脑）是 Station 上按需启用的可选运行时能力。
> - Station 隔离桌面默认 **7×24 常驻在线、不自动休眠**（`REEVE_AIDE_COMPUTER_IDLE_SLEEP_MINUTES=0`）；也保留手动休眠与按需自定义闲置阈值的能力，按实际同时开启运行的隔离桌面数量预留配置即可。
> - 1–2 GB 小内存机器如会运行编译构建或无头浏览器，建议开启 `2 GB` Swap 以防突发 OOM。

### 系统、运行时与网络端口

- **操作系统与架构**：64 位 Linux（`amd64` / `arm64`），支持 Ubuntu 22.04 / 24.04 LTS、Debian 12 / 13、RHEL / Rocky / AlmaLinux 9 及 Alpine Linux。
- **部署运行时（二选一）**：
  - **Docker 模式（默认推荐）**：需安装 Docker Engine + Docker Compose v2；官方镜像内置 `bubblewrap`、Git、Node.js、Python 3、ripgrep 与可选 Chromium。
  - **Systemd 模式（`--mode systemd`）**：需 Systemd 支持（服务模板内置 `LimitNOFILE=65535`）；建议宿主机安装 `bubblewrap` 启用强 OS 级沙箱，未安装时会以降级沙箱提示运行。
- **网络与端口**：
  - **公网域名 HTTPS（默认 Caddy 反代）**：需公网 IP 与已解析域名，安全组放行 **`80/TCP` 与 `443/TCP`**（`23021` 默认仅绑定 `127.0.0.1`）。
  - **私网 / Tailscale（`--no-tls`）**：无需公网 IP 与域名，仅需客户端能访问 **`23021/TCP`**。
  - **出网访问**：需能稳定连接你配置的模型 API、Git 仓库与容器镜像源。

## 快速一键部署

```bash
# 1. 带自定义域名与自动 Let's Encrypt HTTPS（推荐公网 VPS）
curl -fsSL https://raw.githubusercontent.com/MokitaStark/reeve-releases/main/scripts/install-station.sh | \
  sudo bash -s -- --domain station.example.com --name "我的个人云站"

# 2. 先进行零修改本地预演（校验参数与渲染计划）
bash scripts/install-station.sh --dry-run --domain station.example.com --name "我的个人云站"

# 3. 内网 / Tailscale 私网模式（免公网域名 HTTPS）
bash scripts/install-station.sh --mode docker --no-tls --port 23021
# 4. 启用 Per-Aide 专属隔离云电脑池（同台云站多 Aide 零串扰）
bash scripts/install-station.sh --dry-run --domain station.example.com --enable-aide-computers

# 5. 平滑升级 / 全量数据导出（排除密钥）/ 安全停用与彻底擦除
bash scripts/install-station.sh --upgrade
bash scripts/install-station.sh --export /tmp/reeve-station-backup.tar.gz
bash scripts/install-station.sh --decommission --export /tmp/reeve-station-backup.tar.gz --confirm-wipe
```

## 手机直连 Station 与多站自动切换

Reeve Station 可在不启动桌面窗口的情况下直接服务手机。手机通过 Station 自己的设备令牌访问 Station 上的 Aide、项目和审批，连接中断或主站掉线时不会退回配对页。

1. 确认 Station 以无头模式运行（`install-station.sh` 的 systemd / Docker 模板默认如此），并且监听地址对手机可达（局域网 `0.0.0.0` 或 Tailscale 私网）。不要向公网暴露管理令牌。
2. 在 Station 宿主机执行（Docker 部署请在容器内执行，或使用持久化卷映射的数据目录）：

   ```bash
   reeve station pair-mobile --home /path/to/reeve-home
   ```

   命令会自动探测局域网私网地址与 Tailscale 地址；也可显式指定手机可达地址：

   ```bash
   reeve station pair-mobile --home /path/to/reeve-home \
     --url http://192.168.1.30:23021 --url http://100.88.1.30:23021
   ```

   命令启用移动访问，输出一次性 6 位配对码和二维码。命令拒绝回环地址与非私网明文 HTTP 地址；容器内不会把容器网桥地址写进二维码，请显式传入宿主机局域网 / Tailscale 地址或 `--public-url` 初始化配置。
3. 用手机 Reeve 的「蜂巢 → 扫码绑定」扫描二维码。配对响应会写入该 Station 独立的设备令牌，以及稳定宿主 ID、线路类型（局域网 / Tailscale / HTTPS / 远程）与可达端点。之后冷启动直接使用这些档案，不需要桌面端后台参与。
4. **多站首次配对前，先按下节配置相同的 Station 成员。** 每台站执行 `reeve station pair-mobile`，用同一部手机逐站扫码，开启自动切换。CLI 从本机读取成员配置，校验本机身份、成员列表与派生的网络 ID，自动填写手机分组，无需传 `--network`。单站和不提供成员状态接口的旧版保留独立分组。已有手机分组不会随成员变更或重新扫码而自动改写。旧站若已分属不同组，需要先由管理员核对并统一移动访问策略中的 `station.networkId`，再重新扫码。
   手机仅在同组且已配对的线路间切换，每站使用各自的凭证。切站保留页签、草稿、附件引用与会话定位，随后重订阅事件流。分组一致不保证备用站已同步文件或拥有写权。
5. 局域网自动发现由 `--discover` 开启，仅在 Station 局域网监听允许（`allowLan`）时同时通过 UDP 无敏感信息探测信标和 mDNS/DNS-SD（服务类型 `_reeve._tcp.local`，TXT 仅含协议版本 `v=1` 与宿主角色，SRV 指向可达端口）发布入口；发现本身不授予调用权限，手动地址和二维码始终可用。

若主站断开时手机正在查看 Work，备用站没有该项目，更新后的 Station 会维持全局事件连接。切换到 Aide 后可重新订阅个人空间。手机重新核实会话前暂停该草稿的发送和离线排队。此行为需要更新备用站和移动客户端，旧版站点可能在 WebSocket 握手时返回 404。

### 多站多数派仲裁与受保护资源接管（P12-10 原型）

前四步解决的是手机连接入口自动切换。原有会话、项目和定时任务能否在旧主站断电后继续写入，由固定成员集的多数派仲裁单独决定：`quorum = floor(N/2) + 1`，本地宿主自动加入成员集且不能通过移除失联成员缩小分母；手机、同一主机上的两个进程和同一宿主的不同线路都只算一个成员，不能作为独立容灾票。单站保持原有属主记录（多数派设为 1），不需要额外配置。

1. **配对独立宿主**：各投票 Station 之间使用桌面对等配对链接建立可信连接（配对时登记稳定宿主设备 ID）。`/api/node/station-network/ownership/*` 仲裁 RPC 仅允许已认证且位于固定成员集内的桌面投票成员调用，移动端和非成员对等节点会收到 `403`。
2. **设置固定成员**：在每台投票 Station 本机执行 `reeve station network members`，传入完整成员集合（本地宿主会自动补齐）：

   ```bash
   reeve station network members --home /path/to/reeve-home \
     --member host_a:Station-A --member host_b:Station-B --member host_c:NAS \
     --auto-takeover=true
   ```

   所有成员应看到相同的派生 `networkId` 和多数派值。运行中的在线扩缩容使用联合共识接口 `reeve station network reconfigure`，必须同时满足旧成员多数派与新成员多数派准备与提交；新成员通过已配对的旧成员认证引导加入，任何一侧多数派不足（例如少数侧企图通过缩减成员分母强行取得多数）都会 abort 并保持原配置：

   ```bash
   reeve station network reconfigure --home /path/to/reeve-home \
     --expected-revision 1 --command-id reconfig-1 \
     --member host_a:Station-A --member host_b:Station-B \
     --member host_c:NAS --member host_d:New-Station --json
   ```

   成功后所有参与成员持久化新 `revision`、成员集、`networkId` 与 `floor(N/2)+1` 多数派，被移除成员也会收到新配置并在后续仲裁通信中被拒绝；仅桌面本机管理员令牌可发起，手机只能读取状态和资源归属。
3. **登记受保护资源与副本水位**：为 `project`、`conversation`、`aide_group` 或 `automation_task` 记录预期代次、已提交 / 已应用序号、检查点哈希和各独立数据站副本状态。推荐在资源属主站执行 `reeve station network protect`，它会把所有权元数据通过认证成员 RPC 复制到同网络投票成员，并返回是否达到 `metadataQuorum` 与失败节点：

   ```bash
   reeve station network protect --home /path/to/reeve-home \
     --resource-type conversation --resource-id conv_1 \
     --commit 5 --applied 5 --checkpoint sha256:abc \
     --has-workspace=true --verified=true --json
   ```

   其余独立数据站在本地完成数据复制与校验后，各自上报本机副本进度并广播给投票成员：

   ```bash
   reeve station network report-replica --home /path/to/reeve-home \
     --resource-type conversation --resource-id conv_1 \
     --commit 5 --applied 5 --checkpoint sha256:abc \
     --has-workspace=true --verified=true --json
   ```

   受保护副本必须真实落盘并校验通过（`hasWorkspace` 且 `verified`）才可成为接管候选，未复制工作区的元数据成员不算第二份数据副本。`reeve station network seed` 仍保留为原型与恢复登记入口。
4. **断站预检**：

   ```bash
   reeve station network failover-check --home /path/to/reeve-home \
     --resource-type conversation --resource-id conv_1 --blocked-host host_a --json
   ```

   预检无副作用，返回多数派可达性、`readiness`（`active` / `ready` / `entry_only` / `blocked`）、`canTakeover`、阻塞原因（多数不可用、原属主仍在线、副本缺失或未校验、检查点落后、自动接管未开启等）与副本不足警告。即使不能写权接管，手机仍可切换入口并读取已授权副本（`entry_only` / `blocked` 场景）。
5. **自动巡检与两阶段多数派接管**：开启 `--auto-takeover=true` 后，每台 Station 启动后台巡检（默认每 5 秒），在当前属主不可达时按固定成员优先级寻找首个已验证且水位匹配的候选副本；仅首选候选发起接管，其余成员等待其提交，避免多个幸存站争抢。也可手动触发一次巡检或直接指定候选接管：

   ```bash
   reeve station network auto-failover --home /path/to/reeve-home --json
   ```

   接管流程先向成员发送 `prepare`，获得多数派后提交并广播新归属。候选 Station 确认原属主不可达、与多数派连通并持有已校验且不低于已提交水位的副本后执行：

   ```bash
   reeve station network takeover --home /path/to/reeve-home \
     --resource-type conversation --resource-id conv_1 \
     --expected-epoch 1 --command-id takeover-1 --json
   ```

   服务先向成员发送 `prepare` 投票，获得多数派后发送 `commit`，再广播新归属；`ownerHostId`、`ownerEpoch` 与 `commitIndex` 在参与者上递增，`commandId` 支持幂等重试去重。原属主恢复后先以只读副本补齐仲裁记录，再用 `write-check` 验证：

   ```bash
   reeve station network write-check --home /path/to/reeve-home \
     --resource-type conversation --resource-id conv_1 --epoch 2 --json
   ```

   旧代次返回 `epoch_conflict`，无法访问多数派返回 `quorum_unavailable`；只有当前属主且获得多数派提交证明的写入才会放行。项目、会话、自动化任务与本地审批/检查点回滚入口已统一接入该守卫：只读副本写入返回 `OWNERSHIP_READ_ONLY`（HTTP 409），旧代次写入返回 `OWNERSHIP_EPOCH_CONFLICT`（HTTP 409），失去多数派时受保护写入返回 `OWNERSHIP_QUORUM_UNAVAILABLE`（HTTP 503）并在副作用发生前拒绝；未登记所有权记录的资源继续按旧行为工作。远端托管会话派发到执行节点时会附带当前 `ownership`（属主与代次）声明：执行节点在运行 Agent、回答 WaitQA、审批裁决、同步会话配置与应用 WIP 补丁前核对本机归属记录和多数派证明，缺少声明返回 `OWNERSHIP_CLAIM_REQUIRED`（409），旧主或旧代次命令即使仍能连到执行端也会被拒绝。

6. **旧站恢复追平与受控手动迁回**：旧站恢复、重启或重新连回多数派后，后台巡检会先拉取多数派所有权记录并自动追平；也可手动触发：

   ```bash
   reeve station network catch-up --home /path/to/reeve-home --json
   ```

   追平只以多数派一致记录为准：本地旧代次被更新为当前属主的只读副本（`updated_read_only`），离线期间新增的受保护资源以只读副本加入（`joined_read_only`），旧待决投票被清理；若某资源缺乏多数派一致记录则报告 `unresolved` 而不乱改本地归属。原属主被记录为 `previousOwnerHostId`，自动巡检不会把已有资源自动迁回旧站，避免网络抖动反复迁移。需要迁回或计划内换主时，由当前属主站执行受控交接（目标站需先上报已校验且水位/检查点匹配的副本）：

   ```bash
   reeve station network handover --home /path/to/reeve-home \
     --resource-type conversation --resource-id conv_1 \
     --target host_a --expected-epoch 2 --command-id handover-back-1 --json
   ```

   交接期间原属主冻结受保护写入，目标投票成员先确认提交且多数派提交完成后原属主转为只读并递增 `ownerEpoch` / `commitIndex`；相同 `commandId` 重试幂等，目标拒绝、副本未校验或不可达时在提交前 abort 并保留原归属。

7. **工作区内容复制与可验证恢复**：在属主站为项目工作区创建可验证快照（内容寻址分块 + 清单哈希，自动排除 `.git`、`.env*`、私钥、`.ssh`、`node_modules`、`local_only` 与符号链接）：

   ```bash
   reeve station workspace create --home /path/to/reeve-home --project-id proj_1 --json
   reeve station workspace replicate --home /path/to/reeve-home \
     --project-id proj_1 --snapshot-id wsnap_xxx --target host_b --json
   ```

   复制先发送清单，对端返回缺失/损坏块后只补传所需块，并逐块与整文件复验；传输中断或磁盘损坏可重复执行仅补缺块。各数据站可独立校验并在恢复动作前写入项目工作区（默认发现冲突文件整体不写入；`--overwrite` 先备份冲突现场至 `.reeve/workspace-restore-conflicts/<snapshotId>/`）：

   ```bash
   reeve station workspace verify --home /path/to/reeve-home --project-id proj_1 --snapshot-id wsnap_xxx --json
   reeve station workspace restore --home /path/to/reeve-home --project-id proj_1 --snapshot-id wsnap_xxx --json
   ```

   快照 `manifestHash` 可直接作为受保护资源的 `checkpointHash`；完成复制与复验后由目标站用 `reeve station network report-replica` 上报对应提交水位与校验结果，才能成为接管候选。缺块/坏块时恢复失败关闭，不会产生部分写入。

8. **任务检查点、执行意图与审批恢复**：接管后的新主控在重跑任何任务前先调用 `/api/member-runs/recover` 协调任务尝试：旧尝试租约仍有效则按任务 ID 重新附着同一尝试；只有旧尝试已安全结束、恢复检查点完整且没有待确认外部调用时才创建下一尝试并绑定 `resumeFromCheckpointId`；结果未知、租约过期失联或存在 `pending/acknowledged/result_unknown` 执行意图时挂起等待人工核实，不重复产生外部副作用。检查点保存、执行意图登记、恢复命令与审批决定均使用幂等键：同一请求重放返回原回执，同一幂等键不同内容返回冲突；同一审批只保留一个有效决定，重复审批不会覆盖原决定。旧代次恢复请求会被拒绝。

> 当前交付为 P12-10 的仲裁与写权原型，已覆盖固定成员多数派、两阶段 prepare/commit/abort 投票、副本与检查点阻塞项、跨站元数据复制与副本进度上报、后台自动接管巡检、旧站恢复追平与只读加入、受控手动交接/迁回、联合共识式成员在线扩缩容、跨站工作区快照与分块内容复制及可验证恢复、任务检查点/执行意图/审批恢复与幂等键复用、旧主隔离、受限业务写入口（项目 / 会话 / 自动化任务 / 本地审批与检查点回滚）写权守卫、远端执行节点委托声明校验、重启持久化、只读移动端权限以及桌面/CLI 运维入口。跨站工作区自动定时复制、执行意图与实际 Agent/CLI 运行器自动重挂、旧尝试跨进程安全终止确认与群轮次/WorkBridge 自动恢复等仍按 P12-10 后续批次实施。

## 目录资产说明

- [`../../scripts/install-station.sh`](../../scripts/install-station.sh)：官方一键安装与生命周期脚本（支持 `--mode docker|systemd`、`--enable-aide-computers`、`--upgrade`、`--export`、`--decommission --confirm-wipe`、`--skip-service`、Ubuntu/Debian/RHEL/Alpine 探测、`bwrap` OS 沙箱检查、`0700/0600` 目录与令牌初始化、Chromium 非 root UID 降权环境变量、`REEVE_AIDE_COMPUTERS_DIR` 隔离目录与 `/api/health` 就绪探测）。
- [`docker-compose.yml`](docker-compose.yml)：Reeve Station、Per-Aide 隔离桌面边车池与可选 Caddy TLS 反向代理容器编排。
- [`Caddyfile.template`](Caddyfile.template)：适配 SSE / WebSocket 无缓冲透传与安全响应头的 Caddy 模板。
- [`reeve-station.service.template`](reeve-station.service.template)：无容器场景的 Systemd 守护单元模板（内置 `UMask=0077` 与 `REEVE_AIDE_7X24=1`）。
