# 不服Solo · 爬层玩法第一版

当前可选择战士、刺客、法师、射手，在单线地图上完成推进、普攻/三技能、升级选卡、Boss 战与结算。大厅“开始爬塔”直接进入对局，没有独立训练模式。坦克、更多技能与完整数值平衡留待后续。

## 打开与试玩

1. 用 Godot 4.7.2 导入本目录 `project.godot`，按 F5。
2. 在清新森林大厅选择已解锁层数，点击“开始爬塔”。
3. 跟随友方兵线推进，升级三选一；击败 Boss 后可进入下一层、重试或回大厅。

大厅底部可打开职业、技能和强化图鉴。三页共用标题、返回与导航素材；左右石块箭头浏览内容，图鉴每次展示 3 张同步浮动卡片。技能页底部的被动、伤害、增益、位移槽可切换浏览目录。浏览到可用职业与技能即选择，无需确认搭配；寒冰箭与翻滚已从选择列表移除。

主界面右侧三个技能入口显示当前装备的技能名和图标；点击后直接打开对应类型的技能选择，并定位到当前装备。换技能后，首页名称和图标同步更新。

也可双击仓库根目录 `start_godot.command`，或运行：

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path /Users/a10982/WeChatProjects/BuffSolo/godot
```

| 操作 | 方式 |
| --- | --- |
| 移动 | 左下浮动摇杆，或 WASD/方向键 |
| 普攻 | 点按/按住普攻按钮，或 Space；移动中也可攻击，无目标不自动走近 |
| 自动普攻 | 松开移动后自动攻击射程内敌人；移动、瞄准、隐身及复活保护期间不自动起手 |
| 伤害 / 增益 / 位移 | 右侧三个按钮，或 1/2/3；按住预览、松开释放 |
| 瞄准与取消 | 技能按钮拖动方向；毒疫拖动幅度选择远近，移至取消区松手取消 |
| 回溯返回 | 首次释放后 2 秒内再次按位移按钮或 3 |
| 暂停/继续 | 右上“暂停”或 Esc |
| 重试本层 | “重试”按钮或 R；重置本层等级、卡牌与战场 |
| 调参数（debug） | “调手感”，调整后点击“继续挑战” |
| 技能特效预览（debug） | 局内左上“技能预览”或 F6；点技能图标即释放，可重放、重置、循环播放；F6/“返回对局”继续原挑战 |
| 返回大厅 | 暂停/结算菜单中的“返回主界面” |

失焦、暂停和选卡会冻结战斗并清空输入，恢复后需要重新按下。技能与血条已读取实战状态，旧血量预览滑块不再出现。

技能预览使用独立临时战斗和固定目标，原对局时间、血量、技能冷却、装备及进度保持不变。每次点击技能或“释放”都会重置预览冷却、位置与目标，方便比较 16 个当前技能；回溯自动演示返回，强化自动接一次伤害技能，速击/渴血自动接普攻。该面板只在 debug 构建显示。

## 当前规则与范围

- 第 1–10 层独立挑战，双方小兵及敌方 Boss 的生命和攻击均乘 `1.17^(层数 - 1)`；第 1 层为原值，首波与后续出兵使用相同倍率。玩家属性由职业、局内等级及强化卡决定，核心和敌方塔保留各自配置。
- 每层 300 秒；每 12 秒出兵，各阵营最多 30 个非 Boss 移动单位。我方一核心、敌方两塔，外塔保护内塔。
- Boss 登场前顶部显示登场倒计时，包含 60 秒等待与 1 秒落点预警；拆完两塔时切换为实际预警剩余时间。登场后显示原有 300 秒总时限的挑战剩余时间，不重新计时。
- 奇数层为骸骨督军（基础 8000 生命/120 攻击），偶数层为骸骨弩王（6800/90）；同层重试保持 Boss 种类。仅复用敌方 `Skeleton_Warrior` 与 `Skeleton_Rogue`，不使用玩家职业模型。弩王有三方向散射、钉刺陷阱，半血后五方向散射并在射击后以 0.18 秒后退 0.45 码表现后坐力；生命和伤害沿用层数倍率。
- 双方远程小兵弹道速度为此前的 70%，飞行与伤害结算时长同步除以 0.7，攻击间隔保持原值；弩的右手挂接旋转修正 90°，弩口朝向射击方向。
- 开战 60 秒或拆完敌方两塔后出现 1 秒 Boss 落点提示；击败 Boss 通关，核心被毁或超时失败。死亡 5 秒复活且保留成长。
- 四个职业使用各自模型、属性、成长和被动，共享技能库。伤害槽五选一（旋风斩、火球术、闪电链、毒疫、地裂斩），增益槽六选一（狂暴、护盾、强化、再生、速击、渴血），位移槽五选一（飞踢、闪现、回溯、跳斩、影遁）；选择在重试、下一层和返回大厅后保留。
- 14 张强化卡按当前技能标签、上限及实际收益过滤；升级暂停选卡。持续灼烧（点燃）和护盾强化已从目录、图鉴及候选池移除。
- 层数解锁和每层最好用时保存在 `user://climb_progress.json`，不保存局内属性或中途战斗；写入失败会提示。
- Boss 调度、碰撞和同帧裁决仍有明确简化。没有精英与 PvP。完整限制与验证见 [实施状态](../docs/实施状态.md)。

## 扩展玩法

