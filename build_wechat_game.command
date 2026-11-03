#!/bin/zsh
cd -- "${0:A:h}"
python3 tools/build_wechat.py --mode debug --open
result=$?
if (( result != 0 )); then
  echo "构建未完成，请查看上方错误。"
fi
read "?按回车关闭窗口…"
exit $result
