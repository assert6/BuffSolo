#!/bin/zsh
# Resolve the project relative to this script, regardless of the terminal's cwd.
cd -- "${0:A:h}" || exit 1

game_godot="${BUFFSOLO_GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$game_godot" ]]; then
  echo "未找到可运行的 Godot：$game_godot"
  echo "请安装 Godot，或通过 BUFFSOLO_GODOT 指定可执行文件路径。"
  if [[ -t 0 ]]; then
    read "?按回车关闭窗口…"
  fi
  exit 1
fi

"$game_godot" --path "$PWD/godot" "$@"
game_result=$?
if (( game_result != 0 )); then
  echo "游戏启动或运行失败，请查看上方日志。"
  if [[ -t 0 ]]; then
    read "?按回车关闭窗口…"
  fi
fi
exit $game_result
