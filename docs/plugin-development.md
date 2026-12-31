# Reeve 五类扩展开发与市场规范

本文档说明 Reeve 扩展体系的五类标准形态（`worker`、`config`、`theme`、`genui-style`、`aide-avatar`）、统一清单契约、7 大原生界面插槽、安全校验规则、官方 CLI 开发流与社区市场上架流程，适用于扩展与主题作者。

> 基线版本：`v0.1.064` · 协议契约版本：`contractVersion = 1`、`manifestVersion = 1` · 官方仓库总览见 [README.md](../README.md)

---

## 一、五类扩展架构总览

Reeve 扩展均以自包含目录加根目录 `reeve.plugin.json` 组织，不依赖 Electron 或 WebView，由后端校验引擎与离线校验器共用同一套约束规则：

| `kind` | 运行形态 | 核心能力 | 官方入门模板 / 技能 |
| --- | --- | --- | --- |
| `worker` | 受控独立子进程（JSON-Line `stdin`/`stdout`） | 导出 AI 可调用工具、动态原生界面插槽、内置 Skills、托管 MCP 与 OAuth/Token/CLI 认证 | [quick-starter](../examples/plugins/quick-starter/README.md) · [slot-starter](../examples/plugins/slot-starter/README.md) · [reeve-plugin-dev](../skills/reeve-plugin-dev/SKILL.md) |
| `config` | 纯声明式零子进程 | 仅通过 `reeve.plugin.json` 分发静态界面插槽、内置 Skills 与受控 MCP 配置（禁止 `entry` 与代码 `tools`） | [config-starter](../examples/plugins/config-starter/README.md) |
| `theme` | 纯声明式零代码执行 | 提供 1–20 套双模式（浅色 / 深色）20 令牌液态玻璃皮肤、运行态卡片特效与思考 HUD | [theme-starter](../examples/plugins/theme-starter/README.md) · [reeve-theme-dev](../skills/reeve-theme-dev/SKILL.md) |
| `genui-style` | 纯声明式零代码执行 | 定义对话内生成式 UI（`render_ui`）圆角、密度、阴影、表格条纹与双模式 8 色图表色板 | [genui-style-starter](../examples/plugins/genui-style-starter/README.md) · [reeve-theme-dev](../skills/reeve-theme-dev/SKILL.md) |
| `aide-avatar` | 纯声明式零代码执行 | 定义 Aide 角色参数化矢量半身像、`pastel`/`ink`/`night` 三种单角色固定画风与双姿态 8 态骨架 | [reeve-aide-avatar-dev](../skills/reeve-aide-avatar-dev/SKILL.md) |

当前官方内置扩展库共包含 **88** 款现成包（`79` 款 `worker`、`1` 款 `config`、`6` 套 `theme`、`2` 套 `genui-style`，并完备支持 `aide-avatar` 协议与 13 套内置基础形象）。

---

## 二、公共清单字段与离线校验红线

所有扩展均在根目录提供 `reeve.plugin.json`（常规包上限 1 MiB，声明式主题/风格/形象包上限 256 KiB，完整包体积上限 20 MiB）：

- **核心公共元数据**：`id`、`name`、`version`（SemVer）、`kind`、`manifestVersion: 1`、`contractVersion: 1`、`description`、`author`、`icon`、`engines`、`releaseNotes`、`dependencies`（最多 16 项，禁止自依赖与强依赖环）。
- **多语言 `locale/`**：最多 8 种规范 BCP-47 语言标签；单文件 `<= 32 KiB`，仅允许 `title`（`<= 120 B`）、`description`（`<= 1000 B`）、`detail`（`<= 16 KiB`，且市场索引 `registry.json` 禁止夹带 `detail`）。
- **富详情文档 `docs/DETAIL.md`**：若存在则优先于 `README.md` 展示，强制逐段 `lstat` 禁止符号链接、常规文件、`<= 128 KiB`、合法 UTF-8 且无 `\x00` 空字节。
- **图标与预览图 `previews`**：最多 4 项包内相对路径（禁符号链接、禁内联 SVG 字符串）：
  - SVG（`<= 256 KiB`）：禁止 `<!DOCTYPE` / `<!ENTITY`、`<script>`、`<foreignObject>`、`<iframe>`、`<style>`、`<animate>`、`on*=` 事件属性与外链 `javascript:`/`data:`；总元素 `<= 2000`、`<use> <= 32`，且至少含 1 个有效图形元素；
  - 位图 PNG / JPEG / WebP（`<= 512 KiB`）：核验真实文件魔数头，宽高均 `<= 4096` 且总像素 `<= 16,000,000`。
- **确定性目录 SHA-256**：跳过 `.git`、`node_modules`、`.backups`、`.DS_Store` 与 `*.test.mjs`，禁止符号链接，按 POSIX 相对路径 UTF-8 序逐文件哈希 `relPath + "\x00" + size + "\x00" + rawBytes`。

