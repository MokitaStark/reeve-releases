# Reeve 插件与主题开发完整指南

本指南面向希望为 **Reeve** 扩展自定义工具、原生工作台界面插槽（Plugin Slots）、项目技能（Skills）、团队内部连接器或液态玻璃外观主题的开发者，覆盖从「一句话对话生成插件」到「手写协议、安全自检与私有市场分发」的全流程。

---

## 一、最快起步：安装官方插件开发 AI 技能（Skills）

无论您使用 **Reeve 内置智能体**，还是使用 **Claude Code、Codex、Gemini CLI、Cursor、Antigravity** 等外部 AI 编码工具，都可以一键安装本仓库提供的官方插件编写 Skills，让 AI 自动遵循 Reeve 的清单规范、JSON-Line IPC 协议、7 大原生界面插槽契约与安全红线为您生成零缺陷插件：

```bash
# 一键安装全部 Reeve 官方插件与主题开发技能
npx skills add MokitaStark/reeve-releases

# 或按需单独安装某个技能
npx skills add MokitaStark/reeve-releases --skill reeve-plugin-dev
npx skills add MokitaStark/reeve-releases --skill reeve-theme-dev
```

- **在 Reeve 桌面端中一键导入**：打开 `设置 → Skills → 命令安装`，直接输入 `MokitaStark/reeve-releases` 点击安装，系统会自动下载并导入技能库。
- **技能目录索引**：
  - [`skills/reeve-plugin-dev`](../skills/reeve-plugin-dev/SKILL.md)：覆盖 `worker` 动态工具插件、`config` 静态插件、7 大原生声明式插件槽（[UI 节点规范](../skills/reeve-plugin-dev/references/plugin-slots-ui.md)）与私有插件市场发布（[安全与市场规范](../skills/reeve-plugin-dev/references/marketplace-and-security.md)）。
  - [`skills/reeve-theme-dev`](../skills/reeve-theme-dev/SKILL.md)：覆盖 `kind: "theme"` 液态玻璃渐变主题插件，以及 `kind: "genui-style"` 对话生成式 UI 视觉风格插件（[GenUI 风格规范](../skills/reeve-theme-dev/references/genui-style-plugins.md)）。
- **官方入门脚手架模板**（亦可直接通过 `reeve plugin create <id> --template worker|slot|config|theme` 一键生成）：
  - [`examples/plugins/quick-starter`](../examples/plugins/quick-starter/README.md)：最小 Worker 工具、`configSchema` 非敏感配置与内置 Skill 示例。
  - [`examples/plugins/slot-starter`](../examples/plugins/slot-starter/README.md)：一次性挂载全部 7 大原生界面插槽、矢量 SVG、`configSchema` 与交互表单的完整示例。
  - [`examples/plugins/config-starter`](../examples/plugins/config-starter/README.md)：零代码、零进程、零权限声明的纯声明式配置型插件（`kind: "config"`，静态快捷插槽 + 工程 Skills）示例。
  - [`examples/plugins/theme-starter`](../examples/plugins/theme-starter/README.md)：双模式渐变与液态玻璃外观主题示例。
  - [`examples/plugins/genui-style-starter`](../examples/plugins/genui-style-starter/README.md)：对话生成式 UI 卡片、图表色板与几何圆角风格插件示例。

---

## 二、通过「创造模式（Create Mode）」对话式写插件

Reeve 原生内置了 **创造模式（`mode: "create"`）**，无需手工建目录或敲命令，直接在对话里用自然语言说出想法即可完成「代码生成 → 安装启用 → 逐槽渲染自检 → 界面实时挂载」：

1. **开启创造模式的三种入口**：
   - 点击对话输入框左下角模式选择器 → 切换为 **「创造模式」**；
   - 在输入框键入 `/` 选择 **`/create`** 指令；
   - 打开 **「设置 → 插件」**，点击右上角或空状态的 **「通过创造模式编写插件」**。
2. **自动化自检闭环**：
   创造模式会自动激活扩展开发工具组（`list_plugins`、`inspect_plugin_slots`、`install_plugin`、`manage_plugin`）。智能体写完代码后调用 `install_plugin`，后端会对所有声明的界面插槽自动执行 `slotVerification` 渲染自检，并通过实时事件让桌面端秒级刷新对应槽位。

