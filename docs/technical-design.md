# 《不服Solo》技术实现文档（Godot）

> 版本：v0.1，2026-11-02。状态：代码生成基线；界面/地图/移动原型已实施，进度见 [实施状态](implementation-status.md)。
> 产品依据：[游戏设计文档](game-design.md)。本文件定义工程、模块、数据、执行顺序与验收，不替代玩法规则。
> 已确定使用 **Godot**，目标仍为**微信小游戏**，先做单机 PvE，再扩展好友 PvP。
> 环境确认：本机官方 Godot 4.7.2 的本地工程、行为检查与真实窗口原型已运行；微信导出和手机真机测试尚未进行。

## 1. 实施原则与工程现状

### 1.1 规则优先级

用户最新明确要求 > 游戏设计文档 > 本文技术契约 > 实现细节。玩法有歧义时先更新文档；不要在代码生成时自行添加装备、永久属性、跨层继承、死亡上限或其他胜负条件。

第一版交付三职业、九主动技能、升级三选一、兵线与敌方双塔、一个两阶段 Boss、无限满血复活、独立层挑战、本地解锁与纪录。服务端、登录、正式 PvP、装备、联网排行榜和长局中途存档不进入本期。

### 1.2 当前仓库

- 原有根目录保留微信官方 JavaScript 射击示例；当前 Godot 原型在 `godot/`。
- 根 `game.js` 引用 `js/main`，`js/render.js` 创建 Canvas；根 `game.json` 当前为竖屏。
- 现有根 `project.config.json` 保存微信项目身份；新工程入口为 `godot/project.godot`，通过 `tools/build_wechat.py` 生成 `build/wechat/`，构建与调试见 `docs/wechat-debugging.md`。
- 新 Godot 源码放入 `godot/`，微信导出放入 `build/wechat/`，原示例暂保留，不并入新运行时。
- 微信开发者工具以后打开 **`build/wechat/`**，不再打开原示例根目录；Godot 编辑器打开 **`godot/project.godot`**。
- AppID 从现有配置读取并显式传给导出配置，不手写另一套身份、不把私有设置提交到公开资源。
- 导出文件由模板/工具生成，不将旧 `game.js` 与 Godot 启动脚本混用。
- 本机编辑器为 `/Applications/Godot.app/Contents/MacOS/Godot`，版本输出 `4.7.2.stable.official.ed1daf0bf`；通用二进制包含 arm64，匹配本机 Apple Silicon。暂保留该版本，微信模板仍须单独验证，不能据此标记 T00/T01 完成。

### 1.3 Godot 的使用边界

充分使用 Godot 的场景、资源、Control、AnimationPlayer、导入管线和调试工具。战斗规则采用可无界面运行的 GDScript 对象，避免把全部游戏写成互相查找节点的脚本。

先用占位网格跑通操作与规则，再替换模型、动画、音效。第一版不自研编辑器、不套完整 ECS、不做通用可视化技能编排器，不为未来 PvP 先实现回滚网络。

## 2. 技术栈与微信导出路线

### 2.1 推荐基线

| 领域 | 选择 | 约束 |
| --- | --- | --- |
| 引擎 | 本机官方 Godot 4.7.2，先保留作工程候选 | 先验证适配路线 D；编辑器、导出模板、桥接 SDK 的组合由 T00/T01 实测后锁定 |
| 语言 | 静态类型 GDScript | 不使用 C#、TypeScript、GDExtension 作为首发前置 |
| 渲染 | Compatibility，轻量 3D | 桌面开发同样用 Compatibility，不依赖 Forward+/Mobile 专属特性 |
| 导出 | 经验证的第三方微信适配模板/整合工具 | 普通 HTML5 导出不能直接视为小游戏包 |
| 线程 | 游戏逻辑单线程 | 不自行依赖浏览器 SharedArrayBuffer、Worker 或原生线程 |
| UI | Control + CanvasLayer + Theme | 中文字体随包导入，使用引擎布局与触摸体系 |
| 逻辑 | RefCounted 对象 + 集中固定步长系统 | 规则不依赖 Node3D、动画、真实时钟、微信 API |
| 地面碰撞 | 平面数学、空间哈希、扫掠与滑动 | 不以 3D 刚体模拟作为单位战斗权威 |
| 数据 | 自定义 Resource + `.tres` | 静态定义与本局可变状态分离 |
| 测试 | Godot headless 场景/规则测试 | 无需微信运行时；真机兼容性另验收 |
| 保存 | 平台存储适配 | 桌面用 `user://`，微信用已验证的持久存储能力 |
| 构建工具 | Godot CLI + 小型脚本 | 使用锁定编辑器与模板，无界面检查可重复执行 |

Godot 官方 Web 导出使用 WebAssembly 与 WebGL 2，采用 Compatibility；目前官方文档仍不支持 Godot 4 C# Web 导出。本项目据此采用 GDScript 与兼容渲染器。[官方 Web 导出说明](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)

### 2.2 微信适配选择与限制

