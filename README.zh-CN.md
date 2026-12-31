<div align="center">

<p>
  <a href="README.md">English</a> · <strong>简体中文</strong>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo/reeve-logo-dark.png" />
  <source media="(prefers-color-scheme: light)" srcset="assets/logo/reeve-logo.png" />
  <img src="assets/logo/reeve-logo.png" alt="Reeve" width="380" />
</picture>

# Reeve

### 原生多智能体工程工作台、CLI、移动端与自建个人云站

<p>
  <a href="https://github.com/MokitaStark/reeve-releases/releases/latest"><img src="https://img.shields.io/badge/release-v0.1.064-2563eb?style=flat-square" alt="Latest Release v0.1.064" /></a>
  <a href="https://usereeve.si/?lang=zh"><img src="https://img.shields.io/badge/website-usereeve.si-18181b?style=flat-square" alt="Official Website" /></a>
  <a href="https://github.com/MokitaStark/reeve-plugins"><img src="https://img.shields.io/badge/plugins-88%20built--in-059669?style=flat-square" alt="88 Official Plugins" /></a>
  <img src="https://img.shields.io/badge/platform-macOS%20%7C%20Windows%20%7C%20Linux%20%7C%20iOS%20%7C%20Android-52525b?style=flat-square" alt="Cross-platform" />
  <img src="https://img.shields.io/badge/languages-11%20locales-7c3aed?style=flat-square" alt="11 Languages" />
  <a href="update.pub"><img src="https://img.shields.io/badge/signature-Ed25519%20Verified-0d9488?style=flat-square" alt="Ed25519 Verified" /></a>
</p>

<p>
  <a href="https://usereeve.si/?lang=zh"><strong>官方网站</strong></a> ·
  <a href="https://github.com/MokitaStark/reeve-releases/releases/latest"><strong>下载安装包</strong></a> ·
  <a href="https://usereeve.si/zh/docs/?lang=zh"><strong>使用文档</strong></a> ·
  <a href="https://usereeve.si/zh/plugins/?lang=zh"><strong>插件生态</strong></a> ·
  <a href="#magpie-本地网关快速接入"><strong>Magpie 接入</strong></a> ·
  <a href="CHANGELOG.md"><strong>更新日志</strong></a> ·
  <a href="https://github.com/MokitaStark/reeve-releases/issues"><strong>问题反馈</strong></a>
</p>

<br />

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/team-zh-dark.webp" />
  <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/team-zh-light.webp" />
  <img src="https://usereeve.si/assets/shots/team-zh-dark.webp" alt="Reeve 原生多智能体工作台实机界面" width="100%" />
</picture>

</div>

---

**Reeve** 是内置于 **纯 Go 原生桌面（零 Electron）** 中的**生产级多智能体工程工作台（Multi-Agent Harness）**，并配套**独立 CLI**、**原生 iOS / Android / watchOS 客户端**与自建个人云站 **`Reeve Station`**。它在同一工作区内将**云端模型 API、PLAN 订阅与本机 Agent CLI（ACP / PTY）同权混编**，把**多智能体并发与 Git Worktree 沙箱**、**OS 级进程隔离**、**跨项目双向闭环看板**、**Aide 个人知识空间**、**自动化任务**以及 **88 款官方原生插件**融为一体——让每一个智能体的行动都有边界、可观测、可验证、可回滚。

桌面安装包已完整内置原生 Go 后台守护引擎与本地 SQLite 数据库（`SchemaVersion = 9`），**零外部运行时依赖，安装后开箱即用**。

| 原生性能与跨端架构 | OS 级纵深隔离 | 模型与 CLI 无锁定 | 生态与国际化 |
| --- | --- | --- | --- |
| 原生 Go 桌面（零 Electron，稳态帧构建 `< 1ms`）<br>配套原生 iOS / Android / CLI / `Reeve Station` | macOS Seatbelt / Linux `bwrap` + Landlock / Windows Job Object 进程约束（默认 fail-closed） | 11 款内置模型提供商 + PLAN 订阅 + 自定义网关<br>17+ 款本机 ACP 编码智能体 | **88 款**官方内置插件与主题（5 类扩展 / 7 大原生插槽）<br>客户端内置 **11 国语言**即时热切换 |