| 文件 | 修改内容 |
| --- | --- |
| `scripts/combat/battle_catalog.gd` | 技能/卡牌的 ID、参数、标签、效果列表；目录返回深复制，不存本局冷却/次数 |
| `scripts/combat/battle_modifiers.gd` | 卡牌过滤、叠加、属性/技能参数与预览计算 |
| `scripts/combat/battle_effect_registry.gd` | 注册新增效果类型，复用已有类型可只添加技能定义 |
| `scripts/combat/battle_damage_runtime.gd` | 穿透弹道、持续伤害区域、命中去重和区域减速；保留施法实例的数值快照 |
| `scripts/combat/battle_buffs.gd` | 临时护盾、强化充能、周期治疗、攻速和吸血状态 |
| `scripts/combat/pve_battle.gd` | 战斗状态、波次/Boss、伤害、经验、抽卡、胜负和当前效果执行方法 |
| `scripts/ui/battle_skill_button.gd`、`scripts/ui/training_hud.gd` | 输入意图、冷却、卡牌与结果显示，不在 UI 执行技能效果 |
| `scripts/presentation/battle_view.gd` | 单位、血条、预警、伤害飘字等表现 |
| `scripts/app/climb_progress.gd` | 本地解锁与纪录 |

`training_app.gd` / `training_hud.gd` 为沿用的文件名；运行内容已经是爬层。当前效果注册层仍调用 `PveBattle` 的规则方法，后续复杂技能应继续拆处理器，不把效果逻辑放进 UI。

## 美术与调试配置

- 大厅和默认对局继续使用清新风 KayKit 骑士；独立运行 `app.tscn` 保留暗黑默认值。风格/材质切换仅供开发接口和资源回归，不显示在正式对局中。
- 大厅保留实时 3D 骑士、作者骨骼动作、云层/落叶/传送门动效；设置可关闭，失焦或弹窗时停止持续刷新。
- 阵营色由 `scripts/definitions/faction_colors.gd` 共用；水晶/塔表现由 `scripts/presentation/faction_structure.gd` 管理，战斗阻挡来自逻辑定义。
- debug 可调整镜头、摇杆和移动手感，当前运行有效。基础设置在 `data/prototype_settings.tres`，地图定义在 `data/lane_definition.tres`，实战使用其 PvE 副本。
- 镜头默认方位 40°、俯角 45°、视野 12、30° FOV；中路从左下通往右上，摇杆通过地面射线换算方向。
- 地形沿用平坦连续道路与桥面，清新/暗黑差异只改变表现。资源来源见 [KayKit 角色与材质](../docs/KayKit角色与清新材质.md)、[草坪许可](assets/styles/fresh_adventure/GRASS_LICENSE.md)。字体 OFL 许可见 `assets/fonts/OFL.txt`。

## 检查

在仓库根目录运行完整检查：

```sh
python3 tools/check_project.py
```

战斗与界面专项可单独运行：

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --script res://tests/combat_test.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --script res://tests/climb_ui_test.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --script res://tests/battle_integration_test.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --script res://tests/lobby_pages_test.gd
```

真实渲染/模拟输入检查会打开窗口、截图并退出：

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path godot --script res://tests/visual_smoke.gd --log-file /tmp/buffsolo-visual.log
```

截图默认位于 `/tmp/buffsolo-prototype/`，已使用爬层场景和真实战斗血量。大厅点击与尺寸检查为 `res://tests/home_visual_smoke.gd`，截图位于 `/tmp/buffsolo-home/`。

三页界面的真实点击、1280/1024/1560 宽度及浮动动画截图检查为 `res://tests/lobby_pages_visual_smoke.gd`，结果保存在 `docs/previews/lobby-pages-implemented/`。

## 微信验证边界

在仓库根目录运行 `python3 tools/build_wechat.py --open` 或双击 `build_wechat_game.command` 生成 debug 包，`--mode release` 生成独立 release 包。微信开发者工具导入 `build/wechat/`；首次在「设置 → 安全设置」开启服务端口。`--open` 会关闭并重新打开当前构建目录、清理编译缓存，以免工具继续使用替换前的旧目录；不会清理游戏存档。详见 [微信调试说明](../docs/微信调试说明.md)。

微信构建在临时副本中应用专用纹理设置、保留骷髅实际使用的六段动画和 RESET，并将两首完整背景音乐转为 64 kbps、32 kHz 双声道；原素材、WAV 音效和桌面导入配置不变。构建需要支持 `libmp3lame`、`libvorbis` 的 FFmpeg，可通过 `BUFFSOLO_FFMPEG` 指定；否则从 PATH 和 `imageio_ffmpeg` 查找。`python3 tools/build_wechat.py --check` 同时检查这项依赖。

2026-11-05 优化后的 debug/release 均构建成功，本地工程约 15.54 MiB。独立包内四职业的大厅选择、战斗模型、武器、动画与返回大厅，以及三类骷髅的模型、武器、移动/攻击/死亡动画检查均 0 失败。生成工程启用 `bigPackageSizeSupport`，脚本采用主包 4 MiB、总包 16 MiB 预算；微信 CLI 预览已成功生成二维码，服务端返回总包 16,080,431 B。桌面 headless、微信模拟器、预览打包与手机真机是不同验证层级；手机尚未扫码验证，双指触屏、安全区、性能和生命周期尚未实测。完整范围见 [微信调试说明](../docs/微信调试说明.md)。
