# 不服Solo · 爬层玩法第一版

当前使用已有战士模型，在单线地图上完成推进、普攻/三技能、升级选卡、Boss 战与结算。大厅“开始爬塔”直接进入对局，没有独立训练模式。其他职业、更多技能与完整数值平衡留待后续。

## 打开与试玩

1. 用 Godot 4.7.2 导入本目录 `project.godot`，按 F5。
2. 在清新森林大厅选择已解锁层数，点击“开始爬塔”。
3. 跟随友方兵线推进，升级三选一；击败 Boss 后可进入下一层、重试或回大厅。

大厅底部可打开职业、技能和强化图鉴。三页共用标题、返回与导航素材；左右石块箭头浏览内容，图鉴每次展示 3 张浮动卡片。技能页底部的被动、伤害、增益、位移槽可切换浏览目录。未来职业与技能目前仅供预览，出战仍使用战士、旋风斩、狂暴和飞踢；无需确认搭配。

也可双击仓库根目录 `start_godot.command`，或运行：

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path /Users/a10982/WeChatProjects/BuffSolo/godot
```

| 操作 | 方式 |
| --- | --- |
| 移动 | 左下浮动摇杆，或 WASD/方向键 |
| 普攻 | 按住普攻按钮，或 Space；无目标不自动走近 |
| 旋风斩 / 狂暴 / 飞踢 | 右侧三个按钮，或 1/2/3；按住预览、松开释放 |
| 瞄准与取消 | 技能按钮拖动方向，移至取消区松手取消 |
| 暂停/继续 | 右上“暂停”或 Esc |
| 重试本层 | “重试”按钮或 R；重置本层等级、卡牌与战场 |
| 调参数（debug） | “调手感”，调整后点击“继续挑战” |
| 返回大厅 | 暂停/结算菜单中的“返回主界面” |

失焦、暂停和选卡会冻结战斗并清空输入，恢复后需要重新按下。技能与血条已读取实战状态，旧血量预览滑块不再出现。

## 当前规则与范围

- 第 1–10 层独立挑战，敌方小兵/Boss 生命和攻击均乘 `1.17^(层数 - 1)`；第 1 层为原值，友军和玩家不随层数增长。塔保留独立成长配置。
- 每层 300 秒；每 12 秒出兵，各阵营最多 30 个非 Boss 移动单位。我方一核心、敌方两塔，外塔保护内塔。
- 开战 60 秒或拆完敌方两塔后出现 1 秒 Boss 落点提示；击败 Boss 通关，核心被毁或超时失败。死亡 5 秒复活且保留成长。
- 仅当前战士可用，固定旋风斩、狂暴、飞踢。18 张卡定义中当前有 16 张初始适用卡，护盾与灼烧卡自动过滤；升级暂停选卡。
- 层数解锁和每层最好用时保存在 `user://climb_progress.json`，不保存局内属性或中途战斗；写入失败会提示。
- 敌人与 Boss 使用占位表现；Boss 调度、远程命中、碰撞和同帧裁决仍有明确简化。没有精英、其他职业、其余技能或 PvP。完整限制与验证见 [实施状态](../docs/实施状态.md)。

## 扩展玩法

| 文件 | 修改内容 |
| --- | --- |
| `scripts/combat/battle_catalog.gd` | 技能/卡牌的 ID、参数、标签、效果列表；目录返回深复制，不存本局冷却/次数 |
| `scripts/combat/battle_modifiers.gd` | 卡牌过滤、叠加、属性/技能参数与预览计算 |
| `scripts/combat/battle_effect_registry.gd` | 注册新增效果类型，复用已有类型可只添加技能定义 |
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
- 镜头默认方位/俯角 45°、视野 12、30° FOV；中路从左下通往右上，摇杆通过地面射线换算方向。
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

`python3 tools/build_wechat.py --open` 生成 debug 包，`--mode release` 生成独立 release 包。微信开发者工具导入 `build/wechat/`；首次在「设置 → 安全设置」开启服务端口。详见 [微信调试说明](../docs/微信调试说明.md)。

大厅三页更新后的 debug/release 构建成功，独立包加载和模式检查均 0 失败；两种包主包约 100 KiB、总包约 18.3 MiB。先前大厅/地图版本通过过微信模拟器启动，本轮未重新人工检查微信模拟器。桌面 headless、原生窗口、微信模拟器与手机真机是不同验证层级；手机双指触屏、安全区、性能和生命周期尚未实测。
