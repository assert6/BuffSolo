# 不服Solo

当前目标平台是 **App（Android）和 Web**。首页新增四位号码 1v1：双方连接同一个服务端、输入相同号码，匹配后自动开战。服务端负责移动、技能、伤害、选卡与胜负；选卡不暂停，8 秒未选自动选择第一张，期间仍可能被击杀。先击杀对方三次或摧毁核心获胜。启动方式与玩法见 [联机对战说明](docs/联机对战.md)，服务端位于根目录 [server/](server/README.md)。

原有 **Godot 爬层玩法**保留：可选择战士、刺客、法师、射手，带小兵推进、升级选卡、击败 Boss，通关后挑战更高层。四个职业使用各自模型、基础属性、成长与被动；坦克暂不显示在选择列表。以下暂停选卡、层数与 Boss 规则仅适用于单人爬层。

- 用 Godot 4.7.2 导入 [godot/project.godot](godot/project.godot)，按 F5；也可双击 `start_godot.command`。
- 在大厅“职业”页用左右箭头选择出战职业，返回后选择已解锁层数并点击“开始爬塔”。首版开放第 1–10 层，每层独立重置成长；通关解锁与最好用时本地保存。
- 四个职业共用技能库：伤害槽可选择旋风斩、火球术、闪电链、毒疫、地裂斩；增益槽可选择狂暴、护盾、强化、再生、速击、渴血；位移槽可选择飞踢、闪现、回溯、跳斩、影遁。左右浏览可用技能即选择，寒冰箭与翻滚已从选择列表移除。移动用左下摇杆或 WASD，普攻长按或 Space，三个技能用按钮或 1/2/3（松开释放）。毒疫可拖动选择落点远近，点按辅助选敌；回溯释放后 2 秒内可再按返回。升级暂停三选一，强化图鉴仅供浏览。
- 普攻已有蓄力挥剑、剑光和命中火花；旋风斩使用环身风刃，狂暴有持续光效，飞踢有跃起动作与定向拖尾。清新/暗黑战士均使用真实战斗事件驱动动作，暂停时一起冻结。
- 快速看技能特效：进入对局后点左上“技能预览”或按 F6，分类点击图标即释放，支持循环播放和重置；关闭后继续原对局，不改变装备或进度。此入口仅 debug 版本可见。
- 双方小兵与敌方 Boss 的生命、攻击均为 `基础值 × 1.17^(层数 - 1)`。每层限时 5 分钟；60 秒或敌方两塔均毁召出 Boss，击败 Boss 通关，核心被毁或超时失败。
- 死亡 5 秒后满血复活，保留本层成长并清除临时增益；结算可重试、下一层或返回大厅。暂停菜单也可返回大厅。重试、下一层与返回大厅保留本次运行中选择的职业与技能。
- 技能、卡牌、修改器与效果注册分别组织，方便继续扩展；当前敌人表现、Boss 调度和数值仍在打磨，完整边界见 [实施状态](docs/实施状态.md)。

[试玩与开发说明](godot/README.md) · [游戏设计](docs/游戏设计.md) · [技术方案](docs/技术实现方案.md)

双击 **`build_wechat_game.command`**，或运行 `python3 tools/build_wechat.py --open`，可生成 `build/wechat/` 并打开微信开发者工具。首次需在工具「设置 → 安全设置」开启服务端口。构建需含 `libmp3lame`、`libvorbis` 的 FFmpeg；先运行 `python3 tools/build_wechat.py --check` 检查依赖。[微信调试说明](docs/微信调试说明.md)

微信构建在临时副本中压缩纹理和两首背景音乐、筛选骷髅运行时动画，原素材与桌面导入配置保留。2026-11-05 优化后的 debug/release 均构建成功，本地工程约 15.54 MiB；独立包中的四职业、三类骷髅、模式与大厅往返检查均 0 失败。生成工程启用 `bigPackageSizeSupport`，脚本采用 16 MiB 总包预算；微信 CLI 预览已成功生成二维码，服务端返回总包 16,080,431 B。手机尚未扫码验证，完整范围见 [微信调试说明](docs/微信调试说明.md)。

默认构建为 **debug**，提供“调手感”和速度读数；血量预览滑块已从实战移除。`python3 tools/build_wechat.py --mode release` 生成独立的 `build/wechat-release/`，隐藏调参和速度读数。Godot F5 使用 debug 配置。

安卓手机测试：运行 `python3 tools/build_android.py`，生成 `build/android/buffsolo-debug.apk`。脚本使用 Godot 4.7.2 的 Android 模板和本机 Java/Android SDK，仅打包清新冒险风、保留调试入口，原素材与编辑器配置不变。将 APK 传到安卓手机，允许该来源安装应用后打开即可；当前导出面向 ARM64 手机。Android APK 导出不经过微信工具。

测试 Release 性能：运行 `python3 tools/build_android.py --mode release --test-signing`，生成 `build/android/buffsolo-release-test.apk`。使用真正的 Release 引擎模板，关闭游戏调试入口与详细日志；签名复用本机 Godot 测试证书，供手机安装测试。

