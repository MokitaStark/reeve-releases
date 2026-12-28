---
name: reeve-aide-avatar-dev
description: 设计、开发、预览校验并交付 Reeve Aide Bot 原生与自定义半身像简笔画头像（内置 13 套十二生肖 + 猫咪、3 种单 Bot 固定画风质感、双姿态 8 态状态机与戳一戳交互）。当用户通过创造模式（/create）或本地开发新增自定义 Aide 形象（如企鹅、考拉、小熊、机器人等）、维护 Go 桌面端与 Web 端统一渲染管线、校验 3 种单 Bot 固定画风（清新彩绘 pastel / 极简线稿 ink / 深色护眼 night）或导出声明式形象包（kind 为 aide-avatar 的 reeve.plugin.json）时，务必使用此技能。
---

# Reeve Aide Bot 形象开发与自定义创作准则

本准则同时覆盖 Reeve **已落地的 Go + Web 原生半身像头像引擎**，以及通过 **创造模式（`/create`）** 或本地插件包扩展自定义 Aide Bot 形象的完整规范。

与 `reeve-theme-dev` 一致，外部自定义 Aide 形象包采用**纯声明式 JSON 视觉扩展（`kind: "aide-avatar"`）**——不执行任何外部脚本，单清单上限 `256 KiB`，严格启用 `DisallowUnknownFields()` 校验；角色骨架由参数化矢量层描述，自动挂载 Reeve 统一的双姿态 8 态动画与临界阻尼弹簧过渡引擎。

---

## 0. 已落地原生架构速查（共享 Go 引擎 + 桌面端 + 移动端 + 后端 + Web）

| 层级 | 核心文件 | 职责 |
| --- | --- | --- |
| **共享协议** | `packages/protocol/project_work.go` | `Role` 字段 `avatarPreset`（13 套预设 ID）、`avatarStyle`（单 Bot 固定画风）、`avatarColor`、`avatarAccent` |
| **后端校验与模板** | `apps/backend/internal/service/{workflows.go,models.go}`、`apps/backend/internal/httpapi/avatar_sync_test.go` | 校验 13 套预设 ID（非法返回 400）、规范化 `pastel`/`ink`/`night`（兼容旧值 `clay`/`plush`/`paper`/`oled_light`/`oled_dark`/`auto`）、内置默认 Aide 模板与 `role_updated` 实时广播 |
| **Go 原生共享渲染引擎** | `packages/ui/aideavatar/{canvas2d.go,palette.go,presets.go,rig.go,draw_mascots.go,styles.go,render.go,avatar_test.go}` | 桌面端与移动端共用的零外部依赖 `mygo/ui.Painter` 矢量管线（13 形象 + 3 单 Bot 固定画风 + 8 态 + 950ms 戳一戳 + 离线 PNG 视觉验收测试） |
| **桌面端接入与新建/编辑 UI** | `apps/desktop/internal/aide/avatar/alias.go`、`apps/desktop/internal/workbench/aideui/aide_contact_dialog.go` | 复导出 `reeve.local/ui/aideavatar`；13 形象实时缩略选择器 + **新建 Bot 时 3 画风固定选择，编辑已有 Bot 时锁定只读（`已固定 · ...`），严禁全局统一切换** |
| **移动端原生接入** | `apps/mobile-native/internal/uiapp/{aide_view_drawer.go,aide_group_sheet.go,aide_view_room.go,app.go,aide_avatar_test.go}` | 收件箱列表、私聊详情顶栏、群聊成员与执行抽屉、群聊气泡全量接入 `reeve.local/ui/aideavatar`，经 `role_updated` 实时同步且严格隔离移动端明暗主题 |
| **Web 端 Canvas2D 同步引擎** | `apps/web/src/components/desktop/{botAvatarPresets.ts,botAvatarRenderer.ts,BotAvatar.tsx}` | 与 Go 端 1:1 对齐的 13 形象 + 3 单 Bot 固定画风 + 8 态 + 悬停眼神跟随 + 点击戳一戳 + `IntersectionObserver` 离屏 0 FPS 节能 |

### 内置 13 套预设形象（十二生肖 + 猫咪）
默认开箱即用，按十二生肖顺序 + 猫咪排列：
`rat`（小鼠）· `ox`（小牛）· `tiger`（小虎）· `rabbit`（小兔）· `dragon`（小龙）· `snake`（小蛇）· `horse`（小马）· `goat`（小羊）· `monkey`（小猴）· `rooster`（小鸡）· `dog`（小狗）· `pig`（小猪）· `cat`（猫咪，主助手默认）。