---

## 三、Reeve 插件体系架构与四种形态

```text
┌──────────────────────┐   JSON-Line (stdin / stdout)   ┌─────────────────────────────┐
│  Reeve 原生后台宿主   │ ─────────────────────────────▶ │  隔离 Worker 子进程          │
│  (插件与安全沙箱引擎) │ ◀───────────────────────────── │  (.mjs/.ts/.js/.py/二进制)  │
└──────────────────────┘                                └─────────────────────────────┘
           │
           ├─▶ 动态注册 Agent 工具：plugin_<slug(id)>__<tool_name>
           ├─▶ 规划只读门禁（plan 模式）：仅放行 readOnly: true 的工具
           ├─▶ 原生插件槽渲染：将 PluginUINode 树映射为桌面 Liquid Glass 组件
           ├─▶ 自动挂载内置 Skills，并对输出执行敏感凭据脱敏
           └─▶ 环境变量安全白名单过滤与入参 JSON Schema 递归强校验
```

Reeve 支持四类 `reeve.plugin.json` 清单形态：

| 形态 | `kind` | 核心用途 | 子进程开销 |
| --- | --- | --- | --- |
| **动态工具与交互插槽插件** | `"worker"` | 封装外部 API / 数据库 / 本地 CLI 供智能体调用，或编写带状态交互的动态界面插槽 | 按需托管独立 Worker 子进程 |
| **纯配置与静态插槽插件** | `"config"` | 分发团队专属提示词快捷条、静态 SVG 装饰挂件、外链导航卡片、内置 `skills` 或托管 `mcpServers` | 零子进程开销（`tools: []`，禁止声明 `entry` 与动态 `dispatch`/`call_tool` 动作） |
| **外观配色主题插件** | `"theme"` | 定义浅色与深色双模式调色板、窗口线性渐变与氛围柔光光晕 | 纯静态 JSON 快照，不执行代码 |
| **生成式 UI 视觉风格插件** | `"genui-style"` | 独立定制对话 `render_ui` 卡片圆角、密度、阴影、图表曲线及浅深双模式图表色板（跨桌面/手机生效） | 纯静态 JSON 快照，不执行代码 |

---

## 四、5 分钟手写第一个 Worker 工具插件

### 1. 编写 `reeve.plugin.json`

```json
{
  "manifestVersion": 1,
  "contractVersion": 1,
  "id": "quick-starter",
  "name": "插件开发入门示例",
  "version": "1.0.0",
  "description": "提供工作区只读概览与开发笔记沉淀工具",
  "kind": "worker",
  "engines": {
    "reeve": ">=0.1.020"
  },
  "entry": "index.mjs",
  "icon": "icon.svg",
  "releaseNotes": "初始版本：支持工作区只读概览、configSchema 参数配置与开发笔记沉淀",
  "permissions": ["fs:project-read", "fs:project-write"],
  "configSchema": {
    "summary": "自定义笔记保存目录与单次列举条目上限（非敏感参数）",
    "fields": [
      { "key": "notesDir", "label": "笔记目录", "type": "string", "default": ".reeve/notes" },
      { "key": "maxItems", "label": "最大列举条数", "type": "number", "min": 10, "max": 500, "default": 100 }
    ]
  },
  "tools": [
    {
      "name": "inspect_workspace",
      "description": "只读检查当前项目子目录文件概览。",
      "readOnly": true,
      "inputSchema": {
        "type": "object",
        "properties": {
          "subDir": { "type": "string", "description": "相对项目根目录的子路径，默认 ." }
        },
        "additionalProperties": false
      }
    },
    {
      "name": "write_note",
      "description": "向项目 .reeve/notes/ 目录写入一条 Markdown 笔记。",
      "readOnly": false,
      "inputSchema": {
        "type": "object",
        "properties": {
          "title": { "type": "string", "description": "笔记标题" },
          "content": { "type": "string", "description": "笔记正文" }
        },
        "required": ["title", "content"],
        "additionalProperties": false
      }
    }
  ],
  "skills": [
    {
      "name": "starter-plugin-usage",
      "description": "指导智能体先读后写安全使用 quick-starter。",
      "content": "# 使用约定\n\n1. 先调用 `inspect_workspace` 了解目录结构。\n2. 确认无误后再调用 `write_note` 沉淀记录。"
    }
  ]
}
```

