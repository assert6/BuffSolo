# 技能图标原始素材

这里的透明 PNG 由内置 imagegen 生成，保留完整分辨率供后续美术迭代；首版九张提示词见 `all-generation-prompts.json`，闪电链、毒疫、地裂斩提示词见 `damage-generation-prompts.json`。回溯的新版图标提示词见 `rewind-generation-prompt.json`。本目录位于 Godot 运行工程之外，不作为游戏资源导出。

运行时仅使用 `godot/assets/ui/skills/skill-icons.webp`：768 × 768 的 3 × 3 图集，每格 256 × 256，格内预留 8 像素透明边距。按行顺序为：

| 护盾 | 强化 | 再生 |
| --- | --- | --- |
| 速击 | 渴血 | 闪现 |
| 回溯 | 跳斩 | 影遁 |

图集源文件为 165,858 字节；Godot 以质量 0.9 的有损纹理导入并保留透明度，当前导入纹理为 161,084 字节。九张当前高清原图合计 10,050,317 字节，不留在 `godot/assets/`。

2026-11-04：“无影步”改名“回溯”，图标换为金色沙漏与青蓝回转箭头，稳定 ID 仍为 `shadow_step`。当前原图为 `shadow_step.png`，旧脚印版本归档在 `archive/shadow_step-footprints-v1.png`；离线打包仍占九宫格第 7 格。

新增伤害图标使用独立的 `godot/assets/ui/skills/damage-icons.webp`：768 × 256 的 3 × 1 图集，从左到右是闪电链、毒疫、地裂斩，同样每格 256 像素、边距 8 像素，源文件共 57,898 字节。火球术复用已有 `skill-and-controls.png` 中的图标。图集不限定必须九宫格，只需固定区域与透明间隔，避免空格占用和重复资源。

在项目根目录重建：

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --script ../tools/build_skill_atlas.gd -- "$PWD"
```

脚本使用 Godot 的 Image API 缩放、打包和编码；共享取图入口为 `LobbyPageArt.icon(id)`，大厅和战斗按钮使用同一份图集及 `AtlasTexture`，开启 `filter_clip` 防止相邻格串色。保留 `.webp.import` 的压缩设置即可重现运行时导入。