---

## 1. 视觉与构图铁律

设计或维护任何内置/自定义形象前，必须遵守以下 **7 条**经实测沉淀的硬性规范：

1. **88% 满版半身像（Half-Body Bust），严禁悬浮小图标与 3D 玻璃球**
   - 角色主体填满头像框约 **88%** 的视觉面积（绘制半径 `charR = 0.90 * halfSize`，`<= 24px` 时放大至 `0.94 * halfSize`）。
   - 躯干肩膀必须自然延伸并裁切于容器底边（`y = +1.18`），禁止把完整全身缩成小人悬浮在圆球中央。
   - 禁止叠加厚重 3D 球面高光或拟物反光层，保持干净的纯平底色，确保在 `32px / 36px` 暗黑侧边栏一眼可读。

2. **三种单 Bot 固定画风质感（新建时固定，严禁全局统一切换）**
   每个 Bot 在**创建时**选定并永久固定一种画风，存在该 Bot 自身的 `avatarStyle` 上；**严禁受任何全局主题开关或设置项统一覆写**（编辑已有 Bot 时该画风展示为只读锁定态）：
   - **`pastel`（清新彩绘，新建默认）**：柔和低饱和平底（晴空蓝/薄荷绿/暖杏奶等）+ 饱和双色毛色 + 奶油色脸心/胸腹 + 柔和描边（`outlineScale = 0.72`）。
   - **`ink`（极简线稿）**：纯白/暖白纸底 + 炭黑粗外轮廓（`outlineScale = 1.0`）+ 战略性实心墨块（毛斑/鬃毛/领饰/爪尖）+ 腮红短斜线，干脆利落。
   - **`night`（深色护眼）**：深炭纯底 + 顶部到极底丝滑线性渐变（`rgba(255,255,255,0.03) → rgba(0,0,0,0.22)`，零硬边色带）+ 高对比暖亮角色主色（暗毛色自动提亮亮度，避免在暗底糊成一团），无缝融入暗黑宿主侧边栏。
   - *历史兼容映射*：`clay` / `plush` / `auto` / `""` → `pastel`；`paper` / `oled_light` → `ink`；`oled_dark` → `night`。

3. **头像框与右下角角标安全区**
   - 必须同时兼容**圆角方形（Squircle，`r = 0.255 * size`）**与**正圆（Circle）**裁切。
   - 右下角状态角标采用暗色/宿主底抠边圆环，在小尺寸会占据 **`x > +0.58, y > +0.58`** 区域。
   - **工位布局硬约束**：所有工作态统一采用**电脑在左（`x = -0.88 .. -0.05`）、角色坐右（`bodyX ≈ +0.22`）朝左（`←`）**的 3/4 侧身构图，电脑与核心互动动作完全避开右下角状态角标。

4. **纯矢量归一化坐标与零文字原语（Go `ui.Path` 1:1 兼容）**
   - 所有角色几何坐标定义在归一化 **`[-1, 1]`** 坐标系内（原点位于 `(0.5 * size, 0.54 * size)`，下边缘溢出至 `y = +1.18` 供底边裁切）。
   - 严禁使用 `fillText` / `strokeText`、位图贴图、`<foreignObject>` 或外部字体；哪怕是问号 `?`、感叹号 `!`、休眠 `z Z` 也必须用纯矢量路径绘制。
   - 矢量路径仅允许 `moveTo / lineTo / quadraticCurveTo / bezierCurveTo / arc / ellipse / closePath`（对应 SVG `M / L / Q / C / Z`）。

5. **六档尺寸与微尺寸分级（Micro-LOD）**
   必须覆盖桌面端与 Web 端全部真实尺寸：`18px`、`24px`、`32px`、`36px`、`60px` 及 `160px` 展示态：
   - **`<= 24px`（微尺寸模式）**：自动隐藏鼻孔、腮红、内耳细节、键盘键帽、屏幕光晕与所有悬浮道具；外轮廓线宽加粗至 `0.072 * outlineScale`，仅靠剪影、眼神与角标传达状态。
   - **`28px ~ 36px`（侧边栏高频尺寸）**：保留简洁主道具（气泡/问号/声波/红警 `!`）与侧面电脑 `\_` 剪影，隐藏敲键盘碎火花（`>= 44px` 才显示）。
   - **`>= 60px`（大尺寸/主卡片）**：展示完整细节、击键火花、屏幕柔光与戳一戳气泡。

