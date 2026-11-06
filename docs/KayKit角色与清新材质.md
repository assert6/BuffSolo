# KayKit 角色与清新材质

当前 PVE Boss 仅使用敌方骷髅：奇数层骸骨督军为 `Skeleton_Warrior.glb`＋`Skeleton_Blade.gltf`，偶数层骸骨弩王为 `Skeleton_Rogue.glb`＋`Skeleton_Crossbow.gltf`。两者复用原始模型与动画，弩王使用已校正的右手弩朝向及 `1H_Ranged_Shoot`；不使用玩家职业模型。

## 职业选择与战斗模型（2026-11-04）

职业选择页已开放战士、刺客、法师、射手，左右切换即选择实际出战职业；大厅与战斗使用相应 KayKit 模型。坦克暂从选择列表移除。各职业启用对应基础属性、成长和被动，主动技能暂共用旋风斩、狂暴、飞踢；重试、下一层和返回大厅保留本次运行中的职业选择。

| 职业 | 官方源模型 | 运行资源（位于 `godot/assets/characters/kaykit_adventurers/`） |
| --- | --- | --- |
| 法师 | `Mage.glb` | `Mage.glb` |
| 刺客 | `Rogue_Hooded.glb`，兜帽版本 | `Rogue.glb` |
| 射手 | `Ranger.glb` | `Ranger.glb` |

- 来源仍为作者官方 Adventurers 2.0 FREE、CC0-1.0，原 ZIP 的 SHA-256 与现有 Knight 导入记录一致，未使用付费内容。
- 原包、许可及加工记录保存在 `source/清新冒险风/角色/KayKitAdventurers/`；运行目录也保存 `provenance.json`，记录源模型、输出文件与配件的哈希。
- 每个模型仅合入 `Idle_A`、`Idle_B`、`Interact`、`Running_B`、`Walking_A` 五个作者动作。原几何、蒙皮、材质和内嵌贴图保持不变；战斗动作由项目表现层驱动，不把这五个动画视为完整职业技能库。
- `tools/import_kaykit_adventurers.py` 从保留的原包离线重建三个模型及配套附件，不改动原有 Knight 资源：

```sh
python3 tools/import_kaykit_adventurers.py
```

## 体验入口

在仓库根目录执行 `./start_godot.command`。大厅现在显示 KayKit 骑士，点击播放举剑回应；进入训练场后默认使用匹配的清新地图和同一骑士，WASD 或摇杆移动时播放跑步动画。训练场左侧仍可切换暗黑风。

直接运行独立训练场场景 `godot/scenes/app/app.tscn` 时仍保留原来的暗黑默认值；从大厅进入时由 GameShell 选择清新风。

## 角色来源与加工

- 作者：Kay Lousberg，官方页面：https://kaylousberg.itch.io/kaykit-adventurers
- 下载版本：Adventurers 2.0 FREE，CC0，未使用付费 EXTRA 或 SOURCE 内容。
- 原 ZIP、作者许可、SHA-256 与加工记录：`source/清新冒险风/角色/KayKit/`。
- 游戏资源：`godot/assets/characters/kaykit/`。包含骑士、单手剑、盾牌和作者贴图。
- 用 `tools/import_kaykit.py` 将免费包的 Idle_A、Idle_B、Interact、Walking_A、Running_B 按骨骼名称合并到 Knight.glb；没有修改原模型顶点、蒙皮或贴图。运行 GLB 约 475 KiB，原包约 12.4 MiB 留在 source，不作为游戏资源导入。
- 23 根骨骼；剑盾通过 BoneAttachment3D 跟随手部插槽。大厅和训练共用 KayKitCharacter，AnimationPlayer 手动推进，暂停/失焦时不会继续播放。
- 大厅待机使用 Idle_B，点击使用 Interact，出发使用 Walking_A。清新训练场使用 Idle_B / Running_B；不改变移动速度、碰撞半径、镜头或生命值逻辑。

重建加工后的资源：

```sh
python3 tools/import_kaykit.py source/清新冒险风/角色/KayKit/KayKit_Adventurers_2.0_FREE.zip
```

## 配套材质

大厅石板、桥木和河岸岩石使用本项目制作的 Godot 程序化材质，视觉上配合 KayKit；清新对局道路另使用 3DTextures.me 的 CC0 风格化石板贴图。以上均不是 KayKit 官方贴图包。