> **关于公开门户**：[`MokitaStark/reeve-releases`](https://github.com/MokitaStark/reeve-releases) 是 Reeve 的**官方公开发布与开发者门户**，提供跨平台 Ed25519 签名桌面安装包、独立 CLI 二进制、一键安装脚本、验签公钥 [`update.pub`](update.pub)、官方插件开发 AI Skills、开发手册与 5 套可运行脚手架模板。

---

## 目录

- [一键验签安装与全平台下载](#一键验签安装与全平台下载)
- [支持的模型提供商、PLAN 订阅、ACP 智能体与 Magpie 接入](#支持的模型提供商plan-订阅acp-智能体与-magpie-接入)
- [核心能力全景](#核心能力全景)
  - [1. Production Agent Harness：多智能体、Worktree 与 OS 沙箱](#1-production-agent-harness多智能体worktree-与-os-沙箱)
  - [2. 跨项目双向闭环看板与自动化巡检](#2-跨项目双向闭环看板与自动化巡检)
  - [3. Aide 个人空间、原生移动端与 Reeve Station 跨端协同](#3-aide-个人空间原生移动端与-reeve-station-跨端协同)
  - [4. 全栈宿主机工程工具箱](#4-全栈宿主机工程工具箱)
- [插件生态 v2、官方 CLI、AI Skills 与社区投稿](#插件生态-v2官方-cliai-skills-与社区投稿)
- [核心斜杠指令与快捷键速查](#核心斜杠指令与快捷键速查)
- [3 步快速上手](#3-步快速上手)
- [更新签名校验与数据库快照安全](#更新签名校验与数据库快照安全)
- [官方生态仓库导航](#官方生态仓库导航)

---

## 一键验签安装与全平台下载

Reeve 提供跨平台**宿主机环境诊断与一键安装脚本**：自动识别操作系统与芯片架构、检测本机可选工具链（Git / Ripgrep / Node / Bun / Chrome / 外部编码 CLI），校验发布清单与归档完整性并完成安装。

- **当前最新版本**：**`v0.1.064`**（[查看完整更新日志](CHANGELOG.md) · [GitHub Releases](https://github.com/MokitaStark/reeve-releases/releases/latest) · [Gitee 国内镜像 Releases](https://gitee.com/mokitaCheng/reeve-releases/releases)）

### 方式一：命令行一键验签安装桌面端（推荐）

#### macOS（Apple Silicon M1–M4）与 Linux（x86_64）

```bash
# 默认 GitHub 官方源（离线 Ed25519 签名校验）
curl -fsSL https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.sh | sh

# 国内网络可使用自动回退或 Gitee 镜像源（同样强制 Ed25519 验签）
curl -fsSL https://gitee.com/mokitaCheng/reeve-releases/raw/main/install.sh | REEVE_SOURCE=gitee sh
```

进阶选项：

```bash
# 指定下载源（auto：优先 GitHub，失败自动切换 Gitee / github / gitee）
curl -fsSL https://gitee.com/mokitaCheng/reeve-releases/raw/main/install.sh | sh -s -- --source auto

# 自动通过系统包管理器（brew / apt / dnf / pacman）补齐缺失推荐工具后安装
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

### 方式二：直接下载官方签名桌面安装包（`v0.1.064`）

| 平台与架构 | 官方安装包直链（`v0.1.064`） | 安装说明 |
| --- | --- | --- |
| **macOS**（Apple Silicon `arm64`，macOS 13+） | [**`reeve-0.1.064-arm64.dmg`**](https://github.com/MokitaStark/reeve-releases/releases/download/desktop-v0.1.064/reeve-0.1.064-arm64.dmg) | 打开 `.dmg` 将 `Reeve.app` 拖入「应用程序」即可运行 |
| **Windows**（64 位 `x64`） | [**`reeve-setup-0.1.064-amd64.exe`**](https://github.com/MokitaStark/reeve-releases/releases/download/desktop-v0.1.064/reeve-setup-0.1.064-amd64.exe) | 双击运行安装向导，自动创建桌面与开始菜单快捷方式 |
| **Windows**（骁龙 / Surface `ARM64`） | [**`reeve-setup-0.1.064-arm64.exe`**](https://github.com/MokitaStark/reeve-releases/releases/download/desktop-v0.1.064/reeve-setup-0.1.064-arm64.exe) | 原生 ARM64 安装程序，双击安装即用 |
| **Linux**（64 位 `x86_64`） | [**`reeve-0.1.064-linux-amd64.tar.gz`**](https://github.com/MokitaStark/reeve-releases/releases/download/desktop-v0.1.064/reeve-0.1.064-linux-amd64.tar.gz) | 配合上方 `install.sh` 自动安装至 `~/.local/reeve.app` 并注册桌面菜单 |

### 方式三：安装独立命令行工具（Standalone CLI，免装桌面端）

适用于终端工作流、CI 流水线或 Linux 服务器端独立运行：

```bash
# macOS / Linux（HTTPS + SHA-256 校验）
curl -fsSL https://raw.githubusercontent.com/MokitaStark/reeve-releases/main/install-cli.sh | sh
```

```powershell
# Windows PowerShell（HTTPS + SHA-256 校验）
irm https://raw.githubusercontent.com/MokitaStark/reeve-releases/main/install-cli.ps1 | iex
```

---

## 支持的模型提供商、PLAN 订阅、ACP 智能体与 Magpie 接入

Reeve 坚持 **BYOK / BYOA（自带密钥与本机订阅，零厂商锁定）**，内置多阶段模型编排器（可为规划、执行、测试分别指派不同模型或 CLI 智能体）并统一查看额度窗口：

| 类别 | 内置支持范围（桌面端全量原厂品牌图标） |
| --- | --- |
| **云端与本地模型 API** | **Claude (Anthropic)**、**OpenAI**、**Google Gemini**、**DeepSeek**、**通义千问 / 百炼（中国 & 国际）**、**Kimi (Moonshot)**、**Z.ai / GLM**、**MiniMax**、**硅基流动 (SiliconFlow)**、**OpenRouter**、**Ollama（本机）** 以及任意 **OpenAI-Compatible 自定义网关** |
| **PLAN 订阅直连** | 支持在「设置 → 提供商 → PLAN」通过浏览器 OAuth 登录或套餐专用密钥同步 **ChatGPT**、**GitHub Copilot**、**Kimi Coding Plan**、**Qwen**、**OpenCode** 等订阅额度模型 |
| **本机 ACP 编码智能体** | **Claude Code**、**Codex**、**Antigravity CLI**、**Cursor**、**OpenCode**、**Qwen Code**、**Goose**、**Kimi Code**、**GLM Agent**、**MiniMax Code**、**CodeBuddy Code**、**Qoder CLI（国际版 / 国内版）**、**iFlow CLI**、**TRAE CLI / Trae Agent**、**DimCode** 及官方 ACP Registry / 自定义命令 |

### Magpie 本地网关快速接入

如果你正在使用 [Magpie](https://usemagpie.ai) 本地 AI 网关，安装社区插件 [`@magpie-community/agent-reeve`](https://github.com/magpie-community/plugins/tree/main/packages/reeve) 后即可在 Magpie 中统一管理 Reeve 的默认模型与路由策略，无需在 Reeve 内重复填写中转地址和 API Key：

```bash
# 1. 通过 Magpie CLI 安装社区插件（也可在 Magpie 桌面端「插件 → 发现 → Agent」直接安装 Reeve）
magpie plugin add @magpie-community/agent-reeve

# 2. 启动一次 Reeve 生成 ~/.config/reeve/models.json 后，刷新检测即可绑定
magpie agents
```

- **即刻生效与一键回退**：在 Magpie 中打开 Reeve 开关并切换模型后，下一轮对话立即生效；关闭开关后自动清理 `gateway:` 前缀只读模型并还原本地默认配置。
- **零明文泄漏**：Reeve 自身的 API Key 始终使用 AES-GCM 加密保存在本地凭据库，绝不以明文写入 `models.json`。详见 [官网模型与网关接入文档](https://usereeve.si/zh/docs/?lang=zh#connect-models) 或 [`@magpie-community/agent-reeve`](https://github.com/magpie-community/plugins/tree/main/packages/reeve)。

---

## 核心能力全景

### 1. Production Agent Harness：多智能体、Worktree 与 OS 沙箱

- **多智能体编排三引擎**：
  - **`/orchestrator`（自动编排器）**：简单问答直答，复杂工程按需动态拉起架构、研发、测试、审查角色协同推进。
  - **`/swarm`（蜂群并行）+ 自动 Git Worktree 隔离**：自动拆解互不重叠分片并为每个 Worker 分配独立 Worktree 分支与非阻塞异步委派；完成后通过 `/worktrees` 聚合 Diff、预检冲突并安全合入。
  - **`/teamwork`（团队接力）+ `/board`（实时共享黑板）**：子智能体实时广播 `contract`、`finding`、`handoff`、`risk`，并发同伴下一轮即刻增量感知。
- **右侧常驻多标签工作面板与隔离工作区**：
  - 对话区旁常驻右侧标签页面板，一键并排打开子智能体拓扑与泳道、文件树、Git 变更、项目看板、会话检视与一体化浏览器；个人无项目会话自动分配独立 UUID 工作目录（`sessions/<uuid>`）隔离文件现场。
- **内核级 OS 沙箱、审批、检查点与 Hooks**：
  - 提供 `workspace_write`（推荐）/ `read_only` / `off` 三档 OS 级进程沙箱（macOS Seatbelt / Linux `bwrap` + Landlock / Windows Job Object 进程与令牌约束，默认 fail-closed）与独立 `allowNetwork` 开关、工作区符号链接防逃逸与 SSRF 校验。
  - 支持「请求批准 / 完全访问」两级工具审批、每轮自动文件快照（`/checkpoints` & `/rollback`）、生命周期 **Hooks**（`PreToolUse` / `PostToolUse` / `PostToolUseFailure` 等）与双向 **MCP**。

<table>
  <tr>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/work-zh-dark.webp" />
        <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/work-zh-light.webp" />
        <img src="https://usereeve.si/assets/shots/work-zh-dark.webp" alt="Reeve 工作台与右侧多标签工程面板" width="100%" />
      </picture>
    </td>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/sandbox-write-zh-dark.webp" />
        <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/sandbox-write-zh-light.webp" />
        <img src="https://usereeve.si/assets/shots/sandbox-write-zh-dark.webp" alt="Reeve OS 级安全沙箱与工具执行权限设置" width="100%" />
      </picture>
    </td>
  </tr>
</table>

---

### 2. 跨项目双向闭环看板与自动化巡检

- **模型与项目看板双向闭环**：
  - 「待开始 / 进行中 / 待验收 / 已完成」四列无外边框任务看板，支持按项目与 `有 QA` / `待审批` 状态筛选；卡片清晰展示执行载体、分支、模型徽标与异常提醒。
  - 任务交付后通过 `update_board_lane` 自动流转至「待验收」，提供一键 **`通过`** / **`打回`** 闭环。
- **LoopForge 自动化与定时巡检**：
  - 支持标准 **5 段 Cron** 定时巡检（如每日性能与单测回归）、事件触发流程、人工审批门以及发布前一键手动回归验收；配合 `Reeve Station` 可在合盖离机后持续按计划运行。

<table>
  <tr>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/daily-zh-dark.webp" />
        <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/daily-zh-light.webp" />
        <img src="https://usereeve.si/assets/shots/daily-zh-dark.webp" alt="Reeve 定时自动化巡检任务" width="100%" />
      </picture>
    </td>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/manual-zh-dark.webp" />
        <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/manual-zh-light.webp" />
        <img src="https://usereeve.si/assets/shots/manual-zh-dark.webp" alt="发布前回归与自动化验收记录" width="100%" />
      </picture>
    </td>
  </tr>
</table>

---

### 3. Aide 个人空间、原生移动端与 Reeve Station 跨端协同

- **Aide 个人空间**：集成多联系人/群聊、**每日简报（Briefing）**、**灵感火花（Sparks）**、多模态知识库与媒体资料库；支持通过 **WorkBridge** 将成熟方案携带上下文直接派发至工程项目，并支持跨项目跟进唤醒会话。
- **零 WebView 原生生成式 UI（`render_ui`）与三联算力票据（`/bill`）**：对话流原生渲染 KPI 磁贴、多序列图表、可排序表格与核对清单；`/bill` 一键生成 2x Retina 算力票据海报并支持 CSV 账单导出。
- **11 国语言无重启热切换与液态玻璃桌面伴侣**：客户端内置 **简体中文、繁體中文、English、日本語、한국어、Deutsch、Français、Español、Português、Italiano、Русский** 11 种界面语言即时切换；支持菜单栏胶囊、macOS 灵动岛与桌面伴宠实时查看进度。
- **原生移动端（iOS / Android / watchOS）与自建 `Reeve Station`**：
  - 原生 iOS 与 Android 客户端共享 Go 移动核心（`packages/mobilecore`），配合 watchOS 腕上状态投影，支持局域网、Tailscale 与 HTTPS 多通道自动选路容灾；
  - 随身审阅 Work / Aide 对话、代码 Diff、触控终端与 HEVC / H.264 硬件解码远控桌面（支持可选 JPEG 兼容模式）；多端审批通过 CAS 乐观锁保证唯一生效，在远控或 Aide 专属云电脑中点击 **「接管 / 解除接管（Take over）」** 即可随时中断自动操控并转为人工接手。

<table>
  <tr>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/aide-zh-dark.webp" />
        <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/aide-zh-light.webp" />
        <img src="https://usereeve.si/assets/shots/aide-zh-dark.webp" alt="Aide 个人空间与双形态摘要视图" width="100%" />
      </picture>
    </td>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/devices-zh-dark.webp" />
        <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/devices-zh-light.webp" />
        <img src="https://usereeve.si/assets/shots/devices-zh-dark.webp" alt="跨设备多通道协同与 Reeve Station 拓扑" width="100%" />
      </picture>
    </td>
  </tr>
</table>

---

### 4. 全栈宿主机工程工具箱

右侧标签页面板零切屏集成全栈原生工程工具：
- **代码与版本控制**：版本乐观锁代码编辑器、原生 LSP（`gopls` / `tsserver` / `clangd`）与跨语言 `ast_grep`、多分支 **Git 提交历史与安全快照**、**GitHub / GitLab PR & MR 审阅**及 Worktree 沙箱管理；
- **终端、语音与文档预览**：多标签持久化 PTY 终端（`Ctrl+B` 无损转后台托管）、停靠式多协议实时语音面板（支持 Barge-in 打断）、外部 CLI 历史全文检索、办公文档 / PDF / Mermaid 原生预览；
- **一体化浏览器与独立桌面控制**：右侧顶栏一等标签原生浏览器（Omnibox 智能识别 + Chrome CDP 自动化）、权限隔离的独立 Computer Use 辅助进程（加画中画观察窗）与区域/窗口截屏（`⌘⇧S`）。

---

## 插件生态 v2、官方 CLI、AI Skills 与社区投稿

Reeve 拥有安全隔离、零 WebView 的原生声明式插件生态，**内置 88 款官方插件与扩展**（`79` 款 `worker` 工具套件、`1` 款 `config` 配置插件、`6` 套 `theme` 双模式渐变主题、`2` 套 `genui-style` 生成式 UI 风格插件，并完整支持 `aide-avatar` 角色形象声明式扩展协议；完整源码见 [`MokitaStark/reeve-plugins`](https://github.com/MokitaStark/reeve-plugins)），支持 Worker 子进程环境变量白名单隔离、`npm:` 包生命周期脚本审批、权限风险分级预审、`SHA-256` 完整性校验与一键原子回滚。

### 1. 一键安装官方插件编写 AI Skills（推荐）

适用于 **Reeve**、**Claude Code**、**Codex**、**Gemini CLI**、**Cursor** 与 **Antigravity**：

```bash
# 一键安装全部 Reeve 官方插件与主题开发技能
npx skills add MokitaStark/reeve-releases

# 或按需单独安装指定技能
npx skills add MokitaStark/reeve-releases --skill reeve-plugin-dev
npx skills add MokitaStark/reeve-releases --skill reeve-theme-dev
npx skills add MokitaStark/reeve-releases --skill reeve-aide-avatar-dev
```

> **在 Reeve 桌面端图形化安装**：按 `/plugins` 打开独立全屏 **「扩展 → Skills → 命令安装」**，输入 `MokitaStark/reeve-releases` 即可自动导入启用：

| 官方技能名称 | 适用场景与核心能力 | 技能文档直达 |
| --- | --- | --- |
| **`reeve-plugin-dev`** | 编写 `worker` 工具插件、`config` 配置插件、**7 大原生界面插槽（Plugin Slots）**、统一 `manifest.auth` / `configSchema` / `dependencies`、双语 `locale/`、`previews/` 与 `reeve plugin verify` 校验 | [SKILL.md](skills/reeve-plugin-dev/SKILL.md) · [插槽 UI 字典](skills/reeve-plugin-dev/references/plugin-slots-ui.md) · [市场与安全规范](skills/reeve-plugin-dev/references/marketplace-and-security.md) |
| **`reeve-theme-dev`** | 设计并校验 `kind: "theme"` 液态玻璃渐变主题插件（20 令牌），以及 `kind: "genui-style"` 对话生成式 UI 视觉风格插件 | [SKILL.md](skills/reeve-theme-dev/SKILL.md) · [GenUI 风格规范](skills/reeve-theme-dev/references/genui-style-plugins.md) |
| **`reeve-aide-avatar-dev`** | 设计并校验 `kind: "aide-avatar"` 纯声明式 Aide Bot 半身像形象扩展插件（双姿态 8 态与 3 种单 Bot 固定画风） | [SKILL.md](skills/reeve-aide-avatar-dev/SKILL.md) |

### 2. 零代码方式：在「创造模式（`/create`）」中对话写插件

在输入框键入 **`/create`**，用自然语言描述想要的工具或界面挂件，智能体会自动查阅插槽协议、编写代码、执行 `slotVerification` 逐槽渲染自检并热挂载至当前工作台。

### 3. 开发者工作流：官方 `reeve plugin` CLI 与 5 套入门模板

```bash
reeve plugin create my-plugin --template worker   # 支持 worker / slot / config / theme
reeve plugin verify ./my-plugin --json            # 离线校验清单、双语/预览图/依赖、安全规范与 SHA-256
reeve plugin link ./my-plugin --scope @reeve      # 开发态链接至本机 Reeve 并监听源码自动热重载
reeve plugin inspect my-plugin --json             # 查看已安装插件状态、权限、SHA-256 与来源
reeve plugin logs my-plugin --follow              # 实时追踪 Worker 200 条脱敏日志环
reeve plugin reload my-plugin                     # 重同步开发态源码并无中断热重载 Worker
```

完整规范见 [**《Reeve 插件与主题开发完整指南》**](docs/plugin-development.md)，可直接基于 `examples/plugins/` 下的 **5 套官方模板**起步：

| 插件形态 | 清单 `kind` | 核心结构与能力说明 | 官方入门模板 |
| --- | --- | --- | --- |
| **工具与动态插槽插件** | `"worker"` | `reeve.plugin.json` + 零依赖 `index.mjs`（兼容 Bun / Node >= 20），通过 `stdin/stdout` JSON-Line 导出 `tools` 与动态 `slots` | [quick-starter](examples/plugins/quick-starter/README.md) · [slot-starter](examples/plugins/slot-starter/README.md) |
| **静态配置与插槽插件** | `"config"` | 仅需 `reeve.plugin.json`（`tools: []`，零子进程开销），适合分发内置 `skills`、静态快捷按钮条或 SVG 挂件 | [config-starter](examples/plugins/config-starter/README.md) |
| **液态玻璃渐变主题** | `"theme"` | 纯声明式 JSON 定义 `themes[].light / dark` 共 20 个色彩与渐变光晕令牌，支持即时热切换 | [theme-starter](examples/plugins/theme-starter/README.md) |
| **生成式 UI 视觉风格** | `"genui-style"` | 纯声明式 JSON 定义 `render_ui` 圆角、密度、图表曲线与双模式 8 色色板，跨桌面与移动端同步生效 | [genui-style-starter](examples/plugins/genui-style-starter/README.md) |
| **Aide 角色形象扩展** | `"aide-avatar"` | 纯声明式 JSON 定义参数化矢量角色与 `pastel` / `ink` / `night` 三画风调色板，接入 8 态骨骼动画 | [SKILL.md](skills/reeve-aide-avatar-dev/SKILL.md) |

> **7 大原生插槽挂载位**：`conversation.composer.dock` · `conversation.header.utilities` · `main` · `sidebar.nav` · `right_panel` · `conversation.starter` · `conversation.message.footer`（22 种 `PluginUINode` 原生组件 + 安全清洗 `.svg` + 6 种确定性交互 Action）。

### 4. 社区投稿：无需迁移源码，提交外部仓库 JSON 即可上架与上墙

开发者可将插件托管在自己的独立 GitHub 仓库中，向 [`MokitaStark/reeve-plugins`](https://github.com/MokitaStark/reeve-plugins) 发起轻量 JSON PR（在 `registry.json` 追加外部插件条目，或在 `community-registries.json` 登记独立市场源），桌面端插件市场与 [官网贡献墙](https://usereeve.si/zh/plugins/?lang=zh#contributors) 将自动解析清单并将作者与插件关联上墙。详见 [官网插件开发与投稿指南](https://usereeve.si/zh/docs/?lang=zh#plugin-dev)。

---

## 核心斜杠指令与快捷键速查

| 指令 / 快捷键 | 分类 | 说明 |
| --- | --- | --- |
| `/orchestrator` | 编排 | 自动编排器：简单问答直答，复杂工程按需创建角色并多阶段委派 |
| `/swarm` | 并发 | 蜂群并行：拆解互不重叠分片，自动为每个 Worker 分配独立 Git Worktree 沙箱 |
| `/teamwork` | 协同 | 团队接力：按「方案设计 → 核心实现 → 交叉审查与测试验收」推进 |
| `/board` | 黑板 | 查看实时共享协作黑板（`contract` / `finding` / `handoff` / `risk`） |
| `/worktrees` | 沙箱 | 查看单沙箱与聚合 Diff、执行冲突预检、一键合入无冲突沙箱 |
| `/grill-me` | 访谈 | 只读深度访谈模式：写代码前通过结构化追问对齐需求与架构边界 |
| `/checkpoints` · `/rollback` | 回滚 | 查阅每轮自动文件快照，执行冲突感知差异预览与安全回滚 |
| `/compact` | 上下文 | 压缩长对话上下文，生成历史分界摘要卡 |
| `/create` | 扩展 | 创造模式：自然语言生成原生插件或主题，渲染自检后热挂载 |
| `/plugins` · `/usage` | 工作区 | 直达独立全屏「扩展」工作区（插件 / Skills / MCP / Hooks）或「用量统计」弹窗 |
| `/bill` | 票据 | 生成单轮或整场对话的 2x Retina 三联冲孔算力票据海报 |
| `/mobile` | 远程 | 打开移动设备扫码配对弹窗，接入原生 iOS / Android 客户端 |
| `/screenshot` · `⌘⇧S` | 捕获 | 原生区域截屏、自动避让主窗全屏快照或指定应用窗口离屏快照 |
| `Ctrl+B` | 终端 | 将运行中的命令无损转为后台持久化托管任务，结束后自动保存检查点 |

---

## 3 步快速上手

1. **连接模型 API、PLAN 订阅、本机 ACP 智能体或 Magpie 网关**：
   - 打开 Reeve，按 `⌘,`（Windows / Linux `Ctrl+,`）进入 **「设置 → 提供商」** 配置模型 API、登录 PLAN 订阅或接入本机 ACP 智能体；
   - 若使用 Magpie 网关，执行 `magpie plugin add @magpie-community/agent-reeve` 即可同步路由。
2. **在 Aide 个人空间或 Work 工程项目发起协作**：
   - 在 **Aide** 整理个人笔记、每日简报与灵感，通过 **WorkBridge** 一键派发工程任务；或在 **Work** 打开本地目录 / 克隆 Git 仓库；
   - 按任务复杂度选择直接对话、`/orchestrator`、`/swarm`（独立 Git Worktree 并行）或 `/teamwork`。
3. **右侧面板审查、安全合入与跨端移动跟进**：
   - 在右侧标签页面板并排查看子智能体进度、代码变更、一体化浏览器与终端输出，通过 `/worktrees` 安全合入无冲突分支；
   - 出门在外时，通过 `reeve run --cloud --detach` 将长耗时任务交给自建 `Reeve Station`，并用原生手机端随时查看进度、处理审批或一键「接管」设备。

---

## 更新签名校验与数据库快照安全

- **桌面端离线 Ed25519 数字签名防篡改**：桌面端安装包与各平台更新清单（`update-<target>.json`、`SHA256SUMS` / `SHA256SUMS.sig`）均经离线私钥签名，公开验证公钥固定于发行仓库根目录的 [`update.pub`](update.pub)；桌面端内置免限流自动更新器，直连静态签名资产并在升级前自动备份本地 SQLite 数据库。
- **独立 CLI HTTPS + `SHA-256` 校验**：独立 CLI 安装脚本（`install-cli.sh` / `install-cli.ps1`）与 `reeve upgrade` 通过 HTTPS 拉取官方校验和清单并严格核对归档 `SHA-256` 摘要，支持 GitHub 与 Gitee 双源回退。

---

## 官方生态仓库导航

| 仓库 | 定位与内容 |
| --- | --- |
| [`MokitaStark/reeve-releases`](https://github.com/MokitaStark/reeve-releases) | 官方跨平台签名安装包发布中心、独立 CLI、一键安装脚本、验签公钥、插件开发手册、AI Skills 与 5 套脚手架模板 |
| [`MokitaStark/reeve-plugins`](https://github.com/MokitaStark/reeve-plugins) | 88 款官方内置插件与主题源码、`registry.json` 官方市场索引与社区外部仓库投稿入口 |
| [`@magpie-community/agent-reeve`](https://github.com/magpie-community/plugins/tree/main/packages/reeve) | Magpie 官方社区 Agent 插件，实现模型路由自动同步与一键回退 |
| [`MokitaStark/reeve-site`](https://github.com/MokitaStark/reeve-site) | Reeve 中英双语官方网站（[`https://usereeve.si`](https://usereeve.si)）静态站源码（桌面与移动客户端内置 11 国语言） |