**当前先评估路线 D**，验证用户已安装的官方 Godot 4.7.2 能否与其微信插件/模板组合使用，不仅因版本号相近就判断兼容。路线 A 保留为原候选：Godot 中国站的页面列出 Godot 4.6.1 配套整合包，需整套验证，不能将模板直接与 4.7.2 混搭。[路线 A 维护方说明](https://www.godot-cn.com/solutions/wechat-mini-game/)

| 路线 | 定位 | 本项目处理 |
| --- | --- | --- |
| A：Godot 中国站微信整合包 | 编辑器、模板、平台 API 配套 | 保留候选，必须实测 3D、macOS 开发环境和 iOS/Android 真机 |
| B：Godot 工具箱 | 微信模板、转换及分包工具 | 备选；核对准确平台支持、版本、许可、费用与 3D 能力，不默认已购买或可用于当前 macOS |
| C：`godot_for_minigame` | 开源插件与模板管线 | 仅参考/候选，其当前支持矩阵的认证模板是 `2d_full`，不能据此认定支持本项目 3D |
| D：`godothub/godot-minigame` | Godot 编辑器插件与按版本分发的微信模板 | 当前先验证；提供 4.7 分支模板，但发布说明的内核为 4.7.2-rc，与已安装官方 4.7.2 是否匹配仍待实测 |

路线 D 的维护方提供 macOS 构建脚本、插件安装方法与模板匹配规则。其回退匹配行为不能代替本项目验证；记录实际选中的模板与内核版本、3D/SDK 模块能力，不只记录“4.7 模板”。[插件仓库](https://github.com/godothub/godot-minigame)、[4.7 模板发布说明](https://github.com/godothub/godot-minigame/releases/tag/4.7)

路线 C 的维护方将编辑器/模板精确匹配列为要求，认证矩阵含 `4.6.1.stable` 与 `2d_full`。只有另行取得并验证带 3D 的匹配模板后才可采用，不能拿 2D 模板继续生成 3D 游戏。[维护方支持矩阵](https://github.com/AnranS/godot_for_minigame/blob/main/support-matrix.json)

路线 B 的转换、模板和分包说明来自其维护方；具体能力和许可须在实施时核对。[工具箱导出说明](https://get.godots.app/docs/app/minigame-engine)

以上是候选依据，**不是本项目已验证结论**。首选路线不满足时记录失败证据，评估可获得的匹配 3D 模板或构建方案；不擅自改引擎、改成 2D 或改发布平台。可继续开发不依赖微信导出的逻辑部分，但正式发布相关工作保留未通过状态。

### 2.3 T01 导出门槛

必须用同一个小型验证场景覆盖：3D 地面和立方体、带蒙皮动画角色、材质/透明预警、中文 Control、双指输入、音频、前后台恢复、持久保存与资源重载。

| 验证项 | 必须记录 |
| --- | --- |
| 开发环境 | macOS 架构、编辑器与模板来源/版本/哈希、SDK、微信工具版本 |
| 引擎模块 | 3D 场景、动画、Control、字体和音频在实际模板中存在且可运行 |
| 包与启动 | 引擎 WASM、资源 PCK、主包/分包体积、下载/解压路径、冷启动耗时 |
| 真机 | 至少一台 iPhone、一台 Android，系统/微信/基础库版本，不能只记“手机通过” |
| 生命周期 | 前后台至少 10 次，无时间补算、重复音频、卡死摇杆或重复循环 |
| 保存 | 退出并重新进入后纪录仍在，不能只在同一进程中读回成功 |
| 资源 | 重入场景 10 次不持续增加节点、纹理或监听 |
| 平台能力 | 实际使用的分享、文件、存储、音频接口可用性，未用能力不提前宣称支持 |

T01 生成 `docs/compatibility-report.md`，锁定引擎/模板/SDK 组合及已测机型。没有硬件或权限时明确写“待验证”；不以 README、普通浏览器 Web 或自动导出成功代替真机通过。

## 3. 目录、工程设置与构建

### 3.1 目录规划

```txt
BuffSolo/
├── docs/
│   ├── game-design.md
│   ├── technical-design.md
│   ├── implementation-status.md   # T00 建立，记录任务与验证
│   ├── compatibility-report.md    # T01 实测后生成
│   └── qa-report.md               # 集成/真机验证时生成
├── godot/
│   ├── project.godot
│   ├── export_presets.cfg         # 版本化，不提交导出凭据
│   ├── addons/                    # 仅已选导出/测试插件，保留许可证
│   ├── scenes/
│   │   ├── app/app.tscn
│   │   ├── battle/battle_scene.tscn
│   │   ├── units/unit_view.tscn
│   │   ├── ui/                    # 大厅、Build、HUD、抽卡、暂停、结算
│   │   └── debug/                 # 兼容性、操作、碰撞与战斗演练场
│   ├── scripts/
│   │   ├── app/                   # 页面流、BattleSession、暂停协调
│   │   ├── platform/              # Desktop/Wechat 桥接、生命周期、存储
│   │   ├── contracts/             # InputFrame、Snapshot、Event、ID
│   │   ├── core/                  # 平面数学、RNG、ID、资源作用域
│   │   ├── definitions/           # Resource 配置类型、索引与校验
│   │   ├── simulation/
│   │   │   ├── world/             # BattleWorld、UnitState、出生/移除队列
│   │   │   ├── systems/           # 唯一有序战斗流水线
│   │   │   ├── combat/            # 属性、命中、伤害、状态与触发器
│   │   │   ├── skills/            # 技能状态机与有限效果处理器
│   │   │   ├── progression/       # 经验、抽卡、强化
│   │   │   ├── ai/                # 单线、精英、Boss 行为
│   │   │   └── modes/             # PvE 任务与胜负，未来 PvP
│   │   ├── input/                 # 触点归属、摇杆、瞄准、桌面调试
│   │   ├── presentation/          # 模型、动画、相机、预警、特效
│   │   ├── ui/                    # 控件逻辑与界面模型
│   │   ├── persistence/           # 保存 DTO、版本迁移、纪录
│   │   └── debug/                 # 指标、调试命令、回放记录
│   ├── data/                      # 职业、技能、卡牌、单位、地图 .tres
│   ├── assets/                    # 模型、贴图、音频、字体及许可
│   └── tests/                     # headless runner、规则与场景用例
├── tools/
│   ├── check_project.py           # 导入检查 + headless 测试，失败非零退出
│   └── export_wechat              # T01 按实测导出工具实现，不含完整引擎二进制
├── build/wechat/                  # 生成产物，微信工具打开这里
└── 原有微信射击示例文件           # 暂保留，不被新项目引用
```

路径统一 snake_case，场景 `.tscn`、资源 `.tres` 使用文本格式；`class_name` 用 PascalCase。不要一次创建所有空管理器，随任务生成必要模块。

### 3.2 工程设置基线

- `application/run/main_scene` 指向 `app.tscn`；Compatibility，桌面和导出保持一致。
- 横屏 UI 参考尺寸 1280×720，使用 anchors/containers 和 `canvas_items` 伸缩，按实际视口扩展；不锁定所有手机为 16:9。
- 3D 画面分辨率可以单独降低，不让 HUD 字体随低画质一起模糊。
- `physics/common/physics_ticks_per_second = 60`；由 BattleSession 的一个 `_physics_process` 驱动规则，不再叠加手写真实时间累加器。
- Input Map 至少定义 `move_left/right/up/down`、`attack`、三个技能、`pause`，桌面键鼠只作调试，不能替代真机触摸。
- 禁用不需要的复杂后处理、实时全场阴影和默认全屏特效，使用移动端可读材质。
- 只保留少数应用级 Autoload：平台服务、保存服务可由 App 组装；不得把本局 World 作为永久全局单例。
- 强类型 GDScript，关键变量/函数显式类型；动态 Dictionary 只用于序列化边界，进入规则前转换并校验。
- `.godot/`、构建目录、导出凭据和本机编辑器设置不提交；资源 `.uid`/导入配置按 Godot 版本要求保留，保证复制工程后引用稳定。

### 3.3 命令与交付约定

以下是后续需实现的执行方式，当前尚未生成脚本。`BUFFSOLO_GODOT` 指向本项目锁定的 Godot 可执行文件；不能用另一版本替代。

```sh
"$BUFFSOLO_GODOT" --headless --path godot --editor --import
"$BUFFSOLO_GODOT" --headless --path godot --script res://tests/test_runner.gd
"$BUFFSOLO_GODOT" --path godot
python3 tools/check_project.py
```

第一条用于无界面导入与相关脚本解析，`--import` 隐含编辑器模式并在导入结束后退出；测试 runner 必须输出失败信息并以非零退出码退出。macOS 的变量需指向 `.app/Contents/MacOS/` 内的实际可执行文件，而不是 `.app` 目录。`check_project.py` 从环境读取该变量，依次运行导入和测试，设置超时并保留真实退出码；配置校验作为 T02 起 runner 的必跑项目。

当前构建命令为 `python3 tools/build_wechat.py --open`：官方编辑器使用 Web 平台的 `WeChat Pack` 预设导出 PCK，脚本装配固定 GodotHub 4.7.0.8 微信模板并更新启动入口及配置，无需安装 C++ 编辑器插件。模板、WASM、JS 固定为同一归档版本，资源包由当前源码重新生成；版本、哈希和微信运行待验状态写入构建记录。导出包本机独立加载通过，T01 的微信模拟器与真机验收仍待完成。

## 4. 架构与 Godot 场景职责

```mermaid
flowchart LR
  P[平台桥接 / Godot 输入] --> A[App / BattleSession]
  UI[Control 界面] -->|命令| A
  A -->|60Hz step| S[RefCounted 战斗模拟]
  D[已校验 Resource 定义] --> S
  S -->|只读快照 / 事件| V[Node3D 表现 / HUD / 音频]
  A --> R[SaveRepository]
```

### 4.1 依赖边界

| 层 | 可使用 | 禁止 |
| --- | --- | --- |
| 规则数据/模拟 | RefCounted、Vector2、静态定义、显式 RNG | SceneTree、Node3D、微信 SDK、音频、真实时间、存储 |
| 输入/UI | InputEvent、Control、布局、投影接口、命令 | 直接扣血、改 World 位置或设置冷却 |
| 表现 | Node3D、AnimationPlayer/Tree、材质、只读快照 | 动画回调制造伤害、从模型位置反推权威状态 |
| 平台 | SDK/JS 桥、生命周期、存储、平台检测 | 各技能脚本直接调用微信 API |
| App/Session | 组装模块、驱动 step、页面、暂停、保存结果 | 把业务规则散在 UI 信号回调中 |

用引擎原生基础类型不等于依赖场景树；战斗模型要能在 headless 测试中直接创建并推进。Snapshot 不包含 Resource 的可变运行时引用或 Node。

### 4.2 推荐场景树

```txt
App (Node，Always)
├── PlatformHost (Node，Always)
├── ScreenRoot (Control)
└── BattleScene (Node，生命周期由 App 管理)
    ├── BattleSession (Node，Pausable，唯一逻辑驱动)
    ├── WorldRoot (Node3D，Pausable)
    │   ├── MapVisual
    │   ├── Units / Projectiles / Telegraphs / Effects
    │   └── CameraRig / Camera3D
    ├── HudLayer (CanvasLayer)
    │   └── BattleHud (Control)
    └── OverlayLayer (CanvasLayer，Always)
        ├── CardDraftPanel
        ├── PausePanel
        └── ResumeCountdown
```

- UnitView 是 Node3D 表现对象，不独立执行战斗 AI 或扣血；用 entityId 绑定逻辑实体。
- 规则更新统一在 BattleSession；信号用于跨界通知，不用大量无序信号链拼出伤害计算顺序。
- 角色、Boss、塔的美术可以用不同 PackedScene，但共享同一套状态/伤害管线。
- UI 面板继承暂停策略，抽卡/恢复界面在世界暂停时仍能处理输入。

## 5. 配置资源与基础数据契约

### 5.1 静态定义

| 定义 | 关键字段 | 数据归属 |
| --- | --- | --- |
| ProfessionDefinition | id、初始属性、每级成长、普攻模板、passiveId | `data/professions/` |
| SkillDefinition | id、槽、瞄准类型、前后摇、冷却、形状、效果列表、标签 | `data/skills/` |
| CardDefinition | id、权重、适用/排斥标签、修改器、最大次数 | `data/cards/` |
| UnitDefinition | kind、生命/防御、移动/攻击、半径、AI、经验、召唤标签 | `data/units/` |
| MapDefinition | 边界、出生/出兵点、塔、Boss 点、碰撞障碍、推进路径 | `data/maps/` |
| PveRulesDefinition | 限时、出场条件、复活、波次、上限、层数倍率 | `data/modes/` |
| PresentationDefinition | 模型、动画名、预警材质、特效、音效 | `data/presentation/` |

定义使用自定义 Resource 和 `.tres`，通过 `@export` 在 Inspector 中调参。Godot 加载同一资源可能共享对象，因此**绝不把剩余冷却、当前血量、叠层写进 `.tres` Resource 实例**；本局状态复制为 RefCounted 数据对象。[官方 Resources 说明](https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html)

```gdscript
# 示例契约，需在 T02/T07 实现，并非现有代码。
class_name SkillDefinition
extends Resource

@export var id: StringName
@export var slot: int
@export var aim_kind: int
@export var cooldown_seconds: float
@export var windup_seconds: float
@export var recovery_seconds: float
@export var cast_range_m: float
@export var shape: HitShapeDefinition
@export var effects: Array[EffectDefinition]
@export var tags: PackedStringArray
```

- `HitShapeDefinition` 支持圆、扇形、矩形、弹道半宽，不把射程与命中尺寸放同一字段。
- 槽、瞄准、形状、效果和伤害类型采用集中枚举并验证合法范围；`slot/aim_kind` 的 int 示例不意味着业务中可以散写裸整数。
- `EffectDefinition` 首发只支持直接伤害、弹道、异常、属性 Buff、护盾、位移等有限类型，用静态处理器执行，不运行配置中的脚本字符串。
- 战斗定义不引用模型节点；表现通过 id 查独立表现资源。占位模型不改变规则配置。
- 初始职业/技能/卡牌数值以设计文档为准；本文不再复制一套数值表，避免两个来源漂移。

### 5.2 ID 与注册表

首发使用稳定英文 ID：

| 内容 | ID |
| --- | --- |
| 职业 | `warrior`、`assassin`、`mage` |
| 伤害槽 | `whirlwind`、`fireball`、`ice_arrow` |
| Buff 槽 | `rage`、`shield`、`arcane_surge` |
| 位移槽 | `blink`、`roll`、`flying_kick` |
| Boss | `forest_beast` |
| 地图 | `single_lane_forest` |

ID 与中文名称分开，改名不改 ID。`DefinitionCatalog` 只读索引上述资源；启动时校验重复 ID、缺失引用、非法类型、负数/NaN、槽不匹配、卡牌次数、范围上限、Boss 技能与阶段引用。

临时测试单位或设计文档尚无数值的兵/塔采用显式 `prototype` 数据集，补值记入状态文档；发布前人工校准，不能把缺字段悄悄当 0 或全部从英雄属性继承。

### 5.3 实体与坐标

- 规则平面用 `Vector2(x, z)`，映射到 `Vector3(x, 0, z)`，单位米；高度只影响表现。
- 朝向 0 指 +X，正角转向 +Z；美术模型默认朝 -Z 的差异在 UnitView 中转换。
- `entity_id` 本局递增，不复用；对象池可复用节点，不能复用逻辑身份。
- 英雄复活保留 entity_id，`life_id` 加一；锁定目标、追踪弹和命中记录带 life_id，避免旧弹打到刚复活的人。
- `session_id/cast_id/effect_id/event_id/draft_id` 标识作用域明确；回收模型不影响施法者和阵营归属。
- `UnitState` 包含基础状态、位置、半径、生命、派生属性、状态列表和控制器；不包含 Mesh、NodePath 或节点引用。

### 5.4 命令、快照与事件

```gdscript
class_name PlayerInputFrame
extends RefCounted

var session_id: String
var player_id: int
var life_id: int
var tick: int
var sequence: int
var move: Vector2
var attack_held: bool
var attack_tap: bool
var attack_mode: int
var casts: Array[CastRequest]
```

`CastRequest` 包含 sequence、slot、aim_kind、方向/落点或目标 entity_id/life_id。移动为连续采样，点按/施法为一次性边沿；拖动瞄准和取消尚不进入技能运行时。

| 契约 | 最低要求 |
| --- | --- |
| BattleSession.submit_input(frame) | 验证 session/life/sequence、有限数值、单位方向和槽合法性 |
| BattleSimulation.step(inputs) | 推进一个固定逻辑 tick，不自行读引擎时间 |
| BattleSimulation.choose_card(draft_id, card_id) | 暂停时也可执行；只接受当前有效候选且幂等 |
| BattleSimulation.make_snapshot() | 导出只读观察数据，不泄漏 World 可变引用 |
| BattleSimulation.drain_events() | 每 tick 只由 Session 取一次，再广播给表现/UI/日志 |
| BattleSession.dispose() | 清输入、解除监听、释放本局 World 和节点绑定 |

- Snapshot 包含 tick、模拟时间、单位/弹道/区域、玩家等级经验/卡牌/冷却、塔/核心/Boss 任务状态、候选卡和结果。
- Snapshot 不是逐 tick 深拷贝全部配置；定义用 ID 引用，动态字段导出。仅 UI 展示时降低刷新频率，不降低模拟频率。
- Event 至少包含施法开始/取消、命中/伤害、护盾/状态、死亡/复活、升级、开抽/选卡、Boss 预警/出场/变阶段与结算；每条有 event_id、tick、session_id 和关联 ID。
- HUD 的持续状态看快照，音效/飘字看事件；不靠飘字反推伤害，不让多个消费者分别 drain 丢失事件。
- 对外 JSON 用显式转换器：Vector2、StringName、Resource、RefCounted 不能原样当网络或保存 DTO。

## 6. 固定步长、事件顺序与随机性

### 6.1 时钟模型

- BattleSession 是唯一调用 `BattleSimulation.step()` 的节点；由 `_physics_process` 每次推进一个 tick，逻辑频率 60 Hz。
- `tick` 是下一待处理逻辑时刻，起始 0；`sim_time_ms = tick × 1000 / 60`，不逐帧累加浮点 delta，不读 `Time.get_ticks_msec()` 判断技能结束。
- 冷却/状态/阶段用模拟毫秒 deadline；允许小数，执行于首次达到 deadline 的 tick。数学冷却 2.94 秒最迟在下一个 tick 就绪，量化延迟不超过 16.67ms，面板显示规则时长与剩余进度。
- 挑战截止为 300000ms：处理该时刻前的合法事件；达到截止 tick 先判超时，不再生成新伤害。
- Boss 最迟触发 tick 为 3600；波次从 tick 0 起，每 720 tick 一波；具体时间从配置换算，不在系统中散写常量。
- 暂停不推进 tick；死亡不暂停；恢复不按真实离线时间补 tick。
- 物理追帧使用引擎机制，不另写无限补帧循环；持续性能不足时降画质并记录模拟/真实时间比，不能一次喂一个巨大 delta。

### 6.2 每个 tick 的唯一流水线

| 顺序 | 系统 | 关键行为 |
| --- | --- | --- |
| 0 | 截止/终态检查 | 已结算不推进；达到截止时不执行后续伤害 |
| 1 | 到期与调度 | 收集周期末跳后处理状态到期、技能阶段、复活、波次/精英、Boss 时间触发 |
| 2 | 玩家输入/AI 决策 | 验证输入；AI 按固定轮次决策；确认本 tick 的动作意图 |
| 3 | 移动与碰撞 | 更新逻辑位置、扫掠、滑动、局部避让，重建查询索引 |
| 4 | 攻击/技能推进 | 校验范围、前摇结束、创建弹道/区域与伤害候选 |
| 5 | 命中与主要效果 | 收集同 tick 合法命中，按稳定顺序执行主要效果 |
| 6 | 派生效果与死亡 | 被动、反伤、治疗；统一死亡/击杀/经验，解除碰撞 |
| 7 | 建筑/Boss/等级 | 更新塔保护，检查双塔提前触发 Boss，应用等级成长和抽卡队列 |
| 8 | 模式判定 | 同 tick 全部事件后统一判断核心/Boss/三杀，不依赖场景节点顺序 |
| 9 | 输出与收尾 | 结果优先于抽卡，生成观察快照/事件，处理创建移除队列，tick 加一 |

- 同 tick 伤害先收集后执行；已收集的有效攻击不因施法者在同批中死亡而凭空消失，因此可互换击杀。
- 事件用 `(due_time, priority, source_id, cast_id, sequence)` 稳定排序；不依赖 Dictionary/节点树遍历顺序。
- 对单个目标的承伤按稳定顺序消耗护盾，生命为 0 后不再接受普通治疗复活；后续过量伤害单独统计。
- 反伤/命中派生进入显式队列，不能递归发信号无限触发；反伤标签禁止反伤、嗜血和普通命中再次触发。
- 死亡、塔解锁、Boss 出场、通关均有一次性状态守卫。
- 一帧打死 Boss 与升级同时发生时先结算，不打开末尾抽卡面板。
- 控制/Buff 生效区间为 `[start, end)`；周期伤害另有末跳约定：点燃在施加后第 1/2 秒各一跳，毒雾在第 1/2/3/4 秒各一跳。到期系统先将 `due <= end` 的末跳入本 tick 命中队列再移除状态，不因先清理到期对象漏掉最后一跳；地面区域仍需在结算时检查目标是否在范围内。

### 6.3 随机与可复现

- World 持有可注入种子的 RNG；卡池、暴击、AI 分开随机流，特效使用独立视觉随机源。
- 禁止战斗调用全局随机函数或真实时间生成临时 seed。
- 重试新建 session，明确生成新 seed；调试模式可固定 seed，不让暂停/关闭卡面重抽。
- 同版本、同规则配置、同 seed、同命令序列应得到相同结果；不承诺不同 Godot/硬件浮点实现的严格跨平台锁步一致。
- 第一版不采用帧同步联网，也不为其提前强行固定点化所有数据。

## 7. 输入、镜头投影与碰撞

### 7.1 多点触控与 UI

- 战斗触点统一由 InputRouter 管理：pointer index → 摇杆/普攻/某技能/辅助攻击/界面归属，抬手或 canceled 清除。
- 使用 `InputEventScreenTouch` 和 `InputEventScreenDrag`，不能用全局鼠标位置替代双指输入；菜单可用普通 Control/Button。
- 战斗按键即使视觉上是 TextureButton，技能拖动仍由自定义控件/Router 维护触点；滑出按钮不能丢失原手指所有权。
- 模态抽卡/暂停覆盖层先接收输入；被覆盖时取消所有战斗按住/瞄准，不让点击穿透到普攻。
- 桌面鼠标与触摸模拟分模式，避免触摸与合成鼠标事件对同一动作发两次命令。
- 摇杆死区、限幅、点按/拖动、取消区、选敌优先级、输入缓存按设计文档实现，数值进入 InputSettings。
- 方向输入是世界平面方向，不因模型朝向、UI 缩放或本地阵营镜像反转。

### 7.2 屏幕与地面转换

1. Godot 输入位置已在所属 viewport 坐标系，按 UI 所在 Canvas/Viewport 变换换到统一坐标；不要再手动乘 DPR。
2. 目标选择面板/安全区用实际 viewport 与平台安全区映射，不把微信 CSS 像素直接当 Godot 逻辑坐标。
3. `Camera3D.project_ray_origin/project_ray_normal` 得到射线，与 Y=0 地面求交，再转为 Vector2(x,z)。
4. 落点统一经过规则侧的范围、边界和障碍修正，预览与真正施法调用同一套纯函数。
5. 无交点或非有限坐标不发施法；镜头平滑跟随与拉远不得在确认时换用另一套坐标。

### 7.3 地面碰撞方案

- 英雄、小兵、怪物、Boss：圆形；建筑/地图边界：圆或轴对齐矩形；对齐规则与形状在 Map/UnitDefinition。
- 使用初始 2 米空间哈希格查询候选，精确几何负责命中。格子尺寸属技术调参，不是玩法数值。
- 普通移动用扫掠圆与建筑/单位求最早接触，沿切线滑动，最多 3 次修正，避免高速一步穿塔。
- 动态单位对稳定排序后分离；友军局部避让允许有限挤开但不重叠；Boss/建筑不被挤动。
- 速度为 0、相同坐标、地图角落与连续阻挡必须有稳定 fallback，不产生 NaN 或无休止迭代。
- 位移复用同一查询，但依据 skill movement policy 决定穿移动单位、截停、合法终点与无敌；瞬移至少检查完整路径建筑和终点占用。
- 弹道用前后位置的扫掠线段/胶囊求最早命中，多个候选同距离用 ID 排序；按 castId+target lifeId 去重。
- 单位权威碰撞只来自本系统。UnitView 不再用 CharacterBody3D.move_and_slide 或 RigidBody3D 同时改位置；可放调试形状但不能双重求解。
- 飞踢击退与移动挤开分开：前者是状态事件并受免控，后者只是合法位置修正。

## 8. 技能、伤害与状态实现

### 8.1 技能运行状态

`SkillRuntime` 与 SkillDefinition 分离，包含 slot、definition_id、phase、cast_id、aim、phase_ends_at_ms、ready_at_ms、cooldown_duration_ms。

```txt
本地瞄准（不消耗）→ CastRequest
→ 校验职业存活/控制/冷却/落点 → windup（开始冷却）
→ active（生成效果）→ recovery → ready
```

- 技能 phase 与冷却并行；ready 还需要 `now >= ready_at_ms` 才可再次接受施法。
- 冷却从进入 windup 开始；此前取消不消耗，此后被移动/硬控打断不返还。
- 同 tick 位移优先、伤害次之、Buff 再次、普攻最后，只接受一个新主动技能；后摇缓存按设计的 0.15 秒处理。
- 风压/挥砍/发射点来自规则定义与逻辑姿态，美术骨骼挂点只决定视觉起点，不扩大或偏移真实判定。
- 伤害、Buff、位移都通过统一 EffectPipeline 执行，不在每个技能脚本里复制扣血、死亡与抽卡逻辑。
- 首发逐个生成并验收九技能；扩展库暂不生成假实现或只播动画的“可用技能”。

### 8.2 首发效果到处理器的映射

| 技能 | 规则处理器组合 |
| --- | --- |
| 旋风斩 | 自身圆形 Query → DirectDamage |
| 火球术 | DirectionProjectile → 首个碰撞 → DirectDamage + BurnStatus |
| 寒冰箭 | DirectionProjectile → 首个碰撞 → DirectDamage + FreezeStatus |
| 狂暴 | 施法时友军圆形 Query → AttackPercentBuff |
| 护盾 | Self → ShieldEffect |
| 法力涌动 | Self → 下一伤害槽 cast 的独立倍率标记 |
| 闪现 | Point → 路径/终点验证 → Teleport |
| 翻滚 | Direction → RollMovement + 0.2 秒无敌窗口 |
| 飞踢 | Direction → DashMovement → 每目标一次伤害/击退，英雄或 Boss 接触截停 |

一次性强化在接受伤害槽施法时消耗并绑定 cast_id，整个施法（含持续伤害）共享，不能每目标/每跳再消耗。飞踢在伤害事件上标物理，但其槽仍是 mobility，伤害槽强化不默认影响它。

### 8.3 属性修改器

`StatModifier` 必须携带 source_id、stat_key、operation、value、适用槽/元素/目标标签及堆叠组。

| 类别 | operation | 例子 |
| --- | --- | --- |
| 固定值 | flat_add | 护甲 +30、全抗 +20 |
| 同区加算 | percent_add / points_add | 攻击 +15%、技能伤害 +30%、暴击率 +0.10 |
| 比例乘算 | remaining_multiply | 冷却 -30% 对剩余比例乘 0.7 |
| 明确独立倍率 | independent_multiply | 法力涌动 ×1.5 |

- DerivedStats 从职业等级基础值与有效修改器重新计算，不反复 `current *= 1.3`，避免刷新、死亡、暂停时重复加成。
- 动态改变最大生命只补新旧上限差，重复重算不能重复治疗。
- 冷却改变保留进度：`remaining_fraction = old_remaining / old_duration`，`new_remaining = remaining_fraction × new_duration`，并更新 ready_at_ms。
- 过期 Buff 移除修改器后也做同样重算；卡牌是本局永久修改器，不能随死亡清除。
- 属性缓存仅在源变化时置脏，不每个 UI label 独立遍历所有卡牌。

### 8.4 伤害管线

```txt
合法目标/建筑保护/无敌
→ 攻击力与技能系数
→ 通用、技能、元素、精英增伤区
→ 明确独立倍率与暴击
→ 有效护甲/全抗
→ 独立减伤
→ 坦克单次上限
→ 护盾吸收
→ 扣生命
→ 命中被动/派生事件/死亡候选
```

- 所有具体公式与上限以设计文档第 7 节为准，提取为纯函数；测试直接验证数学结果，不只验证实现调用了自己。
- AttackSnapshot 记录施法者攻击、卡牌/Buff 和一次性倍率；目标共鸣、精英资格、防御、护盾、无敌在命中时判断。
- 普攻/直接伤害可暴击，点燃/毒雾不暴击；只对 HP 有效扣除计生命伤害，吸收与过量单列。
- 建筑保护在管线最前端，技能不能通过溅射、持续伤害或复用 DamageEffect 绕过；普通技能 `can_hit_buildings = false`。
- 层数倍率只在创建敌人基础属性或其固定基础伤害时应用一次；不要同时放大攻击力与最终伤害。
- DamageResult 返回 raw、mitigated、shield_absorbed、hp_damage、overkill、crit、blocked_reason、target_life_id 等，供统计/事件使用。
- 完整结果统一触发死亡/经验，不让目标血条节点自己判断死亡。

### 8.5 状态与职业被动

| 状态数据 | 处理 |
| --- | --- |
| Buff/异常 | source_owner、目标 life_id、definition_id、起止时刻、叠层与快照 |
| 同名异常 | 以来源+定义+目标生命期为 key，刷新并替换快照，不并行复制伤害 |
| 周期伤害 | 显式 next_tick_at_ms 与次数，按规则产生，不由动画/Timer 回调扣血 |
| 护盾 | amount、expires_at_ms、source/key，按最早到期顺序吸收 |
| 控制 | 控制标签与 deadline；行为许可统一查询，位移也要检查定身 |
| Boss 免控 | 独立硬控免疫 deadline、霸体标签和提示事件 |

- 嗜血：每次普攻至多一次，只在非建筑生命伤害 > 0 时按已损生命计算。
- 暗影：显式记录最后造成/受到敌方伤害时刻，持续伤害也影响脱战；预备暴击由有效普攻消耗，技能不消耗。
- 共鸣：按目标 life_id 独立计数，先使用旧层数再加层，同一 cast 对同一目标最多叠一次，避免多段刷层。
- 后续坦克/射手被动可扩展处理器，但首发不生成未纳入版本的完整职业表现。
- 死亡时清自身临时效果与控制，保留已发射对象的来源快照；反伤不递归触发反伤或嗜血。

## 9. 经验、升级与卡牌

### 9.1 成长事务

```txt
死亡/拆塔事件 → 经验归属与去重
→ 逐级扣需求经验 → 应用职业成长 → 增加一次待选次数
→ 本 tick 先判胜负 → 活着且仍在战斗时打开下一张草案
```

- PvE 经验由我方击杀归玩家，含死亡期间；不同来源单位按模板经验，召唤物单独标记。
- 达到上限的溢出经验只统计；Boss 死亡先结算，不再产生末尾选卡。
- 死亡中升级立即加职业成长，选卡次数留队，复活后才开面板，不能暂停复活等待。
- 多级连续升级依次生成选择；每次选择后重新过滤下一次卡池，不预生成一串可能失效的卡。
- 玩家当 tick 死亡且升级时按死亡排队；当 tick 结算时清待选队列，仅展示最终已生效 Build。

### 9.2 CardDraft 与合法性

`CardDraft` 保存 draft_id、owner_id、candidate_ids、candidate_previews、status、生成 tick。生成候选即固定，不依赖面板是否打开。

1. 从版本规定卡池读取，按模式、职业、当前技能标签过滤。
2. 过滤达到选择次数、属性上限或预计实际收益为零的卡。
3. 用卡牌 RNG 做带权不放回抽取，目标三张；补位卡也必须合法、不得重复。
4. 不足三张时返回实际数量，并向配置/调试输出原因，不能显示无效卡凑数。
5. 选卡校验 draft_id 与候选，再事务化提交修改器和已选次数，标记草案已消费。
6. 重复点击、重复桥接回调、旧 session 请求不得重复加成。

### 9.3 参数预览必须复用规则计算

- PreviewBuilder 对当前修改器集合加一张候选卡后计算派生参数，不自行拼一个“+30%”字符串当实际收益。
- 原规则时长 6 秒，第一次 -30% 显示 4.2 秒，第二次 2.94 秒；范围两次 +50% 为基础尺寸 2 倍。
- 范围卡对圆形改半径、扇形改长度、弹道改宽度，不改射程；护盾卡只在有对应护盾技能时出现。
- 部分达到上限时显示裁剪后的数值，无收益则不出卡。
- CardDefinition 的描述、作用标签与真实修改器在配置校验中关联，禁止卡面与效果分开硬编码。

## 10. 单位 AI、兵线与建筑

### 10.1 单线 AI

- 普通 AI 状态：推进 → 接敌 → 攻击 → 目标丢失后推进；精英/Boss 扩展有限状态，不先引入行为树插件。
- 移动/攻击每 tick 执行，目标选择初始每 6 tick 一次（10Hz），以 entity_id 分摊到不同 tick。
- 目标死亡/离开范围等关键事件立即触发重新选敌，不等整整一个 AI 周期。
- 搜索使用空间哈希；同距离按 ID 稳定选择，保持有效锁定，不逐帧跳目标。
- 前排堵住时局部避让，不穿人；超出最大追击范围回推进路径，不能把小兵拉到无边界追人。

### 10.2 波次、数量与经验

- WaveSystem 显式记录 next_wave_tick，从 0 生成第一波，12 秒间隔由模式配置转换。
- 每方非 Boss AI 上限 30，精英和召唤物也计入；超额请求跳过，不缓存补发。
- 同 tick 波次与召唤的处理顺序稳定，计数在生成前预约，防止多个系统各自判断“还没满”。
- Boss 出场取消未生成随机精英，现有精英不消失，普通波次和技能召唤继续。
- 单位模板携带 xp_value 与 spawn_source，召唤物不能误用普通怪完整经验。

### 10.3 建筑与地图

- MapDefinition 为碰撞、出生点、兵线路径与建筑关系的唯一来源，视觉地图由相同定义生成或校验。
- PvE：我方核心、敌外塔/内塔、敌生成点和塔前 Boss 点；无敌方核心通关目标。
- 正式 PvP 使用对称两塔一核心；正式 PvE 采用上述非对称目标。当前操作训练原型按用户确认采用双侧对称占位地图：水晶 ±30 米、内塔 ±20 米、外塔 ±10 米，河道位于 0 米，用于确认镜头、布局与移动，不包含战斗目标规则。
- BuildingProtectionSystem 统一计算可受伤资格，外塔保护内塔，两塔保护核心；任何伤害来源必须经过此资格检查。
- 保护解除在本 tick 死亡后更新，同一批原本指向受保护目标的攻击不追溯补伤害。
- 塔的索敌、护主转火、追踪弹和核心无攻击按设计实现；PvE Boss 不算英雄，不触发护主转火。
- AI 单位碰撞尺寸与视觉轮廓调试可见，Boss 点和建筑必须留合法路径。

## 11. PvE 任务、Boss、死亡与爬层

### 11.1 模式状态

PveMissionState 包含 floor、time_limit_ms、destroyed_enemy_towers、boss_state、boss_arrival_deadline、ally_core_id、result。

```txt
boss_state: not_triggered → arriving → active → defeated
```

- 计时达 60 秒或敌方两塔均毁调用同一个 `request_boss_arrival(reason)`；只有 not_triggered 能切换，重复调用无效。
- 出场提示 1 秒后创建实体；期间仍计时，但 Boss 不攻击/不可受击，不让角色先碰到无形实体。
- 未拆塔仍继续工作；Boss 不挂建筑保护。玩家死亡期间计时与出场不停止。
- BossController 只产生合法技能意图，技能前摇、伤害、控制走共用系统，不自建第二套技能伤害。
- 50% 阶段只切一次，当前攻击完成后新阶段生效；定向预警锁方向/落点，不在结算瞬间偷偷追人。
- 怒吼召唤走统一上限与本层模板，不能放大两次生命/伤害。

### 11.2 死亡与复活

- DeathSystem 将英雄标死、解除碰撞、清自身临时状态与输入；保存 respawn_at_ms，不删除玩家进度。
- 5 秒后从合法出生位置恢复满血，life_id 加一；冷却 deadline 保留，不能死亡刷新技能。
- 出生保护是带到期与“主动动作结束”条件的显式状态，不只是角色材质闪烁。
- 未消耗强化卡和职业成长继续生效，不恢复核心、塔、Boss 和其他单位生命。
- 源英雄死亡不删除已发射弹道或持续异常；旧目标生命期结束后其追踪弹不得打新 life_id。
- 所有复活等待使用模拟时间，只有手动/抽卡/隐藏等暂停才冻结，死亡本身不暂停。

### 11.3 结算与层数

- 同 tick 判定核心归零优先于 Boss 击败；玩家死亡期间友军打死 Boss 仍可赢。
- 通关/失败生成不可变 BattleResult，后续伤害/输入不再改变结果；保存与界面各消费一次结果。
- FloorScaler 按 `1.12^(floor-1)` 生命、`1.08^(floor-1)` 伤害生成敌方模板，不放大经验、移速或预警。
- 下一层与重试都创建新 World：1 级、零卡、满血、就绪技能、新随机种子；仅解锁/纪录留存。
- 首发 1–10 层最高开放，超范围请求拒绝；进入关卡前验证层已解锁。
- 个人最好成绩按同层用时、同用时死亡数更新；配置版本改变时保留历史版本标记，不能伪称同数值横向可比。

## 12. 3D 表现、镜头、UI 与资源

### 12.1 表现同步

- UnitView、ProjectileView、AreaView 按快照创建/更新/回收；World 的 position 才是权威位置。
- 动画由逻辑动作与时间进度驱动：idle、run、attack、cast、hurt、dead；AnimationPlayer 信号只做表现收尾。
- 同一目标的伤害事件可合并飘字或限速播放受击音，不合并真实伤害。
- 可在 `_process` 用前后模拟位置与物理插值比例平滑 UnitView；该视图不要再叠 Godot 自动物理插值，避免双重延迟。
- 瞬移、复活、出生必须重置插值起终点，不能从尸体/旧位置飞到新位置。
- 相机固定斜俯视，采用轻度透视（当前原型视野 12.0、俯角 45°、旋转 50°、纵向 FOV 30°），沿中路左下近处大、右上远处小。视野大小按焦点深度处的纵向可见高度换算相机距离；移动输入通过角色脚下屏幕点的地面射线换算。跟随、前向偏移和拉远只影响表现，不影响攻击距离。
- 角色血条在屏幕空间绘制，通过角色头顶世界坐标投影跟随，每 100 点最大生命划分一格，末格不足 100 时按比例显示；显示连续生命填充和生命数值。训练原型生命为预览值，正式阶段接入 UnitState。
- 预警用低面数地面网格/兼容材质，避免把 Decal 或 Forward+ 专有效果当必需能力；尺寸直接来自有效 HitShape。
- 无敌、护盾、霸体、Boss 免控有可读提示，不能只靠颜色区分所有状态。

### 12.2 Control 界面

| 场景 | 必须显示/处理 |
| --- | --- |
| Home / FloorSelect | 已解锁层、倍率、最好纪录、开始 |
| BuildSelect | 职业属性/成长/被动、三技能、推荐预设 |
| BattleHud | 生命/护盾/经验/等级、层数/时间、核心、Boss 出场提示、三槽冷却、辅助普攻 |
| CardDraftPanel | 当前候选、真实参数前后值、已选次数、选择命令 |
| Pause / Resume | 暂停原因、继续/放弃、恢复提示，世界不推进 |
| Result | 结果、层数、时间、死亡、最终技能/卡牌顺序、重试/下一层/调整 |

- Theme 统一字号、边距、按钮最小触区和状态色，anchors/containers 处理宽高比例，不用固定屏幕像素坐标拼整屏。
- 中文字体随资源导入，选择许可可分发的字体并保留授权；按实际字表裁剪时包含数值、标点与动态状态文本。
- 加载面板、错误面板用最小资源，模型加载失败时显示可重试错误，不黑屏也不开始一场看不见的战斗。
- 战斗 HUD 可按 10Hz 更新低频文本，生命/冷却等按需刷新；不每帧重建整棵 Control 树。

### 12.3 资源导入与生命周期

- 模型以 glTF/GLB 导入 Godot，检查骨骼、单位比例、朝向、动画名和材质；不依赖最终用户设备上运行 Blender/FBX 转换器。
- 贴图优先合图和适当尺寸，兼容模板实测后再采用压缩纹理；不假定桌面压缩格式在手机可用。
- 模型/音频/场景走 ResourceLoader 与已验证的导出资源管线；资源路径与依赖按 PCK/分包清单解析。
- 单线程模板不默认使用后台线程加载；第一版采用小资源、明确 loading 阶段与分批实例化，后续异步能力须经模板测试。
- 分包先解决引擎/WASM 与基础 PCK 能启动，再按主题/音频拆资源；导出模板文件名与加载约定不得随意改名。
- 一局使用独立资源作用域；退出后 queue_free 场景节点、断开信号、清对象池/缓存中的本局引用、释放 RefCounted 对象。
- 静态资源共享，单个角色需要改材质时复制对应实例材质，不修改共享 Resource 导致所有单位一起变色。
- 避免 World ↔ Unit/Controller 强引用环；控制器通过参数访问 World 或持有 ID，跨对象长期引用有明确销毁策略。
- 异步/桥接回调携带 session_id 与加载 generation；旧场景返回的结果不得生成到新一局。
- 资源缓存设置可解释的保留范围，重试可复用静态素材，但不能以“缓存”为由无限保存旧 UnitView。

## 13. 平台桥接、暂停与应用状态

### 13.1 PlatformService 契约

| 方法/信号 | 用途 |
| --- | --- |
| is_wechat_runtime / capabilities | 检测真正运行环境及可用能力 |
| get_safe_area / viewport_changed | 安全区与窗口变化，统一坐标转换 |
| app_hidden / app_shown | 前后台与输入清理、音频暂停 |
| storage_get/set/remove | 保存版本化 JSON，明确成功/失败回调 |
| get_launch_options / share_battle | 2.0 房间加入/分享接口，本期不接真实对战 |
| report_error / log_metrics | 开发调试；1.0 不自动引入外部遥测服务 |

- DesktopPlatform 使用引擎桌面能力，WechatPlatform 包装选定模板 SDK；业务层只调 PlatformService。
- 定制引擎提供的 WeChatSDK 与普通 Godot 不一定同名/同能力，适配层按已锁定版本调用，通用脚本不硬引用仅某一引擎存在的类。
- 普通 Web 的 JavaScriptBridge 可用不代表微信模板同样可用；不能以 `OS.has_feature('web')` 单独判定微信环境。
- 微信/引擎生命周期重复通知按状态幂等处理，同一个 hidden 事件不能累加出无法解除的暂停计数。
- 第三方 SDK 错误返回保留上下文，缺能力时显式报错，不用空方法伪装保存或分享成功。

### 13.2 暂停协调

PauseCoordinator 维护原因集合：`manual`、`card_draft`、`hidden`、`graphics_lost`、`resume_countdown`。只由它决定 `SceneTree.paused`，面板不能各自直接切换全局暂停。

- BattleSession/WorldRoot 采用 Pausable；PlatformHost、App 与 Overlay 采用 Always。
- 打开抽卡时冻结模拟与战斗表现；选择命令通过 Always 覆盖层直接调用明确控制接口，不依赖下一次 physics tick 才生效。
- 选卡只移除 card_draft 原因；若 hidden/manual 仍在，不能恢复战斗。
- 所有必要原因解除后，保持 resume_countdown 0.5 秒，再恢复；倒计时用前台 UI 时间，不计挑战时间，后台不得走完倒计时。
- 暂停/后台清空未接受的摇杆、长按、瞄准、边沿和输入缓存，不取消已经确认的施法/弹道；这些按剩余时间继续。
- 不使用默认 process_always 的 SceneTreeTimer 计战斗冷却或复活。全部战斗 deadline 在模拟时间中管理。
- SceneTree 暂停后信号仍可能调用方法，所以 Session 入口仍要拒绝普通战斗输入，仅放行选卡、放弃和暂停控制。[官方暂停行为](https://docs.godotengine.org/en/stable/tutorials/scripting/pausing_games.html)
- 前后台恢复必须验证模板的时间基线；若会补后台物理帧，在 Session/平台恢复边界抑制该补算，不一次推进整段离线时间。
- 本局音频同步暂停；应用级 Always 音频需显式处理，避免隐藏后仍播放战斗声。

### 13.3 App 状态与销毁

```txt
boot → compatibility_check → home → build_select → loading
→ countdown → battle → result
                 ↘ recoverable_error → retry / home
```

- 开局倒计时和加载时间不计入挑战；进入 running 后才推进 World。
- 全局暂停前后台状态可以跨页面保留，本局抽卡/手动暂停状态随 session 销毁；重试不能继承上一局暂停锁。
- 退出顺序：禁止新命令 → 标记 session disposed → 解除监听/桥接回调 → 清规则与资源引用 → 销毁场景 → 切页。
- 无存档恢复的中断局重新开始，不能加载几项旧血量伪装完整恢复。

## 14. 保存、配置版本与调试资料

### 14.1 保存模型

```json
{
  "schema_version": 1,
  "rules_version": "pve-0.1",
  "highest_unlocked_floor": 1,
  "records_by_floor": {},
  "last_build": {
    "profession_id": "warrior",
    "damage_skill_id": "whirlwind",
    "buff_skill_id": "rage",
    "mobility_skill_id": "flying_kick"
  },
  "settings": { "music": true, "sfx": true, "quality": "medium" }
}
```

- `records_by_floor` 保存最好用时/死亡、rules_version、Build 与卡牌路线摘要，具体字段由 SaveRecord 类型定义。
- 不保存本局生命、等级、经验、强化效果、随机流进度作为下局成长。
- DesktopPlatform 可用 `user://`；微信必须验证模板映射或改走 SDK Storage，不假定浏览器 IndexedDB 在小游戏里存在。
- Load 后校验类型、范围、版本和引用 ID；旧版本迁移、未知新版本保留备份并提示，不随意将坏数据当已解锁所有层。
- 写入保留上一份有效数据与版本，确认成功后更新缓存；失败保留内存纪录并可重试，不能仍显示“已永久保存”。
- 只在结算、设置变化、合法解锁等边界保存，不每 physics tick 读写。
- 1.0 本地纪录仅作个人使用，不具备联网竞技可信度；2.0 胜负不接受客户端保存数据作为依据。

### 14.2 调试与构建信息

- 每次构建记录游戏版本、规则版本/配置摘要、Godot/模板/SDK 版本与构建标识。
- 调试记录 seed、输入 tick/sequence、选卡候选与选择、出场原因、死亡与结算原因，可复现规则错误。
- Debug 场景可加速时间、固定 seed、生成目标、显示碰撞/范围；必须走开发开关，正式包不暴露改伤害/跳层入口。
- 状态文档区分“已生成代码”“headless 通过”“编辑器通过”“微信工具通过”“真机通过”，不能混为一项完成。

## 15. 测试策略与必要用例

### 15.1 无界面检查

- T00 建立 `tests/test_runner.gd`，继承 SceneTree，按用例加载/执行并汇总失败，以非零退出码表示失败。
- 第一版可用小型断言助手，至少支持近似数值、事件计数、明确错误信息；无需先安装完整测试框架。
- 后续用例直接创建 World/定义/输入并调用 step，不通过动画播放或等待真实数秒验证逻辑。
- `--import` 会导入资源并退出；对独立脚本可用 `--check-only --script` 辅助解析。导入成功仍不等于完整规则测试通过。[官方 CLI](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html)
- 配置校验覆盖所有首发 Resource 和引用 ID，错误输出资源路径与字段，构建不能静默跳过。

### 15.2 规则验收矩阵

| 编号 | 场景 | 必须断言 |
| --- | --- | --- |
| R01 | 伤害分区 | 设计示例 337.5 → 护甲后 168.75，穿甲、独立减伤顺序正确 |
| R02 | 护盾/暴击/被动 | 护盾优先、无效目标不触发、反伤不循环、多段不重复消费一次性强化 |
| R03 | 冷却和范围 | 两次 -30% 为 2.94 秒数学值，按 tick 达到后就绪；两次 +50% 为 2 倍尺寸 |
| R04 | 形状/扫掠 | 圆/扇形/矩形边界，高速弹道不穿目标，位移不穿建筑，不因零向量产生 NaN |
| R05 | 建筑保护 | 外塔保护内塔，两塔保护核心；所有来源均不能绕保护 |
| R06 | Boss 双触发 | 时间到/先拆塔/同 tick 同时触发只出现一次，预警 1 秒，存活塔不使 Boss 免疫 |
| R07 | 死亡/复活 | 满血、life_id 更新、保留等级卡牌、冷却不刷新、旧追踪弹不命中新生命期 |
| R08 | 升级/选卡 | 死亡中只排队不暂停复活，多级逐次选，重复命令不重复加成，无收益卡被过滤 |
| R09 | 暂停 | 所有战斗 deadline、波次、复活和异常不推进；移除一个原因不误解开其他原因 |
| R10 | 同 tick 胜负 | Boss/核心同时死判失败，英雄死后仍能通关；结果不受实体遍历顺序影响 |
| R11 | 终点事件 | 300 秒边界禁止新伤害，299 秒内合法伤害可完成通关 |
| R12 | 层数/重试 | 第 1/5/10 层倍率正确，仅应用一次；重试/下一层回 1 级零卡 |
| R13 | 随机与纪录 | 同 seed/命令复现、视觉随机不改候选、坏保存/旧版本迁移、写失败不假成功 |
| R14 | 完整会话 | 开局 → 升级 → 死亡 → 复活 → Boss → 通关/失败 → 重试无残留 |

单元测试聚焦上述会改变玩法结果的边界，不给简单 UI getter、文件存在或配置回读本身堆无意义测试。

### 15.3 场景与真机

- 编辑器场景覆盖双指等价输入、取消区、预览与命中重合、镜头变化、Control 覆盖层与安全区。
- 双指必须在手机测试；桌面鼠标无法验证多个 pointer index 归属。
- 微信导出每次引擎/模板升级后重跑 T01；每次技能效果修改后回归对应预警/材质/音频。
- headless 规则通过、原生编辑器运行、浏览器 Web 运行、微信工具运行与真机运行分别报告，不能互相替代。

## 16. 性能与包体预算

这些是初始工程目标，实测后调整并记录，不是已经达到的指标。

| 指标 | 初始目标 / 方法 |
| --- | --- |
| 中端目标机 | 稳定接近 60 FPS，记录帧耗时分位数，不只瞬时 FPS |
| 较低性能目标机 | 稳定 30 FPS，降低 3D 分辨率/阴影/特效，不改伤害或模拟规则 |
| 模拟耗时 | 60Hz tick 初始争取 P95 <4ms，按满负载场景测量 |
| 单位负载 | 双方各 30 非 Boss AI + Boss + 多弹道/预警，同屏实测 |
| 资源稳定性 | 连续重试 10 局节点/纹理/音源/监听回到可解释基线，无持续增长 |
| 启动与内存 | 冷启动、热启动、WASM 初始化、PCK 载入、峰值内存分别记录，不承诺未测数字 |
| 包体 | 引擎/WASM、PCK、字体、模型、音频单独统计；实际平台限制在发布时查证 |

- 优先减少材质/绘制切换、透明面积、蒙皮复杂度与大贴图，不用降低兵线规则掩盖渲染问题。
- 先用共享 Mesh/材质、对象池和有限飘字；确有瓶颈后再引入 MultiMesh 或更复杂批处理。
- AI 10Hz 决策、60Hz 移动；不每 tick 对全部实体做多轮 O(N²) 最近邻查询。
- 调试碰撞线、详细事件日志与性能面板在生产默认关闭。
- 不使用仅支持 2D 的裁剪模板来追求更小包体；任何引擎裁剪都要再次证明 3D/动画/字体能力存在。
- 使用模板分包/远程资源能力时，先验证版本清单、失败重试和冷启动；未通过不写成“已解决包体”。

## 17. 导出与发布流程

```txt
检查锁定环境 → 导入/解析 → 配置校验 → headless 用例
→ 编辑器关键场景 → 干净导出 build/wechat
→ 检查模板/PCK/WASM/横屏/AppID/调试开关/体积
→ 微信工具导入 → 预览真机 → 记录 QA
→ 生成可交付包与发布说明
```

- 干净导出在临时目录完成校验后替换生成目录，保留上一个可用产物，避免半次导出混入旧模板。
- 不手工修改 `build/wechat` 来修功能；需要的改动回到导出配置、桥接源码或受版本控制的后处理脚本。
- 导出预设只选实际场景/资源，测试、文档、原示例和大体积原始素材不进入正式包；保留必要许可证。
- 网络合法域名、下载、分包、iOS 模式和平台能力按实测 Godot 模板及当时平台要求配置。
- 用户授权本次仅为技术文档，后续生成代码时可以构建和准备可审查产物；提交审核、付费工具购买、账号变更等需按届时授权执行。
- 1.0 发布前，路线/版本、首发资源、最低机型范围、已知问题、重现步骤与 QA 状态必须可查。

## 18. 未来 PvP 的扩展边界

本节只规定保留哪些结构，不在 1.0 实现真实联网。

- 模拟接受 InputFrame、输出 Snapshot/Event，未来由 LocalBattleSession 替换/扩展成 NetworkBattleSession。
- 优先评估权威服务端 + 客户端预测/校正和对手插值；不因采用 Godot 就直接假设 ENet/UDP 在微信模板可用。
- 微信 socket/HTTP 能力通过 PlatformService 实测后选择；官方 Web 的网络能力说明也不能替代小游戏模板验证。
- 服务端优先评估同版本 headless Godot 复用规则；若另选语言，则须按规则契约实现跨端一致性验证，不将两份代码视为天然一致。
- 三杀或拆核心任一获胜、同 tick 双方满足判平局；塔保护和 life_id 继续使用同一套规则。
- 抽卡由权威端生成/校验，PvP 不暂停世界，8 秒自动选第一张的规则由模拟负责；不能把 UI 打开状态作为网络暂停。
- 预测特效必须带 cast_id/event_id 去重，重连用完整权威快照恢复，不从玩家本地保存推断胜负。
- 不承诺跨平台严格确定性，因此不要在没有验证时把命令同步当成完整联网方案。

## 19. 从基础建设开始的代码生成计划

### 19.1 执行规则

按任务逐步交付。每项包含依赖、主要文件与可验证结果；某项需要拆小时，用 `Txx-a/b` 编号，不跳过原验收。任务文件均相对 `godot/`，标为 docs/tools 的除外。

T01 真机未通过时，T02/T03 等不依赖微信渲染的任务可继续；T04 之后的桌面原型可在明确标注状态下开发，但**不得宣称微信适配完成或越过最终发布门槛**。

| ID | 依赖 | 实现内容与主要文件 | 验收与可见结果 |
| --- | --- | --- | --- |
| T00 | 无 | `project.godot`、`scenes/app/app.tscn`、`scripts/app/app.gd`、测试 runner、`tools/check_project.py`、忽略规则、`docs/implementation-status.md`；核对配套编辑器/模板来源与 macOS 可用性 | 锁定候选版本，工程可打开，空主场景可退出，headless 能明确通过/失败；保留原示例 |
| T01 | T00 | `scenes/debug/compatibility_probe.tscn`、PlatformService/Desktop/Wechat 适配、导出预设、`tools/export_wechat`、兼容报告 | 3D/动画/字体/触摸/音频/保存真实微信导出与真机验证，记录准确版本和未通过项 |
| T02 | T00 | `scripts/contracts/`、`core/`、Resource 定义与 Catalog、配置校验、纯 World 最小对象 | 无界面创建 World，输入/ID/序列化/配置边界可测；不会修改共享 Resource |
| T03 | T02 | `app/battle_session.gd`、模拟时钟、流水线、事件队列、PauseCoordinator | 固定 tick、稳定事件顺序、多原因暂停；暂停后选卡控制通道可工作，世界不推进 |
| T04 | T01、T03 | `battle_scene.tscn`、UnitView、CameraRig、最小 HUD、占位地面和角色 | Godot 与微信中看到 3D 战场/中文 HUD；状态来自快照，不由模型驱动规则 |
| T05 | T04 | InputRouter、VirtualJoystick、SkillButton、AimProjector、移动意图 | 真机双指移动/瞄准/取消，后台清输入，Control 不穿透，无自动走近 |
| T06 | T02、T05 | SpatialHash、ShapeQuery、Movement/CollisionSystem、碰撞演练场 | 单位阻挡、沿边滑动、弹道扫掠、位移终点可验，R04 通过 |
| T07 | T03、T06 | DerivedStats、DamagePipeline、Status/Shield/DeathSystem、普攻与目标选择 | 普攻/暴击/护盾/死亡可用；R01/R02，伤害日志和血条一致 |
| T08 | T07 | SkillRuntime、EffectPipeline、九个首发 `.tres` 与对应表现 | 每个技能可施放/打断/取消，冷却正确，范围预览一致，R03 通过；不扩展剩余技能库 |
| T09 | T08 | 三职业定义、等级基础属性、三个被动处理器、BuildSelect | 三种职业普攻/被动/属性不同，三个槽自由组合，重复重算不叠属性 |
| T10 | T09 | Experience/LevelSystem、CardDraft、CardDefinition/Modifier、预览、CardDraftPanel | 首发 18 卡、三选一、过滤/叠加/重复点击/死亡排队，R08/R09 通过 |
| T11 | T07、T10 | 地图定义、兵线 AI、WaveSystem、精英、建筑/保护、核心 | 小兵推进与阻挡、数量上限、清线升级、拆塔、基地受压，R05 通过 |
| T12 | T08、T11 | PveMission、BossController、丛林巨兽、复活/同 tick 结算、Result | 一层可从 Build 到通关/失败，双触发/阶段/复活/截止正确，R06/R07/R10/R11/R14 通过 |
| T13 | T10、T12 | FloorScaler、SaveRepository、FloorSelect、重试/下一层/完整统计 | 1–10 层、独立重置、纪录解锁与写失败处理，R12/R13 通过 |
| T14 | T13 | 资源与 UI 打磨、性能场景、正式导出、`docs/qa-report.md` | 通过完整 check、满负载真机与重试 10 局，形成可审查微信包；不自动提交审核 |
| T20 | T14 后单独规划 | PvP 协议、权威端、房间/分享、网络会话/预测/重连 | 另写网络设计与测试后实现，不能把本地双角色演示记为联机完成 |

### 19.2 每项任务必须交付什么

- 实际文件与场景、配置/资源引用，以及从 App 或明确演练场可进入的使用路径。
- 相应重要规则测试、运行命令、通过结果；未具备的真机/模板条件明确列出。
- `implementation-status.md` 更新：任务状态、文件、已运行验证、实测参数、阻塞与下一步。
- 最小手动验收步骤，例如“打开某场景，按住摇杆并拖火球，越过取消区松手，不扣冷却”。
- 缺最终美术可用几何体，但不允许核心方法只 `pass`、日志假伤害、假保存、假联网。
- 不把“生成了文件”当完成；场景能加载、接口能连接、关键行为可验证才进入下一项。

## 20. 代码生成约束与交接模板

### 20.1 生成约束

1. 使用锁定版本支持的 GDScript，不混入 C#、TypeScript 或另一引擎架构。
2. 每次只处理指定任务及必要依赖，保留已有可用功能，不一次生成整款游戏。
3. 先确认配置/文件现状，再编辑；预设、Autoload、Input Map、场景节点名和资源 ID 必须一并对齐。
4. 遵守第 4 节依赖边界，特别是 UI/动画不扣血、规则不读真实时间/微信 API、Resource 不存本局状态。
5. 所有重复触发有 ID/状态校验；所有订阅、异步任务、资源和池对象有销毁路径。
6. 重要规则用真实断言验证，不写与实现同义的空测试；不因缺真机而伪造通过。
7. 修改玩法或缺失关键配置时先在文档记录，不偷偷设定与设计冲突的默认值。
8. 任务完成记录准确入口/命令、测试与剩余限制，不自动购买工具或发布。

### 20.2 后续可直接使用的指令

```txt
读取 docs/game-design.md、docs/technical-design.md，
以及存在时的 docs/implementation-status.md。

按技术文档实施 T00：只完成 Godot 工程基础建设与最小测试链路。
保留原微信示例，不生成完整战斗系统，不安装/购买未经授权的付费导出工具。
采用 Compatibility 和静态类型 GDScript；核对与微信 3D 导出路线匹配的编辑器/模板。
若准确导出版本或真机条件尚未具备，如实记录，不标记 T01 通过。
完成后执行可用的导入/解析与 headless 检查，更新实施状态文档，说明下一项任务。
```

后续把 T00 替换为指定任务 ID。完成 T00 不自动意味着用户要求立即继续 T01–T14；按后续实际指令的范围推进。

## 21. 设计到实现的对照

| 产品规则 | 主要模块 | 任务 / 验收 |
| --- | --- | --- |
| 王者式触控、拖动瞄准、取消 | InputRouter、AimProjector、SkillRuntime | T05/T08，真机多点与预览 |
| 职业决定被动/初始属性/成长 | ProfessionDefinition、DerivedStats、PassiveSystem | T09，R01/R02 |
| 无装备，升级三选一 | LevelSystem、CardDraft、Modifier、CardDraftPanel | T10，R08/R09 |
| 暗黑式伤害分区 | DamagePipeline、Status/Shield | T07，R01/R02/R03 |
| 单位阻挡、位移例外 | SpatialHash、CollisionSystem、MovementPolicy | T06/T08，R04 |
| 双塔与保护 | BuildingProtection、MapDefinition | T11，R05 |
| Boss 60 秒或双塔突破 | PveMission、BossController | T12，R06 |
| 无限复活满血、冷却不重置 | Death/Respawn、life_id、PauseCoordinator | T12，R07/R09 |
| 独立层与百分比难度 | FloorScaler、BattleFactory、SaveRepository | T13，R12/R13 |
| 三杀或拆核心任一获胜 | 未来 PvpRules、权威模式判定 | T20，不列作 1.0 已实现 |

## 22. 参考与验证边界

- [Godot 官方 Web 导出](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)：Web 的渲染、线程、语言与网络限制；不代表第三方微信模板的全部能力。
- [Godot 官方静态类型 GDScript](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html)、[Resource](https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html)：代码与配置组织依据。
- [Godot 官方暂停](https://docs.godotengine.org/en/stable/tutorials/scripting/pausing_games.html)、[CLI](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html)：处理模式与检查命令依据。
- [Godot 中国站微信方案](https://www.godot-cn.com/solutions/wechat-mini-game/)、[API 说明](https://www.godot-cn.com/solutions/wechat-mini-game/api/)：路线 A 维护方提供的能力说明，仍需本项目 T01 验证。
- [Godot 工具箱](https://get.godots.app/docs/app/minigame-engine)、[godot_for_minigame 支持矩阵](https://github.com/AnranS/godot_for_minigame/blob/main/support-matrix.json)：备选方案依据，不视作安装、采购或已通过测试。

本文没有复制第三方项目作为本项目实现，也没有承诺当前模板已满足 3D 和所有微信机型。准确版本、许可、3D 模块、macOS 工具链、实际包体与真机结果由 T00/T01 填实；核心玩法的后续代码按本文件的任务、契约和验收推进。