| 文件（位于 godot/assets/styles/fresh_adventure/） | 实际应用 | 可调属性 |
| --- | --- | --- |
| stone_path.tres | 大厅脚下石板 | base_color / shade_color；配合几何倒角与轻微色差 |
| continuous_road.tres | 清新对局灰色石板路，Stylized Stone Floor 006 | tile_size / normal_strength；窄边缘草地混合 |
| bridge_wood.tres | 中央桥面的每块木板 | base_color / shade_color；长条木纹和少量木结，沿板材长轴 |
| river_rock.tres | 河岸两侧及道路旁岩石 | base_color / shade_color；多面体轮廓、顶部苔色、近水深色 |

共同着色器 `terrain.gdshader` 使用世界坐标，避免拉长桥板时木纹被不均匀拉伸；木纹使用屏幕导数减轻远处闪烁。材质不包含 TIME，不依赖插件。另有 contact_shadow.gdshader，为大厅石板提供柔和接地阴影。

道路与桥面沿用原有尺寸；新增河岸石块为装饰，避开桥口，不改变碰撞。大厅和训练场比例不同，但共用同一套角色模型与石路材质。树木、防御塔、核心仍使用现有原型美术。

## 2026-11-05：战场日光与植被配色

清新战场按战斗设计图重新校准整体配色，草坪和道路边缘统一读取 `fresh_palette.gdshaderinc`，以黄绿色中间调提供明亮感，细碎纹理继续保持低对比。草丛恢复较鲜明的作者颜色，树冠偏自然暖绿；石板、桥木、岩石与水面同步调整，避免单独提高路面亮度造成割裂。

`LaneMap._build_light()` 使用暖色主光（0.92）、环境光（0.50）和一盏无阴影的冷色方向补光（0.10）；主光仍投射阴影（不透明度 0.90）。主光旋转为 `(-55°, 25°, 0°)`，在默认方位 40°、俯角 45° 的镜头下，光源投向画面右上、地面阴影主要向左；弱补光方位为 -95°。这套参数只用于清新地图，不使用全屏提亮后处理。实际效果截图位于 `docs/previews/bright-world/`（45° 俯角的历史预览）；有额外补光计算成本，尚未验证手机性能。

## 2026-11-05：灰色石板道路

- 使用 [Stylized Stone Floor 006](https://3dtextures.me/2024/07/18/stylized-stone-floor-006/) 的免费 1K 颜色图和法线图。作者 Katsukagi / 3DTextures.me，[站点授权](https://3dtextures.me/about/)为 CC0-1.0。
- 原图、许可说明、作者下载地址和 SHA-256 保存在 `source/清新冒险风/材质包/StylizedStoneFloor006/`；运行资源位于 `godot/assets/styles/fresh_adventure/stone_floor_006/`。未使用付费 4K 或 Substance 源文件，原图未修改。
- 对局道路单独使用 `stone_road.gdshader`，按世界坐标平铺，整张贴图对应 9 米；降低颜色对比与紫色倾向，法线强度 0.18，只有道路两侧窄边缘混入草坪。共享道路网格、路面高度、贴地射线和碰撞不变。
- 两张纹理启用 mipmap 和 VRAM 压缩；颜色保留 1K，法线在 Godot 导入时限制为 512。ETC2 导入文件合计 1,048,720 字节（约 1 MiB），不代表整包增量。沿用高粗糙度、不增加镜面高光。
- 清新材质/模型专项 20、战斗集成 19 项通过；1280×720 的桥前、桥中、桥后、道路侧边和 1024×576 的瞄准/预警实渲染已检查。截图位于 `docs/previews/stone-road-006/`。仅验收清新风格的本机 Godot，未重新打包或测试手机。

## 验证

- `python3 tools/check_project.py`：原有移动、UI、风格与材质检查，以及新增 KayKit 骨骼/动画/冻结/材质绑定检查。
- `res://tests/home_visual_smoke.gd`：真实渲染与点击，大厅三种窗口尺寸、回应动作、弹窗、进入和返回。
- `res://tests/kaykit_visual_smoke.gd`：桥边待机和跑步截图，同时显示石路、木桥、河岸岩石。
- 本轮按要求仅验证本机 Godot OpenGL Compatibility；未执行微信构建或微信运行验证。
- 截图：`docs/previews/kaykit-home.png`、`kaykit-react.png`、`kaykit-terrain.png`。
