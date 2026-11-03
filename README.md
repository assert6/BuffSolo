# 不服Solo

当前可试玩版本是 **Godot 操作原型**：森林单线地图、占位战士、战斗 HUD、移动摇杆与实时调参面板。

- 用 Godot 4.7.2 导入 [godot/project.godot](godot/project.godot)，按 F5 运行。
- 拖动左下摇杆或使用 WASD/方向键移动；右上“调手感”可以调整速度、镜头和摇杆。
- [原型使用说明](godot/README.md) · [实施状态](docs/实施状态.md) · [游戏设计](docs/游戏设计.md) · [技术方案](docs/技术实现方案.md)

双击根目录的 **`编译微信小游戏.command`**，或运行 `python3 tools/build_wechat.py --open`，即可重新生成 `build/wechat/` 并打开微信开发者工具。首次需在工具的「设置 → 安全设置」开启服务端口。[微信调试说明](docs/微信调试说明.md)

目前已通过微信模拟器启动验证，可显示地图、角色与操作界面；真机尚未验证，战斗尚未接入。原空战示例已删除，微信开发者工具请导入 `build/wechat/`。

默认构建为 **debug**，保留血量和手感调试。生成 **release** 使用 `python3 tools/build_wechat.py --mode release`，产物位于 `build/wechat-release/`，不显示血量调节、调手感和速度读数。两种模式独立输出；Godot F5 始终保留调试功能。

## 目录说明

- `godot/`：Godot 游戏源码、场景和资源。
- `tools/`：检查、字体处理与微信构建脚本。
- `docs/`：设计、技术方案、调试说明和实施状态。
- `source/`：暗黑史诗风、清新冒险风、潮流竞技风的原始素材、交付清单和资源登记；见 [素材提供说明](source/素材提供说明.md)。当前是收集目录，游戏内风格切换尚待接入。
- `build/wechat/`：生成的微信小游戏工程。
- `build/wechat-release/`：生成的发布模式微信小游戏工程。
- `project.config.json`：构建脚本读取的 AppID 配置。
- `编译微信小游戏.command`：一键构建并打开微信开发者工具。