6. **图层遮挡与肢体防穿帮铁律**
   - **自底向上标准渲染顺序**：`背景纯底（及 Night 线性渐变）` → `背饰（飘鬃/背鳍/兜帽/尾巴）` → `半身躯干 + 胸腹/领饰` → `头部（耳/角/冠 → 头轮廓与毛斑/口鼻 → 前额装饰 → 五官）` → `工位桌面 + 屏幕柔光 + 电脑底座与键帽` → `远侧前肢 armL` → `近侧前肢 armR` → `倾斜电脑屏盖 + 红警/火花` → `休眠暗幕` → `状态悬浮道具（确保弯月与 z Z 位于暗幕之上）` → `容器描边` → `裁切外右下角状态角标`。
   - **肩关节无缝衔接**：手臂/前爪填充与裁切爪尖时使用完整闭合路径；描边轮廓时必须重新 trace **肩根开放的 U 形路径**，让肢体自然从躯干长出，严禁在路径覆写后直接 `stroke()`。
   - **屏幕柔光层级**：屏幕柔和光晕必须画在桌面层（手蹄之前）且用短弧形收尾，严禁拉成直角矩形盖在角色脸颊或手蹄上。

7. **色域与明度单位防踩坑**
   - Go 端 `palette.go` 的 `HexToHSL` / `HSLToHex` 与 Web 端 `botAvatarPresets.ts` 均采用 **`h ∈ [0, 360)`、`s ∈ [0, 100]`、`l ∈ [0, 100]`** 百分制单位（而非 `0..1`），改写调色逻辑时切勿混用小数制。

---

## 2. 双姿态 8 态 + 戳一戳状态机契约

所有内置与自定义形象均通过统一的骨骼驱动变量（`Rig`）响应 Reeve 全部 8 个标准状态 + 戳一戳交互。核心原则：**干活相关状态统一 3/4 左侧身在工位面对电脑，非干活状态统一正面朝向用户**，切态时通过 `side: 0 ↔ 1` 丝滑转身。

| 分组 | 状态 ID | 中文名 | `side` | `laptop` | 帧率 | 姿态、表情与道具语义 |
| --- | --- | --- | --- | --- | --- | --- |
| **正面非干活** | `idle` | 空闲待机 | `0` | `0` | **15 FPS** | 正面放松轻呼吸（胸腹微起伏 + 自然眨眼），周期性左右好奇张望歪头、轻快抖耳与胸前微晃；悬停时眼神与头部顺滑跟随 |
| **侧身工位** | `thinking` | 深度思考 | `1` | `1` | 24 FPS | 3/4 朝左盯屏，远手搭键盘、近手托腮微点，左上空域飘 3 颗错峰呼吸思绪圆点 |
| **侧身工位** | `running` | 工作中 | `1` | `1` | 30 FPS | 3/4 前倾，双爪高频交替敲键盘 + 金色击键火花，专注斜眉/轻笑，右下琥珀呼吸旋转弧 |
| **侧身工位** | `streaming` | 正在回复 | `1` | `1` | 30 FPS | 3/4 侧身，远手轻敲、近手在桌面上方比划解释，嘴型随节奏开合，左侧扩散 2 道声波弧 |
| **侧身工位** | `waiting` | 等待审批 | `0.88` | `1` | 24 FPS | 停手微微侧首回望用户，远手搭键边、近手礼貌举起轻晃，左上空域悬浮橙色矢量 `?` |
| **正面欢呼** | `done` | 任务完成 | `0` | `0` | 24 FPS | 收工庆功弹性跳：左爪高举挥舞、右爪骄傲拍胸（避让右下绿勾），饱满弯笑眼 + 开口欢笑，上方空域飘散金/绿双色星光与彩带圆点 |
| **侧身工位** | `failed` | 异常过载 | `1` | `1` | 24 FPS | **严禁死亡 `X X` 眼 / 骷髅 / 晕圈**：保持鲜活抢修感——白眼巩膜惊慌盯屏 + 担忧八字眉 + 波浪惊呼嘴，远手急敲键盘抢修、近手扶右颊，电脑冒 2 缕红热蒸汽 + 右上冷汗滴 |
| **正面休眠** | `sleeping` | 休眠/离线 | `0` | `0` | 15 FPS | 深度蜷缩打盹：头更低更慵懒右倾、双耳放松下垂、双爪紧拢垫下巴，嘴角随慢呼吸鼓缩半透明睡泡；先铺 `0.16` 午夜暗幕再绘左上金色月牙与右上 `z Z` 使其清晰微亮 |
| **交互彩蛋** | `poke` | 戳一戳 | `0` | `0` | 950ms | 阻尼谐振弹性挤压拉伸，立刻转回正面张爪 `> <` 笑眼，弹出随机性格气泡台词 |

