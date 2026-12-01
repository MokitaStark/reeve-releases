# `quick-starter` — Reeve 插件开发入门示例

本目录配合 [Reeve 插件与主题开发完整指南](../../../docs/plugin-development.md) 提供一个可直接复制改写的标准 Worker 插件模板（零第三方依赖，可独立运行）。

## 包含文件

- `reeve.plugin.json`：清单文件，声明 `manifestVersion: 1`、`contractVersion: 1`、`engines.reeve`、通用运行参数 `configSchema`、矢量图标 `icon.svg`、权限、只读/写入工具及内置技能。
- `locale/zh.json`、`locale/en.json`：中英双语元数据文件（标题、摘要与详情），桌面端随界面语言自动切换展示。
- `icon.svg`：纯静态安全矢量图标。
- `index.mjs`：零外部依赖 ESM 入口，兼容 Bun 与 Node.js，示范 `activate`、`ctx.effect` 自动生命周期资源回收、`deactivate`、`context.config` 读取、工作区路径与符号链接防穿越校验。
- `quick-starter.test.mjs`：标准单元测试，运行 `bun test ./examples/plugins/quick-starter` 即可验证。

## 安装与开发态调试

1. **CLI 快速校验与热重载链接**：
   ```bash
   reeve plugin verify ./examples/plugins/quick-starter
   reeve plugin link ./examples/plugins/quick-starter --approve-permissions fs:project-read,fs:project-write
   ```
2. **桌面端图形界面安装**：在桌面端 **设置 → 插件 → 安装本地插件** 选择本目录并启用（也可在详情页「插件配置」卡片实时调整 `notesDir`、`maxItems` 与 `includeHidden`）。
3. 启用后即可在对话中通过 `plugin_quick_starter__inspect_workspace` 与 `plugin_quick_starter__write_note` 调用。
