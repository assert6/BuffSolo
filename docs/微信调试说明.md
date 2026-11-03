# 微信小游戏一键构建与调试

## 日常使用

1. 先在 Godot 调整并保存工程。
2. 双击仓库根目录的 `编译微信小游戏.command`。
3. 脚本重新生成 `build/wechat/` 并尝试在微信开发者工具打开它。在工具中点击「编译」查看画面，点击「预览」扫码做真机调试。

日常调试应打开 `build/wechat/`，发布模式应打开 `build/wechat-release/`；原空战示例已删除，根目录只保留源码、工具和构建配置。

## 只需完成一次

- 用微信登录已安装的微信开发者工具，账号需有当前小游戏 AppID 的项目权限。
- 微信开发者工具 → 设置 → 安全设置 → 开启「服务端口」，允许脚本自动打开项目。本机已开启并成功打开工程。
- 当前脚本直接读取根 `project.config.json` 的 AppID，不需要填写第二遍。
- 首次会下载约 11 MB 的模板并检查 SHA-256，之后复用 `.cache/wechat/`。本机已下载完成，不需要手工安装 Godot 插件或导出模板。

服务端口未开启时，可以手动在开发者工具中导入 `build/wechat/`；再次运行脚本仍能重新生成工程。

## 命令行

在仓库根目录执行：

```sh
# 构建调试版并打开工具（不传 --mode 也默认为 debug）
python3 tools/build_wechat.py --mode debug --open

# 构建发布版；加 --open 可在工具中检查这个发布包
python3 tools/build_wechat.py --mode release

# 只构建
python3 tools/build_wechat.py

# 检查 Godot、AppID、开发者工具是否存在
python3 tools/build_wechat.py --check
```

Godot 路径可通过 `BUFFSOLO_GODOT` 指定，微信 CLI 路径可通过 `BUFFSOLO_WECHAT_CLI` 指定。当前锁定本机官方 `4.7.2.stable.official.ed1daf0bf`；更换引擎时脚本会停止，避免无意混用版本。

## 调试版与发布版

| 项目 | debug（默认） | release |
| --- | --- | --- |
| 输出目录 | `build/wechat/` | `build/wechat-release/` |
| 微信工程名 | `BuffSolo-Godot-debug` | `BuffSolo-Godot-release` |
| 血量、血量上限、调手感、速度读数 | 创建并启用 | 不创建，调试修改入口直接返回 |
| 游戏详细日志 | `BuildConfig.debug_log()` 输出 | 关闭；错误与第三方引擎日志不屏蔽 |
| 普通血条、摇杆、地图、暂停、回到起点 | 保留 | 保留 |
| 测试资源 | 排除 `tests/*` | 排除 `tests/*` |
| 独立调试资源 | 保留 | 排除下述约定目录 |

构建脚本复制 `godot/` 到临时目录，并在副本中生成 `scripts/app/build_config.gd`。源工程始终保持 debug 默认值，因此运行发布构建后，Godot F5 调试仍可正常使用。无需手动改 env，也不依据开发者工具、手机平台或引擎的 `OS.is_debug_build()` 判断模式。

后续独立调试资源放在 `godot/debug/`、`godot/scripts/debug/`、`godot/scenes/debug/` 或 `godot/assets/debug/`；release 在导入前移除这些目录。共享脚本里的调试分支不会被物理删除；不要从共享脚本静态引用已排除的调试资源。新增游戏详细日志统一使用 `BuildConfig.debug_log()`。

构建记录 `buffsolo-build.json` 包含 `mode`、`debug_tools_enabled`、`verbose_logging` 与 `mode_checks_passed`。构建会实际加载导出包，检查模式、调试 UI 是否存在、调试调用是否生效，以及正常暂停、恢复、重置和移动；失败时不替换已有产物。两种模式使用同一微信引擎模板，release 表示关闭游戏调试能力，不代表更换了引擎二进制或已上传发布。

## 构建内容

- 官方 Godot CLI 使用 `godot/export_presets.cfg` 的 `WeChat Pack` 预设打包资源与源码，不需要官方 Web 引擎模板。
- 使用固定的 GodotHub 微信运行模板 `minigame4.7.0.8.tpz`，通过生成的 `engine/game.js` 加载当前 `engine/buffsolo.bin`。不使用模板自带的 Demo 资源与示例分包。
- 生成横屏配置、当前 AppID、引擎分包与 `buffsolo-build.json` 构建记录。测试脚本不进入资源包。
- 默认使用标准 WebGL2。需要对比模板 WXGLX 时运行 `python3 tools/build_wechat.py --wxglx`。
- 在临时目录完成构建、资源包独立加载、模式行为与体积检查后才替换输出；上一次成功产物分别保存在 `build/wechat.previous/` 或 `build/wechat-release.previous/`。
- 所有游戏修改回到 `godot/` 源码；对应模式的输出目录会被重新生成。脚本只构建和打开工具，不上传、不发布。

## 验证状态与排错

已验证：模板下载和哈希校验、重复构建、Godot 资源导出、导出包独立加载、横屏与 AppID 配置生成。当前主包约 100 KiB，总包约 8.7 MiB。

已验证微信开发者工具 2.02.2609240、基础库 3.15.2 下启动并显示横屏地图、角色、血条与摇杆；用户已确认可以运行。手机真机运行尚未验证。

模板维护方标注内核为 `4.7.2-rc`，本地编辑器为官方 `4.7.2`。当前组合已完成微信模拟器启动验证。构建脚本本身不执行微信运行测试，因此每次新构建记录仍保留 `runtime_verified: false`，不能据此推断新产物或手机真机已通过。出现微信启动错误时，应保留控制台第一条错误与构建记录排查，不要混入其他版本的 WASM/PCK。

### 启动画面后提示无法打开资源包

本机曾出现 `Cannot open resource pack '/engine/buffsolo.pck'`，微信文件 API 对该文件返回 `permission denied`。构建脚本现将导出的 PCK 内容以 `.bin` 扩展名发布，与上游微信导出器一致，入口加载 `engine/buffsolo.bin`；修改后已进入地图。

更新后如果错误仍指向旧的 `.pck`，在开发者工具中清理「编译缓存」后重新编译。若停在竖屏黑色空壳且控制台为空，可关闭当前项目后，重新导入或打开 `build/wechat/`。

若工具提示 WebAssembly 未启用，可按模板随包「使用前阅读.md」在开发者工具通用设置的浏览器实验设置中启用 Experimental WebAssembly，再重启工具。手机 iOS 模式权限等以工具提示和小游戏后台能力为准。

来源：[GodotHub 仓库](https://github.com/godothub/godot-minigame)、[4.7 模板发布页](https://github.com/godothub/godot-minigame/releases/tag/4.7)、[微信 CLI 说明](https://developers.weixin.qq.com/miniprogram/dev/devtools/cli.html)。模板 SHA-256 固定在脚本中；上游 MIT 许可保存在 `tools/wechat-template.LICENSE`。