### 丝滑动效与省电约束
- **临界阻尼插值**：每个实例独立缓存当前 `Rig`，按帧间隔 `dt` 使用 `damp(cur, target, speed, dt) = cur + (target - cur) * (1 - exp(-speed * dt))` 插值，并采用**错峰刚度**（转向 `11`、身体 `12`、手爪 `16`、耳部 `9.5`、道具淡入 `9~10`）营造手绘弹性。
- **有机曲线**：所有敲击、呼吸、气泡起伏优先使用平滑余弦脉冲 `softPulse(phase, p)` 与 `smoothstep`，禁止三角波折角或单帧突变眨眼（眨眼须压扁眼高并同步淡出高光点）。
- **道具循环零跳帧**：声波、过热蒸汽、冷汗、休眠 `z Z` 均乘以 `sin(p * π)` 包络，出生和消散透明度均为 `0`。
- **省电与减动效**：`idle` 默认运行轻量 **15 FPS** 呼吸与微动；开启 `ReduceMotion`（或 Web 端离屏/标签页隐藏）时严格锁定 **0 FPS** 静态帧，同时完整保留各状态可区分的静态姿势与表情。

---

## 3. 声明式形象清单规范（`kind: "aide-avatar"`）

在 `.reeve/plugins/<plugin-id>/reeve.plugin.json` 中编写，单文件上限 **`256 KiB`**，启用 `DisallowUnknownFields()`（严禁写入 `tools`、`entry`、`slots`、`permissions` 等非本类型字段）。

### 3.1 顶层与角色清单字段

| 字段 | 必填 | 校验规则 |
| --- | --- | --- |
| `manifestVersion` | 可选 | 清单版本，填 `1` 或省略（当前仅支持 `1`） |
| `contractVersion` | 可选 | 插件契约版本，填 `1` 或省略（`1..HostPluginContractVersion`） |
| `id` | 是 | 匹配 `^[a-z0-9][a-z0-9-]{0,63}$`（推荐以 `-avatar` 或 `-avatars` 结尾） |
| `name` | 是 | 形象包显示名称，1～120 字符 |
| `version` | 是 | 标准 SemVer：`^\d+\.\d+\.\d+(?:-[a-zA-Z0-9.-]+)?$` |
| `kind` | 是 | 固定为 `"aide-avatar"` |
| `description` | 推荐 | 形象风格与人设简介（<= 4000 字符） |
| `author` | 可选 | 作者或团队名称（<= 200 字符） |
| `icon` | 可选 | 包内 `.svg` 或位图相对路径，或内置图标名 |
| `engines` | 可选 | 宿主版本兼容性对象，如 `{ "reeve": ">=0.1.020" }` |
| `avatars` | 是 | 数组，包含 **1～12 个**角色定义，角色 `id` 不可重复且匹配 `^[a-z0-9][a-z0-9_-]{0,47}$` |

### 3.2 单个角色对象（`avatars[]`）结构

| 字段 | 必填 | 说明 |
| --- | --- | --- |
| `id` | 是 | 角色唯一标识（如 `"orange-cat"`、`"shiba-inu"`） |
| `name` | 是 | 角色中文/展示名（1～40 字符，如 `"橘猫 · Momo"`） |
| `species` | 推荐 | 物种或原型标签（如 `"cat"`、`"dog"`、`"penguin"`、`"robot"`） |
| `tagline` | 推荐 | 10～30 字视觉锚点说明（如 `"圆耳大脸 · 额头虎纹 · 红色铃铛"`） |
| `defaultShape` | 可选 | `"squircle"`（默认）或 `"circle"` |
| `pokeLines` | 是 | 2～8 条中文/多语短台词，每条 2～32 字符 |
| `palettes` | 是 | 必须同时提供 `pastel`、`ink`、`night` 三个对象（新建 Bot 时三选一固定） |
| `anatomy` | 是 | 参数化解剖图层定义（见 3.4），自动接入 3/4 侧身转向与 8 态骨骼 |
| `personality` | 可选 | 细微性格偏置（`runningEyeMode`、`thinkingMouthMode`、`headRestRot`） |