---

## 三、`worker` 与 `config` 插件协议

### 1. Worker 运行时与 JSON-Line IPC

- 入口文件 `entry` 须为包内相对路径（`.js`/`.mjs`/`.cjs`/`.ts` 优先由 `bun` 或 `node` 运行，`.py` 由 `python3` 运行），严禁向 `stdout` 输出非协议日志；宿主机经环境变量白名单剥离敏感变量并注入 `REEVE_HOME`。
- 单行 `stdout` 响应上限 **4 MiB**，请求/响应结构为 `workerRequest{id, type, ...}` 与 `workerResponse{id, result, error:{code, message}}`，共 5 种指令：

| 指令 `type` | 默认超时 | 行为说明 |
| --- | --- | --- |
| `init` | 10 s | 加载入口并调用 `activate(ctx)`（支持 `ctx.onDispose` / `ctx.effect`），校验导出 `tools` 与动态 `slots` 与清单一致 |
| `call` | 30 s（可声明 1 s – 600 s） | 经 16 层深 JSON Schema 参数校验后调用 `mod.tools` 中对应的处理函数（传入 `args` 与 `ctx`），输出自动脱敏；向模型暴露为 `plugin_<slug>__<name>` |
| `render_slot` | 3 s（最大并发 6） | 调用 `mod.slots[slotId]` 返回标准信封 `{view, badgeText?, state?, error?}`，否则触发 `INVALID_SLOT_ENVELOPE` |
| `slot_action` | 30 s | 执行 `action(handler, payload, ctx)` 并合并 `state`，返回 `PluginSlotActionResult` |
| `close` | 3 s（回收预算 2 s） | 执行 `deactivate()` 并按 LIFO 顺序清理全部 disposer，超时强杀进程树 |

### 2. 工具、配置表单、认证与权限分级

- **能力配额**：`tools <= 100`（命名 `^[a-z][a-z0-9_]{0,59}$`，只读工具须声明 `"readOnly": true` 适配 `plan` 模式）、`slots <= 20`（刷新间隔 `0` 或 `1000..600000 ms`）、`skills <= 50`、`mcpServers <= 10`（`stdio` 禁直接以通用 shell 如 `sh`/`bash`/`powershell` 作为命令）。
- **`configSchema`（非敏感配置）**：最多 30 字段，总 JSON `<= 64 KiB`，支持 `string` / `number` / `boolean` / `select`；自动拦截 JS 原型污染保留键及 `TOKEN`/`SECRET`/`PASSWORD`/`APIKEY`/`DATABASE_URL` 等敏感模式，凭据必须收口至 `manifest.auth`。
- **`manifest.auth`（敏感凭据）**：支持 1–6 种认证方式，覆盖 `cli_session`（白名单 9 款官方 CLI：`wrangler`/`gh`/`vercel`/`supabase`/`gcloud`/`railway`/`flyctl`/`firebase`/`eas`）、`oauth2`（授权码 + S256 PKCE，强制 HTTPS 防私网/云元数据）与 `token`（密文 AES-GCM 存入 SQLite `secrets` 表）。
- **权限风险与沙箱映射**：
  - 高危（`high`）：`fs:project-write`、`fs:user-credentials`、`docker:socket`、`mcp:stdio`、`process:*`/`shell:*`/`exec:*`/`system:*`；
  - 中危（`medium`）：`network:*`、`mcp:remote`、`fs:project-config`、`fs:project-db` 及未登记权限；
  - 低危（`low`）：`fs:project-read`。运行期按已批准权限集合映射为 OS 级沙箱边界，未知网络权限或平台不支持网络隔离时默认 fail-closed 拒绝启动。
- **npm 包供应链门禁**：核验 tarball SRI 完整性（`sha512 > sha384 > sha256`），禁止外部 git/file/http 依赖协议；若存在 10 类安装生命周期脚本且未获显式批准，零执行返回 `BUILD_APPROVAL_REQUIRED`；安装依赖始终携带 `--ignore-scripts` 并在 OS 沙箱内完成。

---

## 四、7 大原生界面插槽与 `PluginUINode` 组件

1. **7 大插槽标识常量**：
   - `conversation.composer.dock`（输入框停靠条）
   - `conversation.header.utilities`（对话顶栏工具胶囊）
   - `main`（全屏主工作区面板）
   - `sidebar.nav`（侧栏导航入口）
   - `right_panel`（常驻右侧标签页面板，在 Work 与 Aide 均就地展开）
   - `conversation.starter`（新对话空白引导卡）
   - `conversation.message.footer`（助手消息底栏操作）
