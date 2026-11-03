# BuffSolo UI font

`buffsolo_ui.ttf` (weight 400) and `buffsolo_ui_bold.ttf` (weight 700) are static subsets of Noto Sans SC, renamed
“BuffSolo UI” for this prototype. It contains the current GDScript source text
and printable ASCII. Source: Google Fonts, `ofl/notosanssc/NotoSansSC[wght].ttf`.

- Source: https://github.com/google/fonts/tree/main/ofl/notosanssc
- License: SIL Open Font License 1.1, see `OFL.txt` (copyright notice retained).
- Changes: fixed weights 400/700, glyph subset, family/PostScript names changed.

To add UI characters later, run `tools/subset_font.py` against the original
source font, then reimport in Godot. fontTools is an optional asset-generation
dependency; it is not needed to play the game.