### 3.3 调色板令牌（`palettes.{pastel|ink|night}`）

所有颜色必须严格匹配 **`^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$`**（禁止 `#FFF`、`rgb()`、`hsl()`）：

| 令牌 | 必填 | 用途 |
| --- | --- | --- |
| `bg` | **是** | 头像纯净平底色 |
| `outline` | **是** | 主轮廓炭墨色 |
| `body` | **是** | 躯干/肩部主色 |
| `belly` | **是** | 胸腹双色浅块（小尺寸提升立体感与识别度） |
| `head` | **是** | 头部主色 |
| `muzzle` | **是** | 下半脸口鼻区色 |
| `marking` | 推荐 | 斑纹/刘海/花斑/鬃毛强调色（`ink` 模式下建议与 `outline` 同色形成高级墨块） |
| `earInner` | 推荐 | 内耳浅色 |
| `accessory` | 推荐 | 领饰（项圈/领巾/领结）主色 |
| `paw` | **是** | 前肢主色 |
| `pawTip` | **是** | 爪尖/蹄尖/袖口色（敲键盘时清晰锚定触点） |
| `eye` | **是** | 瞳孔与五官线条色 |
| `blush` | 推荐 | 腮红主色 |
| `accent` | **是** | 品牌强调色（声波、高亮细节） |
| `desk` | 推荐 | 工位桌面色（省略时按画风回落默认桌色） |
| `laptopBody` | 推荐 | 笔记本外壳机身色（省略时回落默认） |
| `screenGlow` | 推荐 | 屏幕显示条与柔光主色（6 位 `#RRGGBB`） |
| `propInk` | 推荐 | 思绪气泡与休眠 `z Z` 道具色（深色 `night` 模式下务必使用浅亮色如 `#CBD5E1` 保证高对比） |
| `outlineScale` | 可选 | 轮廓倍率（`0.5 ~ 1.3`，推荐 `pastel: 0.72`、`ink: 1.0`、`night: 0.92`） |
| `blushStyle` | 可选 | `"hatch"`（斜线，推荐 `ink`）或 `"oval"`（柔椭圆，推荐 `pastel`/`night`） |

### 3.4 参数化解剖图层（`anatomy`）

所有几何图层声明在正面标准坐标（`[-1, 1]`）下，渲染引擎在 `side: 0 → 1` 时会自动施加 3/4 左侧身透视偏移：

- **`torso`**：`shoulderWidth`（`0.58 ~ 0.84`）、`bellyRx`（`0.28 ~ 0.50`）、`accessory`（`"collar_bell" | "scarf" | "bowtie" | "hoodie" | "none"`）。
- **`head`**：`contour`（`"bean" | "round" | "oval"`）、`width`（`0.48 ~ 0.64`）、`topY`（`-0.62 ~ -0.52`）、`bottomY`（`0.35 ~ 0.42`）、`eyeY`（`-0.16 ~ -0.06`）、`eyeSpacing`（`0.20 ~ 0.28`）、`eyeRadius`（`0.075 ~ 0.098`）、`muzzle`（`{ y, rx, ry, noseStyle: "nostrils" | "triangle" | "button" | "beak" | "none", whiskers?: boolean }`）。
- **`ears`**：`style`（`"round" | "pointed" | "upright" | "floppy" | "custom"`）、`anchorX`（`0.24 ~ 0.54`）、`anchorY`（`-0.52 ~ -0.28`）、`scale`（`0.7 ~ 1.3`）、`leftColorToken` / `rightColorToken`、`customPath`。
- **`markings`**（0～4 个，头内裁切）、**`topDecor`**（0～3 个，头顶角/冠/刘海）、**`backDecor`**（0～2 个，背饰，支持 `waveAmplitude`）。
- **`paws`**：`radius`（`0.115 ~ 0.142`）、`tipStyle`（`"hoof" | "mitten" | "pad" | "wing"`）。

> **构图防碰撞校验**：
> - `markings` 不得遮挡正面及 3/4 侧身左眼区域（眼睛上方至少留 `0.06` 净空）；
> - `topDecor` 最高点与长耳耳尖（参考小兔 `y = -0.94`）不得贴紧头像框顶边被裁切；
> - `ears` 最外缘不得超过 `|x| = 0.92`。

