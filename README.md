<div align="center">

<p>
  <strong>English</strong> · <a href="README.zh-CN.md">简体中文</a>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo/reeve-logo-dark.png" />
  <source media="(prefers-color-scheme: light)" srcset="assets/logo/reeve-logo.png" />
  <img src="assets/logo/reeve-logo.png" alt="Reeve" width="380" />
</picture>

# Reeve

### Native Multi-Agent Engineering Workbench, CLI, Mobile & Self-Hosted Station

<p>
  <a href="https://github.com/MokitaStark/reeve-releases/releases/latest"><img src="https://img.shields.io/badge/release-v0.1.064-2563eb?style=flat-square" alt="Latest Release v0.1.064" /></a>
  <a href="https://usereeve.si/?lang=en"><img src="https://img.shields.io/badge/website-usereeve.si-18181b?style=flat-square" alt="Official Website" /></a>
  <a href="https://github.com/MokitaStark/reeve-plugins"><img src="https://img.shields.io/badge/plugins-88%20built--in-059669?style=flat-square" alt="88 Official Plugins" /></a>
  <img src="https://img.shields.io/badge/platform-macOS%20%7C%20Windows%20%7C%20Linux%20%7C%20iOS%20%7C%20Android-52525b?style=flat-square" alt="Cross-platform" />
  <img src="https://img.shields.io/badge/languages-11%20locales-7c3aed?style=flat-square" alt="11 Languages" />
  <a href="update.pub"><img src="https://img.shields.io/badge/signature-Ed25519%20Verified-0d9488?style=flat-square" alt="Ed25519 Verified" /></a>
</p>

<p>
  <a href="https://usereeve.si/?lang=en"><strong>Website</strong></a> ·
  <a href="https://github.com/MokitaStark/reeve-releases/releases/latest"><strong>Downloads</strong></a> ·
  <a href="https://usereeve.si/zh/docs/?lang=en"><strong>Documentation</strong></a> ·
  <a href="https://usereeve.si/zh/plugins/?lang=en"><strong>Plugin Ecosystem</strong></a> ·
  <a href="#magpie-local-gateway-integration"><strong>Magpie Gateway</strong></a> ·
  <a href="CHANGELOG.md"><strong>Changelog</strong></a> ·
  <a href="https://github.com/MokitaStark/reeve-releases/issues"><strong>Issues</strong></a>
</p>

<br />

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/team-en-dark.webp" />
  <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/team-en-light.webp" />
  <img src="https://usereeve.si/assets/shots/team-en-dark.webp" alt="Reeve Native Multi-Agent Workbench" width="100%" />
</picture>

</div>

---

**Reeve** is a **production multi-agent engineering harness and personal workspace** built natively in **Go (zero Electron)**, paired with a **standalone CLI**, **native iOS / Android / watchOS apps**, and a self-hosted execution server (**`Reeve Station`**).

Connect cloud or local model APIs, existing **PLAN subscriptions**, and local **ACP coding agents** (Claude Code, Codex, Gemini, Cursor, Antigravity CLI, and more) inside one workspace. Isolate parallel edits in **Git worktrees**, enforce **OS-level command sandboxes**, keep detached jobs running on your own Linux server, and review approvals or take over control from your phone.

The desktop installer embeds the Go daemon and local SQLite database (`SchemaVersion = 9`) with **zero external runtime dependencies**.

| Native Architecture | Fail-Closed Isolation | Zero Vendor Lock-In | Extensible & Global |
| --- | --- | --- | --- |
| Pure Go native desktop (`< 1ms` steady-state frame build)<br>Native iOS / Android / CLI / `Reeve Station` | macOS Seatbelt, Linux `bwrap` + Landlock, Windows Job Objects (fail-closed by default) | 11 model API providers + PLAN OAuth/keys + custom gateways<br>17+ local ACP coding agents | **88** official extensions across **5 kinds** & **7 native UI slots**<br>**11 UI languages** hot-switched without restart |