2. **22 种原生 `PluginUINode` 组件**（净化上限：嵌套深度 `<= 12`、总节点 `<= 250`、单文本 `<= 32 KiB`、单下拉选项 `<= 200`）：
   - 布局容器（6）：`column`、`row`、`card`、`box`、`scroll`、`collapsible`
   - 展示与媒体（7）：`text`、`markdown`、`code`、`svg`、`badge`、`stat`、`progress`
   - 交互表单（6）：`list_item`、`button`、`input`、`textarea`、`select`、`toggle`
   - 辅助分隔（3）：`divider`、`spacer`、`empty`
3. **6 种确定性 Action（`PluginUIAction.Type`）**：
   - `dispatch`（仅 `worker` 且受高危权限门禁约束）
   - `call_tool`（仅限 `readOnly: true` 工具；顶层 `state` 独立传递，不注入工具入参 `payload`）
   - `insert_text`、`open_slot`、`copy_text`、`open_url`（仅允许非空主机 `http`/`https`）。
   - `config` 插件插槽仅支持静态 `view` 或非 `dispatch` / 非 `call_tool` 的静态动作。

---

## 五、声明式视觉与形象扩展规范

### 1. `theme` 外观主题（20 个标准令牌）

清单包含 `themes`（1–20 套，可附带 `runningCardEffects` 与 `reasoningHuds`），每套主题须同时提供 `light` 与 `dark` 色板（`background` 与 `text` 必填，色值匹配 `#RRGGBB` 或 `#RRGGBBAA`），完整 20 个标准令牌如下：

`background`、`gradientFrom`、`gradientTo`、`ambientGlow`、`ambientGlowSecondary`、`text`、`surface`、`surfaceHover`、`surfacePressed`、`border`、`textMuted`、`accent`、`accentHover`、`accentPressed`、`accentText`、`focus`、`selection`、`success`、`warning`、`danger`。

### 2. `genui-style` 生成式 UI 风格

清单包含 `styles`（1–20 套），跨桌面端与移动端同步消费：
- **13 个几何与图表令牌（`tokens`）**：`cardRadius`、`blockRadius`、`controlRadius`、`badgeRadius`、`borderWidth`、`density`（`compact|normal|relaxed`）、`shadow`（`none|subtle|elevated`）、`tableStriped`、`monoEmphasis`、`chartBarRadius`、`chartCurve`（`monotone|linear`）、`chartAreaOpacity`、`recommendStyle`（`top_bar|border|filled`）。
- **双模式色板（`light` / `dark`）**：12 个界面语义色（`cardBg`、`cardBorder`、`subSurfaceBg`、`subSurfaceBorder`、`accent`、`primaryBg`、`primaryText`、`mutedText`、`badgeBg`、`badgeText`、`tableHeaderBg`、`tableStripeBg`）加最多 **8 色** `chartColors` 数组。

### 3. `aide-avatar` 角色半身像扩展

清单包含 `avatars`（1–12 套），每套声明 `id`、`name`、`defaultShape`（`squircle|circle`）、`pokeLines`（2–8 条）、`palettes` 与 `anatomy`（自定义 SVG 路径 `d` 仅允许 `M/L/Q/C/Z` 指令，`<= 2000` 字符）：
- **3 种单 Bot 固定画风**：`pastel`（清新彩绘）、`ink`（极简线稿）、`night`（深色护眼），各含 10 项必填色、8 项可选色、`outlineScale` `[0.5, 1.3]` 与 `blushStyle`（`hatch|oval`）。
- **双姿态 8 态骨架**：正面姿态承载 `idle`、`done`、`sleeping` 与 950 ms 弹性戳一戳 `poke`；3/4 左侧工位姿态承载 `thinking`、`running`、`streaming`、`waiting`、`failed`。

---

## 六、开发工作流与社区上架

### 1. 官方 `reeve plugin` CLI

```sh
reeve plugin create my-plugin --template worker   # 模板：worker | slot | config | theme
reeve plugin verify ./my-plugin --json            # 离线清单、双语、预览图、安全与 SHA-256 校验
reeve plugin link ./my-plugin --scope @reeve      # 开发态链接并启用自动热重载
reeve plugin inspect my-plugin --json             # 查看权限、SHA-256 与运行状态
reeve plugin logs my-plugin --follow              # 追踪 200 条脱敏日志环
reeve plugin reload my-plugin                     # 排空在途请求并无损热重载 Worker
```

### 2. 社区投稿上架

独立开发的扩展无需迁移源码，托管在作者自有 GitHub 仓库后，向公开市场仓库 `MokitaStark/reeve-plugins` 的 `registry.json`（或独立市场索引 `community-registries.json`）提交轻量 JSON Pull Request 即可经自动校验上架。开发前也可通过以下命令加载官方 AI Skills 辅助生成与自检：

```sh
npx skills add MokitaStark/reeve-releases
```
