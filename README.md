# 不服Solo

当前可试玩版本是 **Godot 操作原型**：森林单线地图、占位战士、战斗 HUD、移动摇杆与实时调参面板。

- 用 Godot 4.7.2 导入 [godot/project.godot](godot/project.godot)，按 F5 运行。
- 拖动左下摇杆或使用 WASD/方向键移动；右上“调手感”可以调整速度、镜头和摇杆。
- [原型使用说明](godot/README.md) · [实施状态](docs/implementation-status.md) · [游戏设计](docs/game-design.md) · [技术方案](docs/technical-design.md)

双击根目录的 **`编译微信小游戏.command`**，或运行 `python3 tools/build_wechat.py --open`，即可重新生成 `build/wechat/` 并打开微信开发者工具。首次需在工具的「设置 → 安全设置」开启服务端口。[微信调试说明](docs/wechat-debugging.md)

目前已生成微信工程，微信模拟器与真机运行尚待首次验证；战斗尚未接入。下方保留原始微信示例说明，其根目录 `game.js` 不是新原型入口。

## 原微信示例（保留）

示例相关说明查阅[新手教程](https://developers.weixin.qq.com/minigame/dev/guide/develop/start.html)

## 源码目录介绍

```
├── audio                                      // 音频资源
├── images                                     // 图片资源
├── js
│   ├── base
│   │   ├── animatoin.js                       // 帧动画的简易实现
│   │   ├── pool.js                            // 对象池的简易实现
│   │   └── sprite.js                          // 游戏基本元素精灵类
│   ├── libs
│   │   └── tinyemitter.js                     // 事件监听和触发
│   ├── npc
│   │   └── enemy.js                           // 敌机类
│   ├── player
│   │   ├── bullet.js                          // 子弹类
│   │   └── index.js                           // 玩家类
│   ├── runtime
│   │   ├── background.js                      // 背景类
│   │   ├── gameinfo.js                        // 用于展示分数和结算界面
│   │   └── music.js                           // 全局音效管理器
│   ├── databus.js                             // 管控游戏状态
│   ├── main.js                                // 游戏入口主函数
│   └── render.js                              // 基础渲染信息
├── .eslintrc.js                               // 代码规范
├── game.js                                    // 游戏逻辑主入口
├── game.json                                  // 游戏运行时配置
├── project.config.json                        // 项目配置
└── project.private.config.json                // 项目个人配置
```
