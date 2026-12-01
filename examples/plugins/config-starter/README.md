# config-starter · Reeve 零代码配置型插件模板

`config-starter` 是面向团队规范、工程 SOP 与静态快捷界面场景的 **零代码配置型插件（`kind: "config"`）** 官方入门模板。

与 `worker` 插件不同，配置型插件**不需要编写任何 `index.mjs` 运行代码、不启动后台 Worker 进程、不申请任何宿主权限（`permissions: []`）**，仅通过一份 `reeve.plugin.json` 即可为 Reeve 注入：

- **静态原生插槽（Plugin Slots）**：在输入框上方与新对话空白页提供一键快捷按钮；
- **领域知识技能包（Skills）**：随时通过 `read_skill` 或对话提及唤醒结构化工作流规范。

## 目录结构

- `reeve.plugin.json`：声明插件元信息（含 `manifestVersion: 1`、`contractVersion: 1`、`kind: "config"`、`engines.reeve`）、2 个静态插槽与 2 套工程交付 Skills。
- `icon.svg`：纯静态矢量图标（无脚本、无事件属性、无外链，且所有几何图元均显式声明可见 `fill`/`stroke`）。
- `config-starter.test.mjs`：零外部依赖的独立单元测试（复制本目录到仓库外即可直接运行）。

## 内置插槽与技能

### 静态插槽（`slots`）

| 插槽 ID | 标准位置 (`slot`) | 动作类型 | 作用 |
| --- | --- | --- | --- |
| `composer-dock` | `conversation.composer.dock` | `insert_text` | 对话输入框上方的一键 PR 自检与发版核对快捷条 |
| `starter-guide` | `conversation.starter` | `insert_text` | 新对话空白欢迎页的工程交付规范向导卡片 |

> 配置型插件严禁声明 `entry`、`tools`（必须为空数组 `[]`），其静态插槽仅可使用纯客户端动作（如 `insert_text`、`open_url` 等），禁止触发需要后台 Worker 响应的 `dispatch` 或 `call_tool`。

### 领域技能（`skills`）

| 技能名称 | 说明 |
| --- | --- |
| `pr-self-review` | 合并前工程自检清单：变更边界、密钥防泄、错误路径、定向验证与分级结论 |
| `release-readiness-checklist` | 发版就绪核对清单：协议同步、供应链安全门禁、回归验证、文档同步与回滚预案 |

## 本地校验、调试与安装

```bash
# 1. 运行独立单测（零第三方依赖）
bun test ./examples/plugins/config-starter

# 2. 使用官方 CLI 校验清单、图标与确定性 SHA-256
reeve plugin verify ./examples/plugins/config-starter

# 3. 链接为开发态插件（编辑 reeve.plugin.json 后自动重载生效）
reeve plugin link ./examples/plugins/config-starter --scope @reeve
```

也可直接在 Reeve 桌面端打开「设置 → 插件 → 安装本地插件」，选择本目录并启用。