正式签名 APK：设置 `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`（证书绝对路径）、`GODOT_ANDROID_KEYSTORE_RELEASE_USER`（密钥别名）、`GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`（密码）后，运行 `python3 tools/build_android.py --mode release`，生成 `build/android/buffsolo-release.apk`。证书和密码不写入仓库；证书创建及密码要求见 [Godot Android 导出文档](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html#exporting-for-google-play-store)。`--test-signing` 仅用于测试，不用于商店发布；切换签名证书后不能直接覆盖此前不同签名的同包名安装。

Web 导出（需 Godot 4.7.2 及匹配的 Web 导出模板）：

```bash
# 导出 debug 版本，启动本地服务并打开浏览器；Ctrl+C 停止服务
python3 tools/build_web.py --open

# 导出正式版本，隐藏调试入口
python3 tools/build_web.py --mode release
```

输出分别为 `build/web/` 和 `build/web-release/`，仅包含清新冒险风，仓库原素材保留。发布时将输出目录内的全部文件上传到 HTTPS 静态托管，保留文件名，以 `index.html` 为入口；服务器应将 `.wasm` 返回为 `application/wasm`，不要将资源请求重写为 HTML。采用单线程 Web 导出，不需要多线程的跨源隔离响应头。不要直接双击 HTML，以 HTTP/HTTPS 方式访问。

仅导出运行 `python3 tools/build_web.py`；自选预览端口可加 `--port 8090`，局域网监听可加 `--host 0.0.0.0`。构建会检查独立资源包及大厅/战斗入口，浏览器和手机的画面、触控与性能仍需实际试玩确认。Godot 编辑器的 Web 预设也可手动导出，但清新风筛选和 debug/release 配置由此脚本负责。

Web 横屏入口由脚本自动加入：触屏设备点击进入时尝试全屏并锁定横屏；竖屏时显示旋转提示、阻止游戏输入，并暂停对局，恢复横屏后仍保留已有的手动暂停状态。浏览器不支持方向锁定时，请关闭手机竖屏锁定并手动横放。这一限制无法仅靠 Godot 设置绕过；桌面横屏窗口直接进入大厅。直接在编辑器中导出不包含此网页入口，发布请使用脚本。

GitHub Pages 试玩部署：

```bash
# 重新构建 release，并上传到公开试玩仓库（pages remote）的 gh-pages 分支
python3 tools/deploy_github_pages.py

# 已构建好时直接发布现有 release
python3 tools/deploy_github_pages.py --skip-build

# 只检查已有发布包，不上传
python3 tools/deploy_github_pages.py --skip-build --dry-run
```

每次发布会用当前构建重新创建一个无父提交，并覆盖 `gh-pages`，该分支始终只保留一个最新构建提交，不累积构建历史。已有的旧提交链会在下次成功发布时从分支历史中移除；其他分支不受影响。脚本使用带明确远端版本检查的强制推送，如果上传期间别人也更新了发布分支，会拒绝覆盖，重新运行即可。GitHub 上不再可达的旧对象仍可能暂时保留，强制推送不等于立即清空服务器存储。

首次上传后，进入 [BuffSolo-Web 的 Pages 设置](https://github.com/assert6/BuffSolo-Web/settings/pages)，Source 选 **Deploy from a branch**，Branch 选 **gh-pages**，目录选 **/(root)**，点击 **Save**。等待仓库 Actions 中 Pages 部署成功，再打开 `https://assert6.github.io/BuffSolo-Web/`；若配置过自定义域名，以 Pages 设置显示的地址为准。以后再次运行部署命令，分支更新就会触发发布。[GitHub 官方配置说明](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)

脚本在临时 Git 仓库中操作，只上传导出结果与 `.nojekyll`，不切换当前源码分支，也不提交源码中的未提交修改；已有站点的 `CNAME` 会保留。默认使用 `pages` 的推送地址和本机 Git 身份，`origin` 继续指向私有源码仓库。新克隆的工作区需先运行 `git remote add pages https://github.com/assert6/BuffSolo-Web.git`。公开仓库的写入仍需 GitHub 身份认证；HTTPS 需配置 Git 凭据，SSH 需配置密钥。推送成功只代表分支已上传，最终是否上线仍需看 Pages 部署结果。

免费套餐支持公开仓库的 Pages；本项目的公开试玩仓库为 `assert6/BuffSolo-Web`，私有源码保留在 `assert6/BuffSolo`。可用 `--remote <名称>` 指定其他发布仓库。试玩站点公开可访问。手机建议横屏打开链接；首次需要下载引擎和资源，加载速度取决于网络。


## 目录

- `godot/`：玩法源码、场景、技能/卡牌定义和表现资源。
- `server/`：App/Web 共用的 WebSocket 权威对战服务、启动器和网络集成测试。
- `tools/`：检查、字体处理与微信/Android/Web 构建脚本。
- `docs/`：设计、技术方案、调试说明和实施状态。
- `source/`：各风格原始素材、交付清单与许可，见 [素材提供说明](source/素材提供说明.md)。清新/暗黑资源保留，正式对局不提供风格切换控件。
- `build/wechat/`、`build/wechat-release/`：生成的 debug/release 微信工程。
- `project.config.json`：构建脚本读取的 AppID 配置。
