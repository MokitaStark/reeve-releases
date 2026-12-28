<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo/reeve-logo-dark.png" />
  <source media="(prefers-color-scheme: light)" srcset="assets/logo/reeve-logo.png" />
  <img src="assets/logo/reeve-logo.png" alt="Reeve" width="380" />
</picture>

# Reeve

### 原生多智能体工程工作台与 Production Agent Harness

<p>
  <a href="https://github.com/MokitaStark/reeve-releases/releases/latest"><img src="https://img.shields.io/badge/release-v0.1.063-2563eb?style=flat-square" alt="Latest Release v0.1.063" /></a>
  <a href="https://usereeve.si"><img src="https://img.shields.io/badge/website-usereeve.si-18181b?style=flat-square" alt="Official Website" /></a>
  <a href="https://github.com/MokitaStark/reeve-plugins"><img src="https://img.shields.io/badge/plugins-88%20built--in-059669?style=flat-square" alt="88 Official Plugins" /></a>
  <img src="https://img.shields.io/badge/platform-macOS%20%7C%20Windows%20%7C%20Linux-52525b?style=flat-square" alt="Cross-platform" />
  <img src="https://img.shields.io/badge/languages-11%20locales-7c3aed?style=flat-square" alt="11 Languages" />
  <a href="update.pub"><img src="https://img.shields.io/badge/signature-Ed25519%20Verified-0d9488?style=flat-square" alt="Ed25519 Verified" /></a>
</p>

<p>
  <a href="https://usereeve.si"><strong>官方网站</strong></a> ·
  <a href="https://github.com/MokitaStark/reeve-releases/releases/latest"><strong>下载安装包</strong></a> ·
  <a href="https://usereeve.si/zh/docs"><strong>使用文档</strong></a> ·
  <a href="https://usereeve.si/zh/plugins"><strong>插件生态</strong></a> ·
  <a href="#magpie-本地网关快速接入"><strong>Magpie 接入</strong></a> ·
  <a href="CHANGELOG.md"><strong>更新日志</strong></a> ·
  <a href="https://github.com/MokitaStark/reeve-releases/issues"><strong>问题反馈</strong></a>
</p>

<br />

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/swarm-panel-dark.webp" />
  <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/swarm-panel-light.webp" />
  <img src="https://usereeve.si/assets/shots/swarm-panel-dark.webp" alt="Reeve 原生多智能体工作台实机界面" width="100%" />
</picture>

</div>

---

**Reeve** 不是简单的多模型聊天套壳，而是内置在 **Go / MyGo 原生桌面（零 Electron）** 中的**生产级 Multi-Agent Harness 与个人工作台**。它在同一工作区内将**云端模型 API 与本机 Agent CLI 同权混编**，把**多智能体并发与 Git Worktree 沙箱**、**OS 级内核隔离**、**设计契约与 WCAG 2.1 审计**、**跨项目双向闭环看板**、**Aide 个人知识空间**、**LoopForge 2D 自动化画布**以及 **88 款官方原生插件**融为一体——让每一个 Agent 的行动都有边界、可观测、可验证、可回滚。

安装包已完整内置原生 Go 后台守护引擎与本地 SQLite 数据库（`SchemaVersion = 7`），**零外部运行时依赖，安装后双击即用**。

| 原生性能与架构 | OS 级纵深隔离 | 模型与 CLI 无锁定 | 生态与全球化 |
| --- | --- | --- | --- |
| Go / MyGo 原生界面（零 Electron）<br>稳态帧构建 `< 1ms`，内嵌 SQLite | macOS Seatbelt / Linux `bwrap` + Landlock / Windows Job Object 进程隔离（默认 fail-closed） | 11 款内置模型提供商 + 自定义网关<br>20 款官方品牌图标本机 CLI（ACP / PTY） | **88 款**官方内置插件与主题（5 类扩展 / 7 大原生插槽）<br>**11 国语言**无重启即时热切换 |