---

## 4. 完整示例模板：橘猫（`orange-cat-avatar/reeve.plugin.json`）

```json
{
  "id": "orange-cat-avatar",
  "name": "橘猫工位搭子",
  "version": "1.0.0",
  "kind": "aide-avatar",
  "author": "Custom Studio",
  "description": "圆脸大橘猫 Aide 半身像，支持清新彩绘/极简线稿/深色护眼三套单 Bot 固定画风与完整侧身工位 8 态状态机。",
  "avatars": [
    {
      "id": "orange-cat",
      "name": "大橘 · Momo",
      "species": "cat",
      "tagline": "立耳虎斑 · 粉红小鼻 · 铃铛项圈 · 专心敲码",
      "defaultShape": "squircle",
      "pokeLines": [
        "喵？别戳肚皮，代码还没保存！",
        "咕噜咕噜～摸一下加个需求哦",
        "键盘暖呼呼的，正在全力敲码喵",
        "喵呜！再戳要小鱼干补偿啦"
      ],
      "palettes": {
        "pastel": {
          "bg": "#C6F0E4",
          "outline": "#232129",
          "body": "#F3A354",
          "belly": "#FFF7E8",
          "head": "#F5AD62",
          "muzzle": "#FFF8EC",
          "marking": "#C96A2B",
          "earInner": "#F7B9B2",
          "accessory": "#E05A47",
          "paw": "#F3A354",
          "pawTip": "#FFF7E8",
          "eye": "#1F1D24",
          "blush": "#F48B8B",
          "accent": "#F97316",
          "desk": "#EFE6D8",
          "laptopBody": "#E2E8F0",
          "screenGlow": "#38BDF8",
          "outlineScale": 0.72,
          "blushStyle": "oval"
        },
        "ink": {
          "bg": "#FFFFFF",
          "outline": "#16181D",
          "body": "#FFFFFF",
          "belly": "#F4F5F7",
          "head": "#FFFFFF",
          "muzzle": "#FFFFFF",
          "marking": "#16181D",
          "earInner": "#E5E7EB",
          "accessory": "#16181D",
          "paw": "#FFFFFF",
          "pawTip": "#16181D",
          "eye": "#16181D",
          "blush": "#16181D",
          "accent": "#F97316",
          "desk": "#F1F3F6",
          "laptopBody": "#E4E8EE",
          "screenGlow": "#38BDF8",
          "outlineScale": 1.0,
          "blushStyle": "hatch"
        },
        "night": {
          "bg": "#1A222E",
          "outline": "#0D1016",
          "body": "#E99B52",
          "belly": "#FFF3E0",
          "head": "#F0A862",
          "muzzle": "#FFF6E8",
          "marking": "#A85522",
          "earInner": "#F2B5AE",
          "accessory": "#F06449",
          "paw": "#E99B52",
          "pawTip": "#FFF3E0",
          "eye": "#13161C",
          "blush": "#F48B8B",
          "accent": "#FDBA74",
          "desk": "#293242",
          "laptopBody": "#64748B",
          "screenGlow": "#38BDF8",
          "propInk": "#CBD5E1",
          "outlineScale": 0.92,
          "blushStyle": "oval"
        }
      },
      "anatomy": {
        "torso": { "shoulderWidth": 0.74, "bellyRx": 0.42, "accessory": "collar_bell" },
        "head": {
          "contour": "round",
          "width": 0.58,
          "topY": -0.56,
          "bottomY": 0.38,
          "eyeY": -0.10,
          "eyeSpacing": 0.23,
          "eyeRadius": 0.088,
          "muzzle": { "y": 0.16, "rx": 0.30, "ry": 0.18, "noseStyle": "triangle", "whiskers": true }
        },
        "ears": { "style": "pointed", "anchorX": 0.34, "anchorY": -0.44, "scale": 1.0, "leftColorToken": "head", "rightColorToken": "head" },
        "markings": [
          {
            "shape": "path",
            "d": "M -0.14 -0.58 L -0.08 -0.38 L -0.02 -0.58 L 0.04 -0.36 L 0.10 -0.58 L 0.16 -0.40 L 0.20 -0.58 Z",
            "colorToken": "marking",
            "parallax": -0.08
          }
        ],
        "topDecor": [],
        "backDecor": [
          {
            "shape": "path",
            "d": "M 0.48 0.78 C 0.84 0.68 0.90 0.24 0.76 0.04 C 0.68 -0.04 0.58 0.06 0.64 0.20 C 0.72 0.36 0.66 0.56 0.42 0.64 Z",
            "colorToken": "body",
            "waveAmplitude": 0.08
          }
        ],
        "paws": { "radius": 0.128, "tipStyle": "mitten" }
      },
      "personality": { "runningEyeMode": "squint", "thinkingMouthMode": "flat", "headRestRot": -0.03 }
    }
  ]
}
```

