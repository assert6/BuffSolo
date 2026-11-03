class_name FactionColors
extends RefCounted
## 阵营识别色：水晶、防御塔、旗帜共用；后续小兵的阵营标记也从这里取色。

const FRIENDLY: Color = Color("#1747B6")
const ENEMY: Color = Color("#EE0010")

static func color_for(friendly: bool) -> Color:
	return FRIENDLY if friendly else ENEMY