### 2. 编写零依赖入口 `index.mjs`

```javascript
import { mkdir, readdir, writeFile } from 'node:fs/promises';
import path from 'node:path';

export function resolveInsideWorkspace(rootPath, subPath = '.') {
  const base = path.resolve(rootPath || '.');
  const resolved = path.resolve(base, subPath || '.');
  const rel = path.relative(base, resolved);
  if (rel.startsWith('..') || path.isAbsolute(rel)) {
    throw new Error('禁止访问项目工作区之外的路径');
  }
  return { base, resolved, relative: rel || '.' };
}

export const tools = {
  async inspect_workspace(args = {}, context = {}) {
    const target = resolveInsideWorkspace(context.project?.rootPath, args.subDir || '.');
    const entries = await readdir(target.resolved, { withFileTypes: true });
    return {
      directory: target.relative,
      items: entries
        .filter((e) => e.name !== '.git' && e.name !== 'node_modules')
        .slice(0, 100)
        .map((e) => ({ name: e.name, type: e.isDirectory() ? 'dir' : 'file' })),
    };
  },

  async write_note(args = {}, context = {}) {
    const notesDir = resolveInsideWorkspace(context.project?.rootPath, '.reeve/notes').resolved;
    await mkdir(notesDir, { recursive: true });
    const safeName = String(args.title || 'note').replace(/[<>:"/\\|?*\x00-\x1f]/g, '-').slice(0, 80);
    const filePath = path.join(notesDir, `${safeName}.md`);
    await writeFile(filePath, `# ${args.title}\n\n${args.content}\n`, 'utf8');
    return { ok: true, path: `.reeve/notes/${safeName}.md` };
  },
};
```

> **关键防坑提醒**：
> Worker 与宿主通过 `stdin / stdout` 单行 JSON 通信，**插件代码中严禁调用 `console.log(...)` 或直接写入 `process.stdout`**，否则会破坏通信帧！同时安装器会自动忽略 `node_modules`，请优先使用 Node/Bun 标准内置模块，确保在 Bun 与 Node.js 环境下均可开箱运行。

---

## 五、原生声明式插件槽（Plugin Slots — 7 大挂载位）

无需引入笨重的 WebView 或 HTML iframe，插件只需在 `reeve.plugin.json` 的 `slots` 数组中声明挂载位置并返回声明式 JSON 节点树（`PluginUINode`），Reeve 桌面端即会使用原生 Liquid Glass 组件实时渲染：

| 标准插槽 (`slot`) | 兼容别名 | 桌面端呈现位置 |
| --- | --- | --- |
| `conversation.composer.dock` | `composer.dock`、`conversation.input.dock` | 对话输入框正上方的紧凑停靠条（快捷提示、计时器、SVG 小挂件） |
| `conversation.header.utilities` | `header.utilities`、`conversation.session.header.utilities` | 主区顶栏右侧计数/状态胶囊，点击可展开毛玻璃气泡卡片 |
| `main` | — | 左侧导航栏自动生成入口，点击在主内容区全幅渲染工作台页面 |
| `sidebar.nav` | `sidebar.panellist` | 左侧导航栏扩展入口（同 `id` 自动与 `main` 视图配对跳转） |
| `right_panel` | `sidebar.right.pane.tab`、`sidebar.right` | 顶栏工具胶囊图标及菜单项，点击展开右侧可拖拽分栏面板 |
| `conversation.starter` | `conversation.hero`、`starter` | 新对话空白欢迎页底部的推荐向导卡片 |
| `conversation.message.footer` | `conversation.chat.assistant-actions`、`message.footer` | 每条助手回复底栏附加动作按钮（自动携带消息 ID 与正文） |

- **22 种原生 UI 节点**：支持 `column`、`row`、`card`、`box`、`scroll`、`collapsible`、`text`、`markdown`、`code`、`svg`（经过严格安全白名单清洗的包内 `.svg` 或内联矢量图）、`badge`、`stat`（并排放置时建议设 `grow: 1` 等宽平铺）、`progress`、`list_item`、`empty`、`divider`、`spacer`、`button`、`input`、`textarea`、`select`、`toggle`。（注：`right_panel` 与 `main` 外壳已内置标准标题栏与 `12px` 边距，根 `column` 无需重复声明外层 `padding`；插件与插槽图标支持包内 `.svg` ≤ `256 KiB` 或 `.png`/`.jpg`/`.jpeg`/`.webp` ≤ `512 KiB`。）
- **6 种确定性交互动作**：支持 `insert_text`（回填对话输入框）、`copy_text`、`open_url`（仅限 HTTPS/HTTP）、`open_slot`（跨槽位跳转）、`call_tool`（仅限调用 `readOnly: true` 只读工具，写操作须经 `dispatch` 或审批流程）与 `dispatch`（仅 `worker` 支持，触发 `slots[slotId].action(handler, payload, ctx)`，从 `ctx.state[field]` 读取表单输入并热刷新界面；`kind: "config"` 插槽禁止声明 `dispatch` 或 `call_tool`）。
- 完整组件字典与动态代码示例请参阅 [`skills/reeve-plugin-dev/references/plugin-slots-ui.md`](../skills/reeve-plugin-dev/references/plugin-slots-ui.md) 及完整演示包 [`examples/plugins/slot-starter`](../examples/plugins/slot-starter/README.md)。

---

## 六、编写外观主题（`kind: "theme"`）与生成式 UI 风格插件（`kind: "genui-style"`）

只需一个纯声明式 `reeve.plugin.json` 文件（推荐声明 `"manifestVersion": 1` 与 `"engines": { "reeve": ">=0.1.020" }`）即可安全扩展 Reeve 的视觉体验：

1. **工作台液态玻璃渐变主题（`kind: "theme"`）**（详见 [`skills/reeve-theme-dev/SKILL.md`](../skills/reeve-theme-dev/SKILL.md) 与 [`examples/plugins/theme-starter`](../examples/plugins/theme-starter/README.md)）：
   - `themes` 数组包含 1～20 套主题，每套主题的 `light` 与 `dark` 均须提供 `background` 和 `text`；
   - 支持 `gradientFrom`、`gradientTo` 线性渐变与 `ambientGlow`、`ambientGlowSecondary` 8 位 Hex Alpha 柔光光晕，以及 `surface` 半透明毛玻璃表面色；
   - 在 **「设置 → 主题 → 主题插件 → 导入主题插件」** 选择目录或文件即可生效（19 个标准令牌与工作台 L0–L4 表面映射见源码仓库 `docs/43-工作台视觉材质与主题规范.md`）。
2. **对话生成式 UI 视觉风格（`kind: "genui-style"`）**（详见 [`genui-style-plugins.md`](../skills/reeve-theme-dev/references/genui-style-plugins.md) 与 [`examples/plugins/genui-style-starter`](../examples/plugins/genui-style-starter/README.md)）：
   - `styles` 数组包含 1～20 套风格，通过 `tokens` 控制 `cardRadius`、`blockRadius`、`density`、`shadow`、`chartCurve`、`recommendStyle` 等几何美学参数，通过 `light` / `dark` 定义 12 项表面令牌与最多 8 色 `chartColors` 图表调色板；
   - 在 **「设置 → 生成式 UI → 生成式 UI 风格插件 → 导入风格包」** 导入后实时预览，并在桌面端与已配对移动端同步生效。

---

## 七、开发者 CLI、开发态热重载、测试辅助库与 `npm:` 供应链安全

### 1. 官方开发者 CLI（`reeve plugin ...`）

使用内置 `reeve plugin` 命令组可完成脚手架创建、离线静态校验、开发态热重载链接与脱敏运行日志排查（联机命令默认 `--scope @reeve`，支持 `--token` 或环境变量 `REEVE_TOKEN`；除 `create` 外均支持 `--json`）：

| 子命令 | 用途与常用选项 |
| --- | --- |
| `reeve plugin create <id>` | 生成标准插件脚手架：`--template worker\|slot\|config\|theme`、`--dir <path>`、`--name <title>`、`--force` |
| `reeve plugin verify [dir]` | 本地离线校验（默认 `.`）清单、`contractVersion`、`configSchema`、`auth`、图标安全、多语言 `locale/*.json`、`docs/DETAIL.md`、`previews`、`dependencies`、权限风险分级与确定性 SHA-256，并在终端/JSON 摘要输出 `locales`、`previewsCount`、`dependenciesCount`：`--json`（失败非零退出） |
| `reeve plugin link [dir]` | 将本地目录（默认 `.`）以开发态链接至本机 Reeve 并开启自动源码热重载：`--approve-permissions <p1,p2>`、`--scope @reeve\|<projectId>`、`--server <url>`、`--token <token>`、`--json` |
| `reeve plugin inspect [id]` | 查看插件列表（省略 `id`）或单个插件详情（传实体 ID 或 `manifest.id`）；文本模式展示名称、ID、版本类型、状态、来源、开发目录、SHA-256 与声明权限，`--json` 输出完整协议字段：`--scope`、`--server`、`--token`、`--json` |
| `reeve plugin logs <id>` | 拉取插件脱敏运行日志（`stderr` / `lifecycle` / `reload`）：`--limit <n>`（`1..200`）、`--follow`、`--interval <duration>`（默认 `1s`）、`--scope`、`--server`、`--token`、`--json` |
| `reeve plugin reload <id>` | 立即重同步开发态源码并无中断热重载 Worker：`--scope`、`--server`、`--token`、`--json` |

```bash
# 快速开发调试闭环（worker 模板默认声明 fs:project-read 权限，链接时需显式批准）
reeve plugin create my-plugin --template worker --name "我的插件" --dir ./my-plugin
reeve plugin verify ./my-plugin
export REEVE_TOKEN="<your-auth-token>"
reeve plugin link ./my-plugin --approve-permissions fs:project-read --scope @reeve --server http://127.0.0.1:8791
reeve plugin inspect my-plugin --json --scope @reeve
reeve plugin logs my-plugin --follow --interval 1s --scope @reeve
```

### 2. 开发态自动热重载与脱敏运行日志

- **开发态链接（`POST /api/projects/{projectId}/plugins/dev/link`）**：接受 `{ path, approvedPermissions?, requirePermissionApproval? }`（HTTP 默认强制权限审批，未批准返回 `409 PERMISSION_APPROVAL_REQUIRED`）。成功后标记 `devMode: true` 与 `devSourcePath`，宿主启动 **800ms 防抖**文件指纹监听（忽略 `.git`/`node_modules`/`.backups`/`*.test.mjs`），编辑保存后自动同步并无中断热重载 Worker；桌面端插件卡片同步展示 `DEV` 徽章与监听路径。
- **手动热重载（`POST /api/projects/{projectId}/plugins/{id}/reload`）**：开发态插件先重同步最新源码再原子重启 Worker，普通启用插件直接热重载（支持从 `failed` 异常态直接热重载恢复）。
- **脱敏运行日志（`GET /api/projects/{projectId}/plugins/{id}/logs?limit=100`）**：仅限本机桌面端/CLI 访问（远程配对设备禁止访问），返回 `PluginLogsResponse { pluginId, running, entries: [{ timestamp, level, source, message }] }`，保留最近 **200 条** 环形缓冲，入队与读取双重执行密钥脱敏，绝不暴露 Token 或凭据明文。

### 3. `npm:` 包安装与 `approvedBuilds` 供应链安全门禁

`POST /api/projects/{projectId}/plugins/install`（及桌面端安装弹窗）除本地目录与 `.zip`/`.tar.gz`/`.tgz` 压缩包外，还支持以 `npm:<pkg>`、`npm:@scope/pkg` 或 `npm:@scope/pkg@1.2.3` 规格从 npm Registry 安装插件：

- **完整性、协议与边界强校验**：拉取元数据并强制校验 `dist.integrity`（W3C SRI 最强算法）与 `dist.shasum`（缺失或篡改返回 HTTP `422 PLUGIN_INTEGRITY_MISMATCH`）；限制包体 ≤ 20 MiB 并封堵私网/回环 SSRF 与符号链接；严格拒绝 `dependencies`/`optionalDependencies` 中的 `git+`、`github:`、`file:`、`link:`、`http:`、`https:`、`npm:` 等非标准 Registry 依赖协议。
- **顶层构建脚本审批门禁（`409 BUILD_APPROVAL_REQUIRED`）与权限前置**：仅审计插件**顶层包自身** `package.json` 的 `preinstall`/`install`/`postinstall`/`prepare` 生命周期脚本，**所有传递依赖安装始终强制带 `--ignore-scripts` 绝不静默执行**；且未获权限批准（`409 PERMISSION_APPROVAL_REQUIRED`）前绝不执行依赖安装或构建脚本：
  - **推荐：跳过构建脚本安全安装**：重试传 `"ignoreBuildScripts": true`（后台以 `npm install --omit=dev --ignore-scripts --no-audit --no-fund` 隔离安装，清理 `node_modules/.bin` 并剥离符号链接）；
  - **显式信任：批准顶层构建脚本**：重试传 `"approvedBuilds": ["<packageName>@<packageVersion>"]`（先 `--ignore-scripts` 安装依赖，再在经黑名单脱敏的隔离环境——剥离宿主敏感变量、`REEVE_*`、`NPM_TOKEN`/`NPM_CONFIG_*` 且绝不透传 Vault 密钥——限时 90s 受控执行获批的顶层包脚本）。
- **升级与回滚依赖保持**：`npm:` 插件覆盖升级备份与一键回滚均完整保留并复核净化后的 `node_modules` 依赖目录。

### 4. 官方插件测试辅助库 `@reeve/plugin-test`

源码仓库提供零第三方依赖的官方测试辅助库 `@reeve/plugin-test`（目前随源码仓库位于 `packages/plugin-test/`，尚未独立发布至公共 npm，仓库内请通过相对路径或 workspace 别名引入，兼容 Bun 与纯 Node.js ESM），内置 6 组核心能力：

| 辅助 API | 说明 |
| --- | --- |
| `createMockContext(overrides)` | 构造标准上下文（空原型 `config`、内存 KV `storage`、不污染 `stdout` 的结构化 `log`，以及同源 `ctx.effect` / `ctx.onDispose` 与**仅限单元测试使用的 `ctx.dispose()`**） |
| `createTempWorkspace(files)` | 在 `os.tmpdir()` 安全创建临时测试项目目录（内置路径穿越与越界符号链接防护） |
| `createMockHttpServer(handler)` | 启动 `127.0.0.1:0` 本地 Mock HTTP 服务并收集请求历史，关闭时彻底销毁连接 |
| `runWorkerIPC(pluginDir, steps, opts)` | 拉起纯 `node` 子进程真实跑通 Reeve JSON-Line 协议往返（含 `activate` 失败回滚与 `ctx.effect`/`ctx.onDispose` LIFO 回收），自动捕获任何 `console.log` `stdout` 污染 |
| `assertValidPlugin(pluginDir, opts)` / `computePluginDirSha256(pluginDir)` | 离线一站式校验清单、`contractVersion`、`engines.reeve`、工具与 `mod.slots[id]` 导出对齐、`configSchema` 安全、SVG 净化（含空壳与 `<use>` ≤ 32 拦截）、最多 8 种 BCP-47 `locale/*.json`、`docs/DETAIL.md` 严格 UTF-8、`previews`（SVG 安全 + 位图魔数与 4096×4096 / ≤ 1600 万像素护栏）、`dependencies` 依赖规范、零 `.env*`/零符号链接及确定性目录 SHA-256 |
| `assertNoSecretLeak(payload, secrets, opts)` | 深度检查返回结果、错误链（含 `Error.cause`）与日志，拦截明文、URL 编码、JSON 转义及可选 Base64 密钥泄露 |

```javascript
// 在 Reeve 源码仓库内直接按相对路径引入（若已配置本地 workspace 映射，也可改为 '@reeve/plugin-test'）
import {
  assertNoSecretLeak,
  assertValidPlugin,
  createMockContext,
  createTempWorkspace,
  runWorkerIPC,
} from '../../packages/plugin-test/index.mjs';

const report = await assertValidPlugin('./my-plugin', { requireContractVersion: true });
const ws = createTempWorkspace({ 'README.md': '# Hello\n' });
try {
  const ctx = createMockContext({ project: { rootPath: ws.rootPath } });
  const cancel = ctx.effect(() => () => { /* 释放内存缓存或监听器 */ });
  // 注：ctx.dispose() 仅存在于 createMockContext 测试对象上，用于模拟插件停用收尾；真实宿主不注入，业务代码严禁调用
  await ctx.dispose();

  const ipc = await runWorkerIPC(
    './my-plugin',
    [{ type: 'call_tool', name: 'inspect_workspace', args: {} }],
    { workspaceDir: ws.rootPath, config: { maxItems: 50 } },
  );
  assertNoSecretLeak(ipc.results, ['test-secret-token']);
} finally {
  ws.cleanup();
}
```

### 5. 多语言元数据、富详情预览、`ctx.effect` 资源回收与插件间依赖

1. **多语言元数据（`locale/*.json`，最多 8 种 BCP-47 语言）**：
   - 在插件根目录提供常规 UTF-8 JSON 文件 `locale/*.json`（支持 `zh.json`、`en.json`、`zh-CN.json`、`en-US.json`、`ja.json` 等合法 BCP-47 标签并规范化区域子标签大小写，最多 8 种；禁符号链接、单文件 ≤ `32 KiB`），包含 `{ "title", "description", "detail" }`（禁 `\x00` 空字节，按 `trim()` 校验上限分别为 `120B` / `1000B` / `16 KiB`）。列表接口轻量透传 `title`/`description`，桌面端按界面语言自动切换，缺失时回退清单默认字段。
2. **富详情文档与静态预览图（先看后装）**：
   - 提供 `docs/DETAIL.md`（优先，常规文件、严格 UTF-8 且禁 `\x00`、≤ `128 KiB`）或 `README.md` 展示结构化详情说明，在 `reeve.plugin.json` 中通过 `"previews": ["previews/panel.svg"]` 声明最多 4 张静态预览图：`.svg` ≤ `256 KiB` 经安全净化（强制保留有效绘制图形、禁 `<!DOCTYPE`/`<animate*>`/`<set>`/`<image>`/外部 `href`、总元素 ≤ 2000、`<use>` ≤ 32）；`.png`/`.jpg`/`.jpeg`/`.webp` ≤ `512 KiB` 经魔数校验与**最高 4096×4096（≤ 1600 万像素）解压炸弹护栏**校验。
   - 宿主提供两个按需详情端点：`GET /api/projects/{projectId}/plugins/{id}/detail`（已安装插件）与 `GET /api/extensions/marketplace/{id}/detail?sourceId=...&projectId=...`（市场插件未安装即可先预览）。
3. **框架级 `ctx.effect` / `ctx.onDispose` 自动资源回收**：
   - 在 `activate(ctx)`（或工具/插槽回调）中通过 `ctx.effect(fn)`（支持同步/异步返回清理函数）或 `ctx.onDispose(cleanupFn)` 登记可回收资源，两者均返回**幂等的异步 `cancel()` 函数（返回 `Promise<void>`）**；
   - `activate()` 抛错失败时宿主自动回滚已注册清理钩子；插件关闭或热重载时，宿主先执行 `deactivate()` 再按 **LIFO 逆序**依次调用全部清理钩子（单项异常捕获记录至 `stderr` 绝不阻断其余清理，单步与总预算受 `2s` 上限保护）；
   - **严禁误用提示**：真实 Go 宿主**不会向插件注入 `ctx.dispose()`**；`@reeve/plugin-test` 中 `createMockContext()` 提供的 `ctx.dispose()` 仅限单元测试模拟停用与收尾验证，插件业务代码严禁调用 `ctx.dispose()`。
4. **插件间声明式依赖（`manifest.dependencies`）**：
   - 通过 `dependencies: [{ pluginId, versionRange?, optional? }]`（最多 16 项、禁自依赖、合法 SemVer 区间）声明前置插件依赖；
   - 宿主在项目与全局 `@reeve` 作用域仅沿强依赖（`optional: false`）检测循环依赖（**可选依赖 `optional: true` 不触发循环依赖阻断，也不计入上游 `dependedBy` 告警**）；在缺少强依赖或版本不满足时优雅置为等待态并填充 `Plugin.missingDependencies`（桌面端区分已满足/待启用/需升级/需安装四态并支持一键跳转），停用或卸载被强依赖的基础插件时提醒受影响的下游插件并自动刷新状态。

---

## 八、安全红线、本地测试与私有市场发布

1. **版本兼容与契约版本声明（`engines.reeve` & `contractVersion`）**：
   - 所有类型插件（`worker` / `config` / `theme` / `genui-style`）均推荐在 `reeve.plugin.json` 中声明 `"manifestVersion": 1`、`"contractVersion": 1` 与 `"engines": { "reeve": ">=0.1.020" }`（支持 `>=`、`<=`、`>`、`<`、`=`、`^`、`~`、`0.1.x`、`*`、空格/逗号与逻辑及 `||` 或逻辑）；
   - 安装或市场升级时宿主会自动校验契约版本与宿主版本区间：不兼容宿主版本返回 `INCOMPATIBLE_REEVE_VERSION`，超出支持的契约版本返回 `INCOMPATIBLE_PLUGIN_CONTRACT`（HTTP 400）。
2. **安全开发红线、权限分级审批、通用配置（`configSchema`）与统一账号授权（`manifest.auth`）**：
   - 严禁将 API Key / Token 明文写入工作区配置文件或放入 `configSchema`；返回结果须主动遮蔽敏感凭据字段；
   - **非敏感运行参数**（超时、分页上限、开关、默认方言等）请声明在 `manifest.configSchema`（支持 `string` / `number` / `boolean` / `select`，自动渲染桌面配置表单并持久保存于独立 `plugin_configs` 表，升级/回滚绝不覆盖用户配置），插件在 `activate(ctx)`、`tools` 与 `slots` 中通过 `ctx.config` 读取实时配置；
   - **第三方平台鉴权凭据**请声明在 `manifest.auth`（支持 `cli_session` / `oauth2` / `token`）；环境变量注入严格遵循 **`auth Vault/OAuth > plugin config env > auth CLI > host env`** 优先级且单插件隔离，凭据或配置更新后自动无中断热重载 Worker；
   - **权限分级审批与包完整性校验**：市场条目按声明权限自动标注风险等级（`low` / `medium` / `high`），安装或升级新增权限支持交互审批（`PERMISSION_APPROVAL_REQUIRED`，HTTP 409），安装时自动计算并校验确定性目录 SHA-256（篡改拦截返回 `PLUGIN_INTEGRITY_MISMATCH`，HTTP 422）；
   - **升级自动备份与一键回滚**：覆盖升级前自动备份旧版本快照（保留最近 2 份），可通过桌面端或 `POST /api/projects/{projectId}/plugins/{id}/rollback` 一键原子回滚并保留用户配置与授权凭据；
   - 外部带鉴权 HTTP 请求务必设置 `redirect: 'error'`，并禁止通过工具参数动态覆写鉴权目标域名；
   - 标记 `readOnly: true` 的工具严禁产生任何写副作用。
3. **本地导入与单元测试**：
   - 支持直接导入插件目录、`reeve.plugin.json`、本地 `.zip` / `.tar.gz` / `.tgz` 压缩包（上限 20 MB，严格拦截符号链接与路径穿越）或 `npm:<pkg>[@<version>]`；
   - 官方示例模板均保持零外部依赖，可直接独立运行全部单测：
   ```bash
   bun test ./examples/plugins/quick-starter ./examples/plugins/slot-starter ./examples/plugins/config-starter ./examples/plugins/theme-starter ./examples/plugins/genui-style-starter
   ```
4. **搭建团队插件市场（`registry.json`）与远端仓库订阅**：
   将 `registry.json`（推荐包含 `reeveVersion`、`releaseNotes`、`updatedAt`、`slotsCount` 字段）与插件目录或 `.tar.gz`/`.zip` 压缩包（附 64 位 `sha256` 校验摘要）托管在共享目录、内网静态站点、GitHub Releases 或直接托管为 GitHub 仓库（支持直接填入 `https://github.com/<owner>/<repo>` 或子目录 `blob/<branch>/.../registry.json` 地址，Reeve 会按目标子目录安全定向提取安装包）。官方市场内置直连 `MokitaStark/reeve-plugins` 公开仓库，在 **「设置 → 插件 → 已安装」** 点击 **「检查更新」** 即可一键检测并升级新版。详细字段规范见 [`marketplace-and-security.md`](../skills/reeve-plugin-dev/references/marketplace-and-security.md)。