---

## 5. `/create` 创造模式与原生开发端到端工作流

### Step 1 · 锁定 3 个记忆点（30 秒内定稿）
从用户描述中提炼 **3 个一眼可辨的剪影/配色锚点**（避免细节堆砌导致 32px 糊成一团）：
1. **顶部轮廓特征**（耳型 + 头顶物：如立耳虎纹、垂耳长兔耳、鎏金龙角、三瓣红鸡冠、天线呆毛）；
2. **脸部双色反差**（主毛色 + 奶油色口鼻/脸心，以及 `ink` 模式下的实心墨块分布）；
3. **胸口饰物与性格台词**（铃铛/领巾/蝴蝶结/帽衫 + 3～4 条符合人设的戳一戳台词）。

### Step 2 · 生成声明式清单并运行静态校验
在 `.reeve/plugins/<plugin-id>/reeve.plugin.json` 写入清单，并立即运行下方单行 Node 校验器，确保 **0 未知字段、全合法 Hex 色、无越界坐标、文件 `<= 256 KiB`**：

```bash
node -e '
const fs = require("node:fs");
const p = process.argv[1];
const raw = fs.readFileSync(p, "utf8");
if (Buffer.byteLength(raw) > 256 * 1024) throw new Error("清单超过 256 KiB 上限");
const m = JSON.parse(raw);
const allowedTop = new Set(["manifestVersion","contractVersion","id","name","version","kind","description","author","icon","engines","avatars"]);
for (const k of Object.keys(m)) if (!allowedTop.has(k)) throw new Error("未知顶层字段: " + k);
if (m.kind !== "aide-avatar") throw new Error("kind 必须为 aide-avatar");
if (!/^[a-z0-9][a-z0-9-]{0,63}$/.test(m.id)) throw new Error("id 格式无效: " + m.id);
if (!/^\d+\.\d+\.\d+(?:-[a-zA-Z0-9.-]+)?$/.test(m.version)) throw new Error("version 非标准 SemVer");
if (!Array.isArray(m.avatars) || m.avatars.length < 1 || m.avatars.length > 12) throw new Error("avatars 数量须为 1~12");

const hexRe = /^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/;
const pathRe = /^[MLQCZmlqcz0-9.,+\-\s]+$/;
const reqPal = ["bg","outline","body","belly","head","muzzle","paw","pawTip","eye","accent"];
const allowPal = new Set([...reqPal,"marking","earInner","accessory","blush","desk","laptopBody","screenGlow","propInk","outlineScale","blushStyle"]);
const seen = new Set();

for (const av of m.avatars) {
  if (!/^[a-z0-9][a-z0-9_-]{0,47}$/.test(av.id) || seen.has(av.id)) throw new Error("角色 id 无效或重复: " + av.id);
  seen.add(av.id);
  if (!Array.isArray(av.pokeLines) || av.pokeLines.length < 2 || av.pokeLines.length > 8) throw new Error(av.id + " pokeLines 须为 2~8 条");
  for (const mode of ["pastel","ink","night"]) {
    const pal = av.palettes?.[mode];
    if (!pal) throw new Error(`${av.id} 缺少画风调色板: ${mode}`);
    for (const k of Object.keys(pal)) {
      if (!allowPal.has(k)) throw new Error(`${av.id}.${mode} 未知调色板字段: ${k}`);
      if (k === "outlineScale") { if (typeof pal[k] !== "number" || pal[k] < 0.5 || pal[k] > 1.3) throw new Error("outlineScale 越界"); }
      else if (k === "blushStyle") { if (!["hatch","oval"].includes(pal[k])) throw new Error("blushStyle 无效"); }
      else if (!hexRe.test(pal[k])) throw new Error(`${av.id}.${mode}.${k} 非合法 Hex: ${pal[k]}`);
    }
    for (const rk of reqPal) if (!pal[rk]) throw new Error(`${av.id}.${mode} 缺少必填色: ${rk}`);
  }
  for (const layerKey of ["markings","topDecor","backDecor"]) {
    for (const item of (av.anatomy?.[layerKey] || [])) {
      if (item.shape === "path" && (!item.d || !pathRe.test(item.d))) throw new Error(`${av.id}.${layerKey} 路径含非法指令`);
    }
  }
}
console.log("Aide 形象清单校验通过:", m.id, "共", m.avatars.length, "个角色");
' ./.reeve/plugins/<plugin-id>/reeve.plugin.json
```

