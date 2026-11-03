# KayKit 草丛

清新冒险训练场使用 [KayKit Forest Nature Pack](https://kaylousberg.itch.io/kaykit-forest) 1.0 FREE 的原版模型：四种草簇、两种低矮灌木，共用作者的纹理图集。许可为 CC0；原始 ZIP、许可证和 SHA256 记录存放在 `source/清新冒险风/装饰/KayKitForest/`。

运行时资源只导入选中的模型，位于 `godot/assets/styles/fresh_adventure/kaykit_forest/`。重建资源：

```sh
python3 tools/import_kaykit_forest.py source/清新冒险风/装饰/KayKitForest/KayKit_Forest_Nature_Pack_1.0_FREE.zip
```

`KayKitFoliage` 在道路两侧分簇摆放，避开河面、桥口和旗杆；草较低，灌木位于更远的树下。沿道路分段使用 MultiMesh 批量绘制，支持分段视锥裁剪。顶点着色器提供轻微风摆，与训练场一起暂停，不增加碰撞或隐身规则。

后续调整密度、高度和分布，修改 `godot/scripts/presentation/kaykit_foliage.gd`；风幅度在 `godot/assets/styles/fresh_adventure/kaykit_foliage.gdshader` 中修改。当前未替换原有树和岩石，完整源 ZIP 包含同系列树和岩石，可继续挑选。

验证使用原生 Godot 的项目检查脚本和 `kaykit_visual_smoke.gd` 实际渲染截图。本次不构建微信小游戏。
