#!/usr/bin/env python3
"""Optional asset tool: subset the OFL Noto Sans SC source font for this prototype.

Usage: python3 tools/subset_font.py /path/to/NotoSansSC[wght].ttf
Requires fontTools; not needed to open or play the committed Godot project.
"""
from pathlib import Path
import sys
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools import subset

ROOT = Path(__file__).resolve().parents[1]
font = TTFont(sys.argv[1])
if "fvar" in font:
    font = instantiateVariableFont(font, {"wght": 400}, inplace=True)
characters = "".join(chr(i) for i in range(32, 127)) + "不服Solo · 操作原型"
for source in (ROOT / "godot" / "scripts").rglob("*.gd"):
    characters += source.read_text()
options = subset.Options()
options.name_IDs = [0, 1, 2, 3, 4, 5, 6, 13, 14]
subsetter = subset.Subsetter(options=options)
subsetter.populate(text=characters)
subsetter.subset(font)
for record in font["name"].names:
    names = {1: "BuffSolo UI", 2: "Regular", 3: "BuffSoloUI-Regular-Prototype", 4: "BuffSolo UI Regular", 6: "BuffSoloUI-Regular"}
    if record.nameID in names:
        record.string = names[record.nameID].encode(record.getEncoding(), errors="replace")
destination = ROOT / "godot" / "assets" / "fonts" / "buffsolo_ui.ttf"
font.save(destination)
print(f"Font subset: {destination}, {destination.stat().st_size:,} bytes")