### Step 3 · 交互式预览 / 全端同步
- **自定义扩展预览**：使用 `reeve plugin verify <dir>` 校验清单结构，并通过下方 Go 离线光栅验收图（`TestExportVisualReviewSheets`）或 Web 端 `BotAvatar.tsx` 核验 3 画风、方/圆头像框、6 档尺寸与 8 态全景矩阵（旧根目录临时 `aide-bot-avatar-preview.html` 已清理移除）。
- **内置预设开发**：同步更新 `packages/ui/aideavatar/{presets.go,draw_mascots.go}`（桌面与移动端自动共享）、`apps/backend/internal/service/workflows.go` 校验白名单，以及 `apps/web/src/components/desktop/{botAvatarPresets.ts,botAvatarRenderer.ts}`。

### Step 4 · 强制离线视觉验收（Visual Self-Review）
**严禁未经视觉自检直接交付给用户！**

- **Go 原生共享渲染器一键导出真实光栅 PNG 验收图**（直接驱动 `mygo/ui.Painter` 渲染全部 13 形象 × 3 画风与全 8 态 + 戳一戳）：
  ```bash
  cd packages/ui
  REEVE_AVATAR_VISUAL_OUT_DIR=/tmp/avatar_review go test ./aideavatar -run TestExportVisualReviewSheets -v
  # 输出：
  #   /tmp/avatar_review/sheet_13_presets_3_styles.png
  #   /tmp/avatar_review/sheet_8_states_poke.png
  ```
- **Web 端构建与类型检查**：
  ```bash
  cd apps/web && npm run typecheck && npm run build
  ```

生成验收图后，必须逐格目视核对以下 **8 项验收清单**：
- [ ] **轮廓满版**：半身像是否占满 ~88% 画面且底边自然裁切，耳尖/头角不顶边裁切？
- [ ] **32px 秒认**：缩小到 `32px / 36px` 侧边栏时，物种特征（耳型/斑纹/配饰）是否一眼可辨？
- [ ] **3/4 侧身自然**：`thinking / running / streaming / waiting / failed` 5 个工位态是否自然朝左看电脑，远侧眼/耳透视协调？
- [ ] **肢体与表情健康无穿帮**：手爪肩根无黑线截断、无黑块糊脸；`failed` 严禁死亡 `X X` 眼，须为白眼惊慌抢修；`done` 非对称挥手拍胸避让右下角标；`running` 敲键盘准确落于键帽？
- [ ] **电脑与光晕干净**：侧面电脑 `\_` 轮廓清晰，屏幕柔光不硬切角色脸部或手爪？
- [ ] **道具零遮挡与层次清晰**：思绪点、声波弧、问号 `?`、`done` 彩带星光、`failed` 红警 `!` + 过热蒸汽 + 冷汗、`sleeping` 金色月牙（绘于暗幕之上）+ 睡泡 + `z Z` 均处于清晰留白区，不压耳尖/头角？
- [ ] **角标零冲突**：右下角状态角标不遮挡电脑、不截断手部关键动作？
- [ ] **三画风独立固定且零文字**：`pastel / ink / night` 均清晰高对比（Night 无硬边色带、Ink 无大面积黑糊底），单 Bot 画风固定不随全局统一切换，且全代码零 `fillText / strokeText`？

### Step 5 · 安装启用与回归验证
- **自定义插件包**：交付校验通过的 `.reeve/plugins/<plugin-id>/reeve.plugin.json` 与预览页；宿主支持 `install_plugin` 时走安全预检与审批卡安装。
- **原生内置改动**：必须同时通过 `packages/protocol`、`packages/ui`、`apps/backend`、`apps/desktop`、`apps/mobile-native` 的 `go build ./...` 与头像单测（含 `packages/ui/aideavatar`、`TestRoleAvatarEndpointAndRoleUpdatedDelta`、`apps/mobile-native/internal/uiapp` 头像单测），以及 `apps/web` 的 `npm run typecheck && npm run build`。