> **About this portal**: [`MokitaStark/reeve-releases`](https://github.com/MokitaStark/reeve-releases) is Reeve’s official release and developer portal, hosting Ed25519-signed desktop installers, standalone CLI binaries, verification scripts, the public signing key [`update.pub`](update.pub), AI Skills for extension authors, and 5 runnable plugin starter templates.

---

## Table of Contents

- [Installation & Downloads](#installation--downloads)
- [Supported Models, PLAN Subscriptions, ACP Agents & Magpie](#supported-models-plan-subscriptions-acp-agents--magpie)
- [Core Capabilities](#core-capabilities)
  - [1. Production Agent Harness: Orchestration, Worktrees & OS Sandboxes](#1-production-agent-harness-orchestration-worktrees--os-sandboxes)
  - [2. Cross-Project Task Board & Scheduled Automation](#2-cross-project-task-board--scheduled-automation)
  - [3. Aide Personal Workspace, Native Mobile & Reeve Station](#3-aide-personal-workspace-native-mobile--reeve-station)
  - [4. Full-Stack Engineering Toolbox](#4-full-stack-engineering-toolbox)
- [Plugin Ecosystem v2, Developer CLI, AI Skills & Submissions](#plugin-ecosystem-v2-developer-cli-ai-skills--submissions)
- [Slash Commands & Keyboard Shortcuts](#slash-commands--keyboard-shortcuts)
- [Quick Start in 3 Steps](#quick-start-in-3-steps)
- [Update Verification & Database Snapshots](#update-verification--database-snapshots)
- [Official Repositories](#official-repositories)

---

## Installation & Downloads

- **Latest Release**: **`v0.1.064`** ([Changelog](CHANGELOG.md) · [GitHub Releases](https://github.com/MokitaStark/reeve-releases/releases/latest) · [Gitee Mirror](https://gitee.com/mokitaCheng/reeve-releases/releases))

### Option 1: One-Line Verified Desktop Installer (Recommended)

Detects your OS and CPU architecture, checks optional local developer tools (`git`, `rg`, `node`, `bun`, Chrome, local coding CLIs), verifies the offline Ed25519 release signature, and installs Reeve Desktop.

#### macOS (Apple Silicon M1–M4) & Linux (`x86_64`)

```bash
# Official GitHub release channel (offline Ed25519 signature verification)
curl -fsSL https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.sh | sh
```

Useful flags:

```bash
# Install missing recommended tools (git / rg / node / Linux GTK4) via brew / apt / dnf / pacman
curl -fsSL https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.sh | sh -s -- --install-deps

# Run host environment diagnostics only (no download)
curl -fsSL https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.sh | sh -s -- --check-only

# Uninstall the desktop binary while keeping your local config and SQLite databases
curl -fsSL https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.sh | sh -s -- --uninstall
```

#### Windows (`x64` / `ARM64`, PowerShell)

```powershell
# Official GitHub release channel
irm https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.ps1 | iex

# Optionally install missing Git, Ripgrep, and Node.js via winget
$env:REEVE_INSTALL_DEPS="1"; irm https://github.com/MokitaStark/reeve-releases/releases/latest/download/install.ps1 | iex
```

### Option 2: Direct Signed Desktop Packages (`v0.1.064`)

| Platform & Architecture | Direct Package (`v0.1.064`) | Notes |
| --- | --- | --- |
| **macOS** (Apple Silicon `arm64`, macOS 13+) | [**`reeve-0.1.064-arm64.dmg`**](https://github.com/MokitaStark/reeve-releases/releases/download/desktop-v0.1.064/reeve-0.1.064-arm64.dmg) | Open `.dmg` and drag `Reeve.app` to `Applications` |
| **Windows** (`x64`) | [**`reeve-setup-0.1.064-amd64.exe`**](https://github.com/MokitaStark/reeve-releases/releases/download/desktop-v0.1.064/reeve-setup-0.1.064-amd64.exe) | Native installer with desktop and Start Menu shortcuts |
| **Windows** (`ARM64` / Snapdragon / Surface) | [**`reeve-setup-0.1.064-arm64.exe`**](https://github.com/MokitaStark/reeve-releases/releases/download/desktop-v0.1.064/reeve-setup-0.1.064-arm64.exe) | Native ARM64 setup wizard |
| **Linux** (`x86_64`) | [**`reeve-0.1.064-linux-amd64.tar.gz`**](https://github.com/MokitaStark/reeve-releases/releases/download/desktop-v0.1.064/reeve-0.1.064-linux-amd64.tar.gz) | Extract or use `install.sh` to install under `~/.local/reeve.app` |

### Option 3: Standalone CLI (No Desktop Required)

Install the standalone `reeve` CLI for interactive terminal sessions (`reeve chat`), read-only code review (`reeve review`), CI pipelines (`reeve run --json`), or detached cloud jobs:

```bash
# macOS / Linux (HTTPS + SHA-256 checksum verification)
curl -fsSL https://raw.githubusercontent.com/MokitaStark/reeve-releases/main/install-cli.sh | sh
```

```powershell
# Windows PowerShell (HTTPS + SHA-256 checksum verification)
irm https://raw.githubusercontent.com/MokitaStark/reeve-releases/main/install-cli.ps1 | iex
```

---

## Supported Models, PLAN Subscriptions, ACP Agents & Magpie

Reeve is **BYOK / BYOA (Bring Your Own Key or Agent)** with a multi-stage model orchestrator that lets you assign distinct models or local agents to planning, implementation, and verification stages:

| Channel | Built-in Support |
| --- | --- |
| **Cloud & Local Model APIs** | **Claude (Anthropic)**, **OpenAI** (Chat & Responses WebSocket), **Google Gemini**, **DeepSeek**, **Qwen**, **Kimi (Moonshot)**, **Z.ai / GLM**, **MiniMax**, **SiliconFlow**, **OpenRouter**, **Ollama (Local)**, and any **OpenAI-compatible custom gateway** |
| **PLAN Subscriptions** | Sign in via browser OAuth or a plan API key under `Settings → Providers → PLAN` (including **ChatGPT**, **GitHub Copilot**, **Kimi Coding Plan**, **Qwen**, **OpenCode**, and more) |
| **Local ACP Coding Agents** | **Claude Code**, **Codex**, **Antigravity CLI** (`agy acp`), **Cursor**, **OpenCode**, **Qwen Code**, **Goose**, **Kimi Code**, **GLM Agent**, **MiniMax Code**, **CodeBuddy Code**, **Qoder CLI (Global / CN)**, **iFlow CLI**, **TRAE CLI / Trae Agent (OSS)**, **DimCode**, plus official ACP Registry imports or custom commands |

### Magpie Local Gateway Integration

If you run the [Magpie](https://usemagpie.ai) local AI gateway, install the community plugin [`@magpie-community/agent-reeve`](https://github.com/magpie-community/plugins/tree/main/packages/reeve) to synchronize default models and routing rules without duplicating gateway URLs or API keys inside Reeve:

```bash
# 1. Add the Reeve agent plugin in Magpie CLI (or install it from Magpie Desktop → Plugins → Discover)
magpie plugin add @magpie-community/agent-reeve

# 2. Launch Reeve once so ~/.config/reeve/models.json is initialized, then detect and bind
magpie agents
```

- **Zero-restart hot reload & clean rollback**: Toggling Reeve on in Magpie applies to the very next turn; turning it off removes read-only `gateway:` entries and restores your local default model.
- **No plaintext key leakage**: Reeve’s own credentials remain encrypted with AES-GCM inside the local vault and are never written in plaintext to `models.json`. See the [Model & Gateway Setup Guide](https://usereeve.si/zh/docs/?lang=en#connect-models).

---

## Core Capabilities

### 1. Production Agent Harness: Orchestration, Worktrees & OS Sandboxes

- **Three multi-agent orchestration topologies**:
  - **`/orchestrator`**: Answers straightforward prompts directly and dynamically assembles planning, implementation, testing, and review roles for multi-step engineering work.
  - **`/swarm` + automatic Git Worktree isolation**: Splits non-overlapping tasks across parallel workers, giving each worker an isolated Git worktree branch; inspect combined diffs, preflight conflicts, and merge clean branches with `/worktrees`.
  - **`/teamwork` + `/board` shared blackboard**: Sequential or hybrid handoffs where subagents publish structured `contract`, `finding`, `handoff`, and `risk` entries in real time.
- **Persistent tabbed right panel & isolated scratch workspaces**:
  - Keep Subagents, Files, Git Changes, Project Board, Session Inspector, and the native Browser side by side next to chat; project-free conversations automatically receive isolated UUID directories (`sessions/<uuid>`).
- **Fail-closed OS sandboxes, approvals, checkpoints & lifecycle Hooks**:
  - Choose `workspace_write` (recommended), `read_only`, or `off` command sandboxing (macOS Seatbelt, Linux `bwrap` + Landlock, Windows Job Objects & restricted tokens) with an independent `allowNetwork` toggle, symlink escape guards, and SSRF checks.
  - Two-tier tool approval (`Request Approval` / `Full access`), automatic per-turn file snapshots (`/checkpoints` & `/rollback`), lifecycle **Hooks** (`PreToolUse`, `PostToolUse`, `PostToolUseFailure`), and two-way **MCP**.

<table>
  <tr>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/work-en-dark.webp" />
        <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/work-en-light.webp" />
        <img src="https://usereeve.si/assets/shots/work-en-dark.webp" alt="Reeve Workbench and tabbed engineering panel" width="100%" />
      </picture>
    </td>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/sandbox-write-en-dark.webp" />
        <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/sandbox-write-en-light.webp" />
        <img src="https://usereeve.si/assets/shots/sandbox-write-en-dark.webp" alt="Reeve OS sandbox and tool execution permissions" width="100%" />
      </picture>
    </td>
  </tr>
</table>

---

### 2. Cross-Project Task Board & Scheduled Automation

- **Two-way agent & Kanban task loop**:
  - Four-lane borderless task board (`Todo` / `In Progress` / `In Review` / `Done`) with project filters, `WaitQA` and `Pending Approval` badges, branch indicators, and execution device tags.
  - Agents advance finished assignments to `In Review` via `update_board_lane` for one-click **Approve** or **Request Changes** feedback.
- **LoopForge scheduled & event-driven automation**:
  - Configure standard **5-field Cron** inspections, manual pre-release regression suites, and approval gates; deploy on `Reeve Station` so scheduled checks keep running while your laptop sleeps.

<table>
  <tr>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/daily-en-dark.webp" />
        <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/daily-en-light.webp" />
        <img src="https://usereeve.si/assets/shots/daily-en-dark.webp" alt="Reeve scheduled daily check automation" width="100%" />
      </picture>
    </td>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/manual-en-dark.webp" />
        <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/manual-en-light.webp" />
        <img src="https://usereeve.si/assets/shots/manual-en-dark.webp" alt="Pre-release regression automation run" width="100%" />
      </picture>
    </td>
  </tr>
</table>

---

### 3. Aide Personal Workspace, Native Mobile & Reeve Station

- **Aide personal space**: Direct and group assistant chats, **Daily Briefings**, **Sparks**, multimodal knowledge base, and media gallery — with **WorkBridge** to hand mature ideas directly to a code repository and cross-project follow-ups.
- **Zero-WebView Generative UI (`render_ui`) & Retina compute receipts (`/bill`)**: Native KPI tiles, multi-series charts, sortable tables, and checklists rendered inline; `/bill` exports 2x Retina usage receipts and daily CSV ledgers.
- **11 UI languages & desktop companions**: Instant hot-switching across **English, 简体中文, 繁體中文, 日本語, 한국어, Deutsch, Français, Español, Português, Italiano, and Русский**, plus macOS menu bar popover, Dynamic Island, and desktop companion widgets.
- **Native mobile apps (iOS / Android / watchOS) & self-hosted `Reeve Station`**:
  - Native SwiftUI (iOS / iPadOS / watchOS) and Jetpack Compose (Android) apps powered by the shared Go mobile core (`packages/mobilecore`), with multi-endpoint failover across LAN, Tailscale, and HTTPS.
  - Pair by scanning the QR code from Desktop (`/mobile`) or a headless server (`reeve station pair-mobile`). Review diffs, use the touch terminal, stream remote desktops via HEVC / H.264 hardware decoding (with optional JPEG compatibility mode), resolve race-free CAS approvals, or tap **Take over** to pause automated computer control at any moment.

<table>
  <tr>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/aide-en-dark.webp" />
        <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/aide-en-light.webp" />
        <img src="https://usereeve.si/assets/shots/aide-en-dark.webp" alt="Aide personal workspace and summary panel" width="100%" />
      </picture>
    </td>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="https://usereeve.si/assets/shots/devices-en-dark.webp" />
        <source media="(prefers-color-scheme: light)" srcset="https://usereeve.si/assets/shots/devices-en-light.webp" />
        <img src="https://usereeve.si/assets/shots/devices-en-dark.webp" alt="Connected devices and Reeve Station graph" width="100%" />
      </picture>
    </td>
  </tr>
</table>

---

### 4. Full-Stack Engineering Toolbox

Integrated natively into the workspace without window switching:
- **Code & Git**: Optimistic-lock code editor, native LSP (`gopls`, `tsserver`, `clangd`), structural `ast_grep`, Git commit graph & safety snapshots, **GitHub / GitLab PR & MR reviews**, and worktree management;
- **Terminal, Voice & Previews**: Persistent multi-tab PTY terminal (`Ctrl+B` detaches running commands into managed background tasks), docked multi-protocol realtime voice with barge-in, cross-CLI session search, and native Office / PDF / Mermaid viewers;
- **Browser & Isolated Computer Use**: Top-level right-panel browser tabs with Omnibox + Chrome CDP automation, TCC-isolated Computer Use helper app with Picture-in-Picture monitor, and native region/window capture (`⌘⇧S`).

---

## Plugin Ecosystem v2, Developer CLI, AI Skills & Submissions

Reeve ships **88 official built-in extensions** (`79` `worker` tool integrations, `1` `config` pack, `6` dual-mode `theme` packs, and `2` `genui-style` packs, plus the declarative `aide-avatar` character rig spec — browse full source in [`MokitaStark/reeve-plugins`](https://github.com/MokitaStark/reeve-plugins)). Extensions render native Liquid Glass UI without WebViews, isolate Worker environments, gate `npm:` lifecycle build scripts, verify `SHA-256` integrity, and support atomic rollback.

### 1. Install Official Plugin Authoring AI Skills

Works with **Reeve**, **Claude Code**, **Codex**, **Gemini CLI**, **Cursor**, and **Antigravity**:

```bash
# Install all official Reeve plugin, theme, and avatar authoring skills
npx skills add MokitaStark/reeve-releases

# Or install an individual skill
npx skills add MokitaStark/reeve-releases --skill reeve-plugin-dev
npx skills add MokitaStark/reeve-releases --skill reeve-theme-dev
npx skills add MokitaStark/reeve-releases --skill reeve-aide-avatar-dev
```

> **Install from Reeve Desktop**: Run `/plugins` to open the full-screen **Extensions → Skills → Install via Command** view, then enter `MokitaStark/reeve-releases`.

| Official Skill | Scope & Capabilities | Reference |
| --- | --- | --- |
| **`reeve-plugin-dev`** | Author `worker` & `config` plugins, **7 native UI slots**, `manifest.auth`, `configSchema`, `dependencies`, bilingual `locale/`, `previews/`, and `reeve plugin verify` checks | [SKILL.md](skills/reeve-plugin-dev/SKILL.md) · [UI Slots Reference](skills/reeve-plugin-dev/references/plugin-slots-ui.md) · [Marketplace & Security](skills/reeve-plugin-dev/references/marketplace-and-security.md) |
| **`reeve-theme-dev`** | Design and validate 20-token `kind: "theme"` Liquid Glass themes and `kind: "genui-style"` Generative UI card/chart styles | [SKILL.md](skills/reeve-theme-dev/SKILL.md) · [GenUI Style Spec](skills/reeve-theme-dev/references/genui-style-plugins.md) |
| **`reeve-aide-avatar-dev`** | Author declarative `kind: "aide-avatar"` half-body vector mascots across 3 fixed art styles and the 8-state rig | [SKILL.md](skills/reeve-aide-avatar-dev/SKILL.md) |

### 2. Conversational Authoring with Create Mode (`/create`)

Type **`/create`** in chat and describe the integration or widget you want. Reeve scaffolds the manifest, runs `slotVerification` across every declared UI slot, and hot-mounts the extension into your workspace.

### 3. Developer CLI (`reeve plugin`) & 5 Starter Templates

```bash
reeve plugin create my-plugin --template worker   # Templates: worker | slot | config | theme
reeve plugin verify ./my-plugin --json            # Offline manifest, locale, preview, security & SHA-256 audit
reeve plugin link ./my-plugin --scope @reeve      # Link local folder in dev mode with 800ms live hot-reload
reeve plugin inspect my-plugin --json             # Inspect status, permissions, SHA-256, and dev path
reeve plugin logs my-plugin --follow              # Tail the 200-entry redacted Worker log ring
reeve plugin reload my-plugin                     # Re-sync dev sources and hot-reload the Worker subprocess
```

Start from any of the **5 zero-dependency templates** under `examples/plugins/` (see the [Plugin Development Guide](docs/plugin-development.md)):

| Extension Kind | `kind` | Structure & Purpose | Starter Template |
| --- | --- | --- | --- |
| **Tools & Dynamic UI Slots** | `"worker"` | `reeve.plugin.json` + zero-dependency `index.mjs` (Bun / Node >= 20) over JSON-Line `stdin/stdout` | [quick-starter](examples/plugins/quick-starter/README.md) · [slot-starter](examples/plugins/slot-starter/README.md) |
| **Declarative Config & Static Slots** | `"config"` | Manifest-only (`tools: []`, zero subprocess overhead) for bundling `skills`, quick bars, or SVG cards | [config-starter](examples/plugins/config-starter/README.md) |
| **Liquid Glass Theme** | `"theme"` | Declarative `themes[].light / dark` palette across 20 standard surface, text, and ambient-glow tokens | [theme-starter](examples/plugins/theme-starter/README.md) |
| **Generative UI Visual Style** | `"genui-style"` | Declarative geometry, density, curve, and dual-mode 8-color chart palettes for `render_ui` | [genui-style-starter](examples/plugins/genui-style-starter/README.md) |
| **Aide Bot Mascot Rig** | `"aide-avatar"` | Declarative normalized vector layers + `pastel` / `ink` / `night` palettes wired to the 8-state rig | [SKILL.md](skills/reeve-aide-avatar-dev/SKILL.md) |

> **7 Native UI Slots**: `conversation.composer.dock` · `conversation.header.utilities` · `main` · `sidebar.nav` · `right_panel` · `conversation.starter` · `conversation.message.footer` (22 native `PluginUINode` primitives + sanitized `.svg` + 6 deterministic actions).

### 4. Community Submissions: Keep Your Own Repo, Submit a Lightweight JSON PR

Host your plugin in your own GitHub repository and open a JSON pull request against [`MokitaStark/reeve-plugins`](https://github.com/MokitaStark/reeve-plugins) (`registry.json` or `community-registries.json`). Once merged, your extension appears in the in-app Marketplace and credits your GitHub profile on the [Contributors Wall](https://usereeve.si/zh/plugins/?lang=en#contributors). Details in the [Build & Submit Plugins Guide](https://usereeve.si/zh/docs/?lang=en#plugin-dev).

---

## Slash Commands & Keyboard Shortcuts

| Command / Shortcut | Area | Description |
| --- | --- | --- |
| `/orchestrator` | Orchestration | Answer simple prompts directly or assemble multi-stage agent roles dynamically |
| `/swarm` | Parallelism | Fan out non-overlapping tasks across isolated Git worktree sandboxes |
| `/teamwork` | Handoff | Run structured sequential `Plan → Implement → Cross-Review & Verify` stages |
| `/board` | Blackboard | Inspect live shared `contract`, `finding`, `handoff`, and `risk` entries |
| `/worktrees` | Sandboxes | Review per-worker and combined diffs, run conflict preflight, and merge clean branches |
| `/grill-me` | Discovery | Read-only structured interview mode to align requirements before writing code |
| `/checkpoints` · `/rollback` | Recovery | Browse automatic per-turn file snapshots, preview diffs, and roll back safely |
| `/compact` | Context | Summarize long conversations into a clean context boundary card |
| `/create` | Extensions | Generate, self-verify, and hot-mount native plugins or themes from natural language |
| `/plugins` · `/usage` | Workspace | Open the full-screen **Extensions** workspace (Plugins / Skills / MCP / Hooks) or **Usage** analytics |
| `/bill` | Receipts | Render a 2x Retina compute usage receipt for a single turn or full conversation |
| `/mobile` | Devices | Display a pairing QR code / link for native iOS & Android companion apps |
| `/screenshot` · `⌘⇧S` | Capture | Native region capture, auto-hiding full-screen shot, or off-screen window capture |
| `Ctrl+B` | Terminal | Detach an active PTY command into a managed background task with completion checkpoints |

---

## Quick Start in 3 Steps

1. **Connect a Model API, PLAN Subscription, ACP Agent, or Magpie**:
   - Open `Settings → Providers` (`⌘,` on macOS, `Ctrl+,` on Windows / Linux) to add an API key, sign in to an existing PLAN subscription, or test a local ACP coding agent handshake;
   - Or run `magpie plugin add @magpie-community/agent-reeve` to sync routes from Magpie.
2. **Start in Aide or Open a Git Project in Work**:
   - Capture notes, Sparks, and briefings in **Aide** (and dispatch engineering tasks via **WorkBridge**), or open/clone a repository in **Work**;
   - Run direct chats, `/orchestrator`, `/swarm` (parallel Git worktrees), or `/teamwork`.
3. **Review Side by Side, Merge Cleanly & Supervise Anywhere**:
   - Open Subagents, Git Changes, Browser, and Terminal tabs in the right panel and merge verified worktrees via `/worktrees`;
   - Submit detached runs to your self-hosted `Reeve Station` with `reeve run --cloud --detach`, and pair the native mobile app ([GitHub Releases](https://github.com/MokitaStark/reeve-releases/releases)) to review progress, approve tool calls, or **Take over** remote control on the go.

---

## Update Verification & Database Snapshots

- **Offline Ed25519 signatures for Desktop**: Desktop installers and per-platform update manifests (`update-<target>.json`, `SHA256SUMS` / `SHA256SUMS.sig`) are signed offline and verified against [`update.pub`](update.pub). The built-in updater fetches static signed assets directly (avoiding GitHub API rate limits) and creates an automatic SQLite backup before applying updates.
- **HTTPS + `SHA-256` verification for Standalone CLI**: `install-cli.sh`, `install-cli.ps1`, and `reeve upgrade` download official checksum manifests over HTTPS and enforce strict `SHA-256` archive verification before replacing the binary.

---

## Official Repositories

| Repository | Purpose |
| --- | --- |
| [`MokitaStark/reeve-releases`](https://github.com/MokitaStark/reeve-releases) | Signed cross-platform desktop releases, standalone CLI binaries, installers, `update.pub`, plugin docs, AI Skills, and 5 starter templates |
| [`MokitaStark/reeve-plugins`](https://github.com/MokitaStark/reeve-plugins) | Source code for all 88 official plugins & themes, `registry.json` marketplace index, and community external-repo PR entry |
| [`@magpie-community/agent-reeve`](https://github.com/magpie-community/plugins/tree/main/packages/reeve) | Official Magpie community agent plugin for zero-restart model routing sync and clean rollback |
| [`MokitaStark/reeve-site`](https://github.com/MokitaStark/reeve-site) | Bilingual (English / Simplified Chinese) official website ([`https://usereeve.si`](https://usereeve.si)); desktop and mobile clients include 11 built-in UI locales |