> **关于本仓库**：[`MokitaStark/reeve-releases`](https://github.com/MokitaStark/reeve-releases) 是 Reeve 的**官方公开发布与开发者门户**，提供全平台 Ed25519 签名安装包、一键环境检测安装脚本、验签公钥 [`update.pub`](update.pub)、官方插件编写 AI Skills、完整开发手册与 5 套可运行脚手架模板。

---

## 目录

- [一键验签安装与全平台下载](#一键验签安装与全平台下载)
- [支持的模型提供商、本机 Agent CLI 与 Magpie 接入](#支持的模型提供商本机-agent-cli-与-magpie-接入)
- [核心能力全景](#核心能力全景)
  - [1. Production Agent Harness：多智能体、Worktree 与 OS 沙箱](#1-production-agent-harness多智能体worktree-与-os-沙箱)
  - [2. 全屏 Design Studio：无限画布与实时代码预览](#2-全屏-design-studio无限画布与实时代码预览)
  - [3. 跨项目双向闭环看板与 LoopForge 2D 自动化画布](#3-跨项目双向闭环看板与-loopforge-2d-自动化画布)
  - [4. Aide 个人空间、原生 GenUI、11 国语言与远程协同](#4-aide-个人空间原生-genui11-国语言与远程协同)
  - [5. 全栈宿主机工程工具箱](#5-全栈宿主机工程工具箱)
- [插件生态 v2、官方 CLI、AI Skills 与社区投稿](#插件生态-v2官方-cliai-skills-与社区投稿)
- [核心斜杠指令与快捷键速查](#核心斜杠指令与快捷键速查)
- [3 步快速上手](#3-步快速上手)
- [Ed25519 数字签名校验与免限流更新](#ed25519-数字签名校验与免限流更新)
- [官方生态仓库导航](#官方生态仓库导航)

---

## 一键验签安装与全平台下载

Reeve 提供跨平台**宿主机环境诊断与一键验签安装脚本**：自动识别操作系统与芯片架构、检测本机可选工具链（Git / Ripgrep / Node / Bun / Chrome / 外部编码 CLI）、使用内置 Ed25519 公钥校验发布清单签名，并安装最新版 Reeve 桌面客户端。

- **当前最新版本**：**`v0.1.063`**（[查看完整更新日志](CHANGELOG.md) · [GitHub Releases](https://github.com/MokitaStark/reeve-releases/releases/latest) · [Gitee 国内镜像 Releases](https://gitee.com/mokitaCheng/reeve-releases/releases)）

### 方式一：命令行一键检测并验签安装（推荐）

#### macOS（Apple Silicon M1–M4）与 Linux（x86_64）

```bash
# 默认 GitHub 官方源
curl -fsSL https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.sh | sh

# 国内网络优先推荐使用自动回退或 Gitee 镜像源（同样强制 Ed25519 验签）
curl -fsSL https://gitee.com/mokitaCheng/reeve-releases/raw/main/install.sh | REEVE_SOURCE=gitee sh
```

进阶选项：

```bash
# 指定下载源（auto：优先 GitHub，失败自动切换 Gitee / github / gitee）
curl -fsSL https://gitee.com/mokitaCheng/reeve-releases/raw/main/install.sh | sh -s -- --source auto

# 自动通过系统包管理器（brew / apt / dnf / pacman）补齐缺失推荐工具（git / rg / node / Linux GTK4）后安装
curl -fsSL https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.sh | sh -s -- --install-deps

# 仅执行宿主机环境诊断（不下载安装）
curl -fsSL https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.sh | sh -s -- --check-only

# 卸载 Reeve 客户端（保留个人配置与本地项目数据库）
curl -fsSL https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.sh | sh -s -- --uninstall
```

#### Windows（x64 / ARM64，PowerShell）

```powershell
# 默认 GitHub 官方源
irm https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.ps1 | iex

# 国内网络可使用 Gitee 镜像源（支持 REEVE_SOURCE="auto" 自动回退或 "gitee"）
$env:REEVE_SOURCE="gitee"; irm https://gitee.com/mokitaCheng/reeve-releases/raw/main/install.ps1 | iex
```

如需通过 `winget` 自动补齐缺失的 Git、Ripgrep 与 Node.js 环境：

```powershell
$env:REEVE_INSTALL_DEPS="1"; irm https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.ps1 | iex
```

### 方式二：直接下载官方签名安装包（`v0.1.063`）

| 平台与架构 | 官方安装包直链（`v0.1.063`） | 安装说明 |
| --- | --- | --- |
| **macOS**（Apple Silicon `arm64`，macOS 13+） | [**`reeve-0.1.063-arm64.dmg`**](https://github.com/MokitaStark/reeve-releases/releases/download/desktop-v0.1.063/reeve-0.1.063-arm64.dmg) | 打开 `.dmg` 将 `Reeve.app` 拖入「应用程序」即可运行 |
| **Windows**（64 位 `x64`） | [**`reeve-setup-0.1.063-amd64.exe`**](https://github.com/MokitaStark/reeve-releases/releases/download/desktop-v0.1.063/reeve-setup-0.1.063-amd64.exe) | 双击运行安装向导，自动创建桌面与开始菜单快捷方式 |
| **Windows**（骁龙 / Surface `ARM64`） | [**`reeve-setup-0.1.063-arm64.exe`**](https://github.com/MokitaStark/reeve-releases/releases/download/desktop-v0.1.063/reeve-setup-0.1.063-arm64.exe) | 原生 ARM64 安装程序，双击安装即用 |
| **Linux**（64 位 `x86_64`） | [**`reeve-0.1.063-linux-amd64.tar.gz`**](https://github.com/MokitaStark/reeve-releases/releases/download/desktop-v0.1.063/reeve-0.1.063-linux-amd64.tar.gz) | 配合上方 `install.sh` 自动安装至 `~/.local/reeve.app` 并注册桌面菜单 |

---

## 支持的模型提供商、本机 Agent CLI 与 Magpie 接入

Reeve 坚持 **BYOK / BYOA（自带密钥与本机订阅，零厂商锁定）**，内置多阶段模型编排器（可为 `plan` / `execute` / `test` 分别指派不同模型）并统一纳管本机 Agent CLI 实时用量与额度窗口：

| 类别 | 内置支持范围（桌面端全量原厂品牌图标） |
| --- | --- |
| **云端与本地模型提供商** | **Claude (Anthropic)**、**OpenAI**、**Google Gemini**、**DeepSeek**、**通义千问 / 百炼（中国 & 国际）**、**Kimi (Moonshot)**、**Z.AI / GLM**、**MiniMax**、**硅基流动 (SiliconFlow)**、**OpenRouter**、**Ollama（本机）** 以及任意 **OpenAI-Compatible 自定义网关** |
| **本机 Agent CLI（ACP / PTY）** | **Claude Code**、**Codex**、**Gemini CLI**、**Antigravity**、**Cursor**、**OpenCode**、**Qwen Code**、**Goose**、**Kimi Code**、**GLM Agent**、**MiniMax Code**、**CodeBuddy**、**Qoder CLI**、**iFlow CLI**、**Trae CLI**、**DimCode**、**Aider**、**GitHub Copilot**、**Cline**、**Devin** |

### Magpie 本地网关快速接入

如果你正在使用 [Magpie](https://usemagpie.ai) 本地 AI 网关，只需安装官方社区 Agent 插件 [`@magpie-community/agent-reeve`](https://github.com/magpie-community/plugins/tree/main/packages/reeve)，即可在 Magpie 中统一管理 Reeve 的默认模型、路由策略与用量统计，无需在 Reeve 内重复配置中转地址和 API Key：

```bash
# 1. 通过 Magpie CLI 一键安装官方社区插件（也可在 Magpie 桌面端「插件 → 发现 → Agent」直接安装 Reeve）
magpie plugin add @magpie-community/agent-reeve

# 2. 启动一次 Reeve 自动生成 ~/.config/reeve/models.json 后，刷新检测即可绑定
magpie agents
```

- **即刻生效与一键回退**：在 Magpie 中打开 Reeve 开关并切换模型后，Reeve 下一轮对话立即生效（无需重启）；关闭开关或切回 Reeve 自身模型后自动清理网关并还原本地默认模型。
- **零明文泄漏**：Reeve 自身的 API Key 始终加密保存在本地密钥库，绝不以明文写入 `models.json`。完整协议与示例见 [官网 Magpie 快速接入文档](https://usereeve.si/zh/docs#magpie) 或 [`@magpie-community/agent-reeve`](https://github.com/magpie-community/plugins/tree/main/packages/reeve)。

---

## 核心能力全景

### 1. Production Agent Harness：多智能体、Worktree 与 OS 沙箱

- **多智能体编排三引擎**：
  - **`/orchestrator`（自动编排器）**：简单问答直答，复杂工程按需动态拉起架构、研发、测试、审查角色协同推进。
  - **`/swarm`（蜂群并行）+ 自动 Git Worktree 隔离**：自动拆解互不重叠分片并为每个 Worker 分配独立 Worktree 分支与非阻塞异步委派；完成后通过 `/worktrees` 一键聚合 Diff、预检冲突并合入无冲突沙箱。
  - **`/teamwork`（团队接力）+ `/board`（实时共享黑板）**：子智能体实时广播 `contract`、`finding`、`handoff`、`risk`，并发同伴下一轮即刻增量感知。
- **Work 空间深度融合独立 CLI 会话与无项目沙箱**：
  - 在工程空间直接新建独立原生 CLI / Shell PTY 会话与一键「Worktree 隔离」；侧边栏支持 **标准（60px）/ 轻量（46px）/ 极简（36px）** 三档卡片密度与 **「按工作树分组」** 视图；对话区右上角配备随右侧面板动态避让的自适应液态玻璃悬浮工具岛。
  - 个人空间作为无项目空间，新建或复制的每个会话自动分配独立随机 UUID v4 工作目录（`sessions/<uuid>`），彻底隔离文件现场。
- **内核级 OS 沙箱、审批、检查点与 Hooks**：
  - 提供 `workspace_write`（推荐）/ `read_only` / `off` 三档 OS 级进程沙箱（macOS Seatbelt / Linux `bwrap` + Landlock / Windows）与独立 `allowNetwork` 开关、工作区符号链接防逃逸与 SSRF 校验。
  - 支持「请求批准 / 完全访问」两级工具审批、每轮自动文件快照（`/checkpoints` & `/rollback`）、**11 事件生命周期 Hooks**（`PreToolUse` / `PostToolUse` / `PreCompact` / `Notification` 等）、**双向 MCP（Client + 18 工具 Server）** 与内置 `reeve eval` 确定性评测闭环。

<div align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/sandbox-settings-dark.webp" />
  <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/sandbox-settings-light.webp" />
  <img src="https://usereeve.si/assets/shots/sandbox-settings-dark.webp" alt="Reeve OS 级安全沙箱与两级工具权限设置" width="92%" />
</picture>
</div>

---

### 2. 设计契约审计与浏览器审查（Design Studio 重画布已归档）

原独立全屏 Design Studio 重画布界面已按 D1 决策归档下线，当前工作台保留轻量工程级设计护栏：

- **项目级 Design DNA**：将色彩、字号、圆角与设计原则固化至 `.reeve/DESIGN.md` 与 `.reeve/design-tokens.json`，通过 `GET/PUT /api/projects/{projectId}/design/dna` 读写。
- **WCAG 2.1 设计系统审计**：通过 `GET/POST /api/projects/{projectId}/design/audit` 与浏览器审查工具检查字号可读性、对比度及多端视口预览一致性，防止界面风格漂移。

<div align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/design-board-dark.webp" />
  <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/design-board-light.webp" />
  <img src="https://usereeve.si/assets/shots/design-board-dark.webp" alt="Reeve 全屏 Design Studio 无限画布" width="92%" />
</picture>
</div>

---

### 3. 跨项目双向闭环看板与 LoopForge 2D 自动化画布

- **模型与跨项目全局看板双向闭环**：
  - 「待开始 / 进行中 / 待验收 / 已完成」四列任务 DAG 看板，顶部提供带计数的横向**项目筛选胶囊**及 `有 QA` / `待审批` 状态筛选；卡片显性化高亮 **`QA 待回答`**、**`待审批`**、**`执行出错`** 与执行设备徽章。
  - 「新增待办」提供带品牌图标的分组代理选择器（原生 CLI / ACP / 模型）与设备绑定，支持 **`存入待办`** 与 **`创建并开始`**；任务交付后由 `update_board_lane` 自动流转至「待验收」，提供一键 **`通过`** / **`打回`** 闭环；「新建项目」支持从 Git URL 直接安全克隆。
- **LoopForge 2D 自动化流程画布**：
  - 四端口贝塞尔连线、自然语言 AI 一键生成流程图、节点单步试跑、测试未通过自动沿虚线回边返工、人工审批门与标准 **5 段 Cron** 定时巡检。

<table>
  <tr>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/kanban-dark.webp" />
        <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/kanban-light.webp" />
        <img src="https://usereeve.si/assets/shots/kanban-dark.webp" alt="Reeve 跨项目四列任务 DAG 看板" width="100%" />
      </picture>
    </td>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/loopforge-dark.webp" />
        <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/loopforge-light.webp" />
        <img src="https://usereeve.si/assets/shots/loopforge-dark.webp" alt="Reeve LoopForge 2D 自动化画布" width="100%" />
      </picture>
    </td>
  </tr>
</table>

---

### 4. Aide 个人空间、原生 GenUI、11 国语言与远程协同

- **Aide 个人空间**：集成**每日简报（Briefing）**、**灵感火花（Sparks）**、多模态**知识库与力导向交互式知识图谱（Knowledge Graph）**及**媒体图库（支持视频）**；成熟想法一键「以此新建工作项目…」携带上下文落地代码仓。
- **零 WebView 原生生成式 UI（`render_ui`）与三联算力票据（`/bill`）**：
  - 对话流原生渲染 KPI 磁贴、折线/柱状/面积/环形图、可排序表格、对比卡、时间线与核对清单（内置 5 套预设与可扩展 `genui-style` 风格包）；
  - `/bill` 一键生成 2x Retina 冲孔三联算力票据海报，支持浅/深色切换、`USD ($)` / `CNY (¥)` 换算与每日账单 CSV 导出。
- **11 国语言无重启热切换**：在「设置 → 通用 → 语言与地区」支持「自动（系统默认）」+ **简体中文、繁體中文、English、日本語、한국어、Deutsch、Français、Español、Português、Italiano、Русский** 11 语种即时生效（不影响 AI 回复语言）。
- **Apple 原生液态玻璃与桌面伴侣**：默认全高悬浮侧栏，内置 **6 套双模式渐变主题** + **动态画布壁纸库**；支持 macOS 菜单栏胶囊、刘海灵动岛与边缘贴靠灵动球（Pet Orb）实时偷看进度与全屏自动避让。
- **独立全屏「扩展」工作区（`/plugins`）与独立「用量统计」弹窗（`/usage`）**：插件、Skills、MCP 与全量用量统计各归其位，零干扰主舞台。
- **局域网 / Tailscale 远程协同（`/mobile`）**：在「设置 → 移动端与远程」开启安全监听，通过 5 分钟单次 6 位配对码或二维码接入手机浏览器远程控制台，随时查看焦点、审批高危工具或一键急停（原生 iOS / Android 伴侣客户端正在打磨中，敬请期待）。

---

### 5. 全栈宿主机工程工具箱

右侧与底部零切屏集成全栈原生工程面板：
- **代码与版本控制**：版本乐观锁代码编辑器、原生 LSP（`gopls` / `tsserver` / `clangd`）与跨语言 `ast_grep`、多分支可视化 **Git Graph 提交图谱**、**GitHub / GitLab PR & MR 审阅**与 Worktree 沙箱管理；
- **终端与文档预览**：多标签持久化 PTY 终端（支持 `Ctrl+B` 无损转后台托管）、统一外部 CLI 会话历史同步与全文搜索、办公文档 / PDF / Mermaid 图表统一原生预览；
- **浏览器与桌面控制**：Chrome CDP 自动化浏览器（Browser Use）、跨 macOS / Windows / Linux 零 CGO 桌面无障碍控制（Computer Use + 画中画观察窗）与原生区域/窗口截屏（`⌘⇧S`）。

---

## 插件生态 v2、官方 CLI、AI Skills 与社区投稿

Reeve 拥有安全隔离、零 WebView 的原生声明式插件生态，**内置 88 款官方插件与扩展**（`79` 款 `worker` 工具套件含 Aide 个人连接器、`1` 款 `config` 配置插件、`6` 套 `theme` 双模式渐变主题、`2` 套 `genui-style` 生成式 UI 风格插件，另有声明式 `aide-avatar` 扩展协议，当前内置 `0` 款；完整源码见 [`MokitaStark/reeve-plugins`](https://github.com/MokitaStark/reeve-plugins)），支持 Worker 插件 OS 级沙箱强制隔离、第三方 **`npm:` 包安装与构建审批**、权限风险预审批、`SHA-256` 完整性校验与原子回滚。

### 1. 一键安装官方插件编写 AI Skills（推荐）

适用于 **Reeve**、**Claude Code**、**Codex**、**Gemini CLI**、**Cursor** 与 **Antigravity**：

```bash
# 一键安装全部 Reeve 官方插件与主题开发技能
npx skills add MokitaStark/reeve-releases

# 也可按需单独安装指定技能
npx skills add MokitaStark/reeve-releases --skill reeve-plugin-dev
npx skills add MokitaStark/reeve-releases --skill reeve-theme-dev
```

> **在 Reeve 桌面端图形化安装**：按 `/plugins` 打开全屏 **「扩展 → Skills → 命令安装」**，输入 `MokitaStark/reeve-releases` 即可自动导入启用：

| 官方技能名称 | 适用场景与核心能力 | 技能文档直达 |
| --- | --- | --- |
| **`reeve-plugin-dev`** | 编写 `worker` 工具插件、`config` 配置插件、**7 大原生界面插槽（Plugin Slots）**、统一 `manifest.auth` / `configSchema` / `dependencies`、双语 `locale/`、`previews/`、`reeve plugin verify` 校验、`plugins/_shared/http.mjs` 与 `registry.json` | [SKILL.md](skills/reeve-plugin-dev/SKILL.md) · [插槽 UI 字典](skills/reeve-plugin-dev/references/plugin-slots-ui.md) · [市场与安全规范](skills/reeve-plugin-dev/references/marketplace-and-security.md) |
| **`reeve-theme-dev`** | 设计并校验 `kind: "theme"` 液态玻璃渐变主题插件（20 令牌），以及 `kind: "genui-style"` 对话生成式 UI 视觉风格插件 | [SKILL.md](skills/reeve-theme-dev/SKILL.md) · [GenUI 风格规范](skills/reeve-theme-dev/references/genui-style-plugins.md) |
| **`reeve-aide-avatar-dev`** | 设计并校验 `kind: "aide-avatar"` 纯声明式 Aide Bot 半身像形象扩展插件（双姿态 8 态与 3 种单 Bot 固定画风） | [SKILL.md](skills/reeve-aide-avatar-dev/SKILL.md) |

### 2. 零代码方式：在 Reeve「创造模式（`/create`）」中对话写插件

在输入框键入 **`/create`**，用自然语言描述想要的工具或界面挂件，智能体会自动查阅插槽协议、编写代码、执行 `slotVerification` 逐槽渲染自检并热挂载至当前工作台。

### 3. 开发者工作流：官方 `reeve plugin` CLI 与 5 套入门模板

```bash
reeve plugin create my-plugin --template worker   # 支持 worker / slot / config / theme
reeve plugin verify ./my-plugin --json            # 静态审计清单、双语/预览图/依赖、安全规范与 UTF-8 SHA-256
reeve plugin link ./my-plugin --scope @reeve      # 开发态链接至本机 Reeve 并监听源码自动热重载
reeve plugin inspect my-plugin --json             # 查看已安装插件状态、权限、SHA-256 与来源
reeve plugin logs my-plugin --follow              # 实时追踪 Worker 200 条脱敏日志环
reeve plugin reload my-plugin                     # 重同步开发态源码并无中断热重载 Worker
```

完整规范见 [**《Reeve 插件与主题开发完整指南》**](docs/plugin-development.md)，可直接基于本仓库 `examples/plugins/` 下的 **5 套官方模板**起步：

| 插件形态 | 清单 `kind` | 核心结构与能力说明 | 官方入门模板 |
| --- | --- | --- | --- |
| **工具与动态插槽插件** | `"worker"` | `reeve.plugin.json` + 零依赖 `index.mjs`（兼容 Bun / Node >= 20），通过 `stdin/stdout` JSON-Line 导出 `tools` 与动态 `slots` | [quick-starter](examples/plugins/quick-starter/README.md) · [slot-starter](examples/plugins/slot-starter/README.md) · [config-starter](examples/plugins/config-starter/README.md) |
| **静态配置与插槽插件** | `"config"` | 仅需 `reeve.plugin.json`（`tools: []`，零子进程开销），适合分发内置 `skills`、静态快捷按钮条或 SVG 装饰卡片 | 见 [开发指南 §五](docs/plugin-development.md#五原生声明式插件槽plugin-slots--7-大挂载位) |
| **液态玻璃渐变主题** | `"theme"` | 纯声明式 JSON 定义 `themes[].light / dark` 共 20 个色彩与渐变光晕令牌，在「设置 → 外观」热切换 | [theme-starter](examples/plugins/theme-starter/README.md) |
| **生成式 UI 视觉风格** | `"genui-style"` | 纯声明式 JSON 定义 `render_ui` 圆角、密度、图表曲线与双模式 8 色色板，跨桌面与移动端同步生效 | [genui-style-starter](examples/plugins/genui-style-starter/README.md) |

> **7 大原生插槽挂载位**：`conversation.composer.dock` · `conversation.header.utilities` · `main` · `sidebar.nav` · `right_panel` · `conversation.starter` · `conversation.message.footer`（22 种 `PluginUINode` 原生组件 + 安全清洗 `.svg` + 6 种交互 Action）。

#### 插件开发四条黄金守则

1. **严禁污染 `stdout`，善用 `ctx.effect` 自动回收**：Worker 通过 `stdin/stdout` 单行 JSON-Line 通信，禁止调用 `console.log`（诊断写入 `console.error` 进入脱敏日志环）；使用 `ctx.effect` / `ctx.onDispose` 注册资源，停用或重载时按 LIFO 逆序自动清理。
2. **官方内置零 `node_modules`，第三方支持独立仓库分发**：88 款官方插件保持零依赖离线极速（20 MB 上限）；社区与团队插件支持通过外部 GitHub 仓库或私有 `registry.json` 分发，安装前经权限风险分级弹窗审批与 `SHA-256` 校验，Worker 运行时受 OS 级沙箱约束。
3. **声明式权限、授权、配置与依赖契约**：纯查询工具如实标注 `"readOnly": true`；接入云服务优先声明 `manifest.auth`（统一 OAuth 2.0 PKCE / CLI 会话 / 凭据保险箱）；通过 `configSchema` 自动生成原生配置表单，通过 `manifest.dependencies` 声明跨插件 SemVer 依赖。
4. **路径防穿越、凭据脱敏与静态媒体安全**：文件 I/O 严格限定在 `context.project.rootPath` 且防符号链接逃逸；外部鉴权请求设置 `redirect: 'error'`；双语 `locale/*.json`、插件包内说明文件（如 `DETAIL.md`）与 `previews/` 均为零执行静态加载。

### 4. 社区投稿：无需迁移源码，仅提交外部仓库 JSON 即可上架与上墙

开发者可将插件托管在自己的独立 GitHub 仓库中，向 [`MokitaStark/reeve-plugins`](https://github.com/MokitaStark/reeve-plugins) 发起轻量 JSON PR（在 `registry.json` 追加外部插件条目，或在 `community-registries.json` 登记独立第三方市场源），桌面端插件市场与 [官网贡献墙](https://usereeve.si/zh/plugins#contributors) 将自动解析图标、清单并将作者头像与插件关联上墙。详见 [官网外部仓库投稿指南](https://usereeve.si/zh/docs#plugin-dev)。

---

## 核心斜杠指令与快捷键速查

| 指令 / 快捷键 | 分类 | 说明 |
| --- | --- | --- |
| `/orchestrator` | 编排 | 自动编排器：简单问答直答，复杂工程按需创建角色并多阶段委派 |
| `/swarm` | 并发 | 蜂群并行：拆解互不重叠分片，自动为每个 Worker 分配独立 Git Worktree 沙箱 |
| `/teamwork` | 协同 | 团队接力：按「方案设计 → 核心实现 → 交叉审查与测试验收」推进 |
| `/board` | 黑板 | 查看实时共享协作黑板（`contract` / `finding` / `handoff` / `risk`） |
| `/worktrees` | 沙箱 | 查看单沙箱与聚合 Diff、执行冲突预检、一键仅合入无冲突沙箱 |
| `/grill-me` | 访谈 | 只读深度访谈模式：写代码前通过结构化追问对齐需求与架构边界 |
| `/checkpoints` · `/rollback` | 回滚 | 查阅每轮自动文件快照，执行冲突感知差异预览与安全回滚 |
| `/compact` | 上下文 | 压缩长对话上下文，生成历史分界摘要卡 |
| `/create` | 扩展 | 创造模式：自然语言生成原生插件或主题，自检后热挂载 |
| `/plugins` · `/usage` | 工作区 | 直达全屏「扩展」工作区（插件 / Skills / MCP）或独立「用量统计」弹窗 |
| `/bill` | 票据 | 生成单轮或整场对话的 2x Retina 三联冲孔算力票据海报 |
| `/mobile` | 远程 | 开启局域网 / Tailscale 远程协同配对码与移动端控制台 |
| `/screenshot` · `⌘⇧S` | 捕获 | 原生区域截屏、自动避让主窗全屏快照或指定应用窗口离屏快照 |
| `Ctrl+B` | 终端 | 将运行中的命令无损转为后台持久化托管任务，结束后自动抓检查点 |

---

## 3 步快速上手

1. **连接模型、纳管本机 CLI 或接入 Magpie**：
   - 打开 Reeve，按 `⌘,`（Windows / Linux `Ctrl+,`）进入 **「设置 → 提供商」** 配置 API Key 或扫描纳管本机 Agent CLI；
   - 若使用 Magpie 网关，直接执行 `magpie plugin add @magpie-community/agent-reeve` 一步接管模型路由。
2. **在个人空间、工程项目或 Design Studio 发起协作**：
   - 直接在左侧 **「个人空间」**（每个会话独立 UUID 沙箱目录）开聊与沉淀知识图谱，或打开 / 从 Git URL 克隆本地项目；
   - 选择 `/orchestrator`、`/swarm`、`/teamwork` 或切换到全屏 **Design Studio** 探索界面方案。
3. **审阅、验收、安全合入与远程审批**：
   - 借助右上角悬浮工具岛一键展开代码编辑器、Git Graph、PR 审阅、PTY 终端与浏览器；通过 `/worktrees` 合入无冲突沙箱、在跨项目看板一键「通过 / 打回」，或扫码连接 `/mobile` 远程审批。

---

## Ed25519 数字签名校验与免限流更新

- **Ed25519 离线签名防篡改**：每次发布的平台更新清单（`update-<target>.json`）、全量安装包与校验和文件（`SHA256SUMS` / `SHA256SUMS.sig`）均经离线私钥签名，公开验证公钥固定于公开仓库根目录的 [`update.pub`](update.pub)（主仓库源位于 `distribution/update.pub`）。
- **免限流应用内自动更新**：桌面端内置自研更新管理器（「设置 → 应用更新」及侧栏底栏更新卡），直连静态签名资产规避 GitHub API 速率限制，支持稳定版与 Beta 通道平滑升级，并在每次升级替换前自动热备份本地 SQLite 数据库。

---

## 官方生态仓库导航

| 仓库 | 定位与内容 |
| --- | --- |
| [`MokitaStark/reeve-releases`](https://github.com/MokitaStark/reeve-releases) | 官方跨平台签名安装包发布中心、一键安装脚本、验签公钥、插件开发手册、AI Skills 与 5 套脚手架模板 |
| [`MokitaStark/reeve-plugins`](https://github.com/MokitaStark/reeve-plugins) | 88 款官方内置插件与主题源码、`registry.json` 官方市场索引与社区外部仓库投稿入口 |
| [`@magpie-community/agent-reeve`](https://github.com/magpie-community/plugins/tree/main/packages/reeve) | Magpie 官方社区 Agent 插件，实现模型路由自动同步与一键回退 |
| [`MokitaStark/reeve-site`](https://github.com/MokitaStark/reeve-site) | Reeve 官方网站（[`https://usereeve.si`](https://usereeve.si)）11 国语言静态站源码 |
