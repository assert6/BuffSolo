# 微信小游戏一键构建与调试

## 日常使用

1. 先在 Godot 调整并保存工程。
2. 双击仓库根目录的 `编译微信小游戏.command`。
3. 脚本重新生成 `build/wechat/` 并尝试在微信开发者工具打开它。在工具中点击「编译」查看画面，点击「预览」扫码做真机调试。

微信开发者工具应打开 `build/wechat/`，根目录仍是原空战示例。

## 只需完成一次

- 用微信登录已安装的微信开发者工具，账号需有当前小游戏 AppID 的项目权限。
- 微信开发者工具 → 设置 → 安全设置 → 开启「服务端口」，允许脚本自动打开项目。本机当前未开启，因此已经生成工程，但 CLI 尚不能打开它。
- 当前脚本直接读取根 `project.config.json` 的 AppID，不需要填写第二遍。
- 首次会下载约 11 MB 的模板并检查 SHA-256，之后复用 `.cache/wechat/`。本机已下载完成，不需要手工安装 Godot 插件或导出模板。

服务端口未开启时，可以手动在开发者工具中导入 `build/wechat/`；再次运行脚本仍能重新生成工程。

## 命令行

在仓库根目录执行：

```sh
# 构建并打开工具
python3 tools/build_wechat.py --open

# 只构建
python3 tools/build_wechat.py

# 检查 Godot、AppID、开发者工具是否存在
python3 tools/build_wechat.py --check
```

Godot 路径可通过 `BUFFSOLO_GODOT` 指定，微信 CLI 路径可通过 `BUFFSOLO_WECHAT_CLI` 指定。当前锁定本机官方 `4.7.2.stable.official.ed1daf0bf`；更换引擎时脚本会停止，避免无意混用版本。

## 构建内容

- 官方 Godot CLI 使用 `godot/export_presets.cfg` 的 `WeChat Pack` 预设打包资源与源码，不需要官方 Web 引擎模板。
- 使用固定的 GodotHub 微信运行模板 `minigame4.7.0.8.tpz`，通过生成的 `engine/game.js` 加载当前 `engine/buffsolo.pck`。不使用模板自带的 Demo 资源与示例分包。
- 生成横屏配置、当前 AppID、引擎分包与 `buffsolo-build.json` 构建记录。测试脚本不进入资源包。
- 默认使用标准 WebGL2。需要对比模板 WXGLX 时运行 `python3 tools/build_wechat.py --wxglx`。
- 在临时目录完成构建、资源包独立加载与体积检查后才替换输出；上一次成功产物保存在 `build/wechat.previous/`。
- 所有游戏修改回到 `godot/` 源码；`build/wechat/` 会被重新生成。脚本只构建和打开工具，不上传、不发布。

## 验证状态与排错

已验证：模板下载和哈希校验、重复构建、Godot 资源导出、导出包独立加载、横屏与 AppID 配置生成。当前主包约 99 KiB，总包约 8.7 MiB。

尚未验证：微信模拟器和手机真机运行。自动打开目前被开发者工具「服务端口关闭」拦住。

模板维护方标注内核为 `4.7.2-rc`，本地编辑器为官方 `4.7.2`。本机独立加载成功不能代替此组合在微信中的首次运行验证，构建记录因此保留 `runtime_verified: false`。出现微信启动错误时，应保留控制台第一条错误与构建记录排查，不要混入其他版本的 WASM/PCK。

若工具提示 WebAssembly 未启用，可按模板随包「使用前阅读.md」在开发者工具通用设置的浏览器实验设置中启用 Experimental WebAssembly，再重启工具。手机 iOS 模式权限等以工具提示和小游戏后台能力为准。

来源：[GodotHub 仓库](https://github.com/godothub/godot-minigame)、[4.7 模板发布页](https://github.com/godothub/godot-minigame/releases/tag/4.7)、[微信 CLI 说明](https://developers.weixin.qq.com/miniprogram/dev/devtools/cli.html)。模板 SHA-256 固定在脚本中；上游 MIT 许可保存在 `tools/wechat-template.LICENSE`。
