#!/usr/bin/env python3
"""Export a fresh-adventure debug APK without changing editor style defaults."""
from pathlib import Path
import os
import shutil
import subprocess
import sys
import tempfile

from build_wechat import GODOT_VERSION, ROOT, VISUAL_STYLE, run, source_ignores


def main():
    godot = os.environ.get("BUFFSOLO_GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
    version = run([godot, "--version"]).strip()
    if version != GODOT_VERSION:
        raise RuntimeError(f"需要 Godot {GODOT_VERSION}，当前为 {version}")
    output = ROOT / "build/android"
    output.mkdir(parents=True, exist_ok=True)
    apk = output / "buffsolo-debug.apk"
    with tempfile.TemporaryDirectory(prefix=".android-source-", dir=ROOT / "build") as temporary:
        source = Path(temporary) / "godot"
        print("准备清新冒险风资源（保留仓库其他风格）…", flush=True)
        shutil.copytree(ROOT / "godot", source, ignore=source_ignores)
        config = source / "scripts/app/build_config.gd"
        config.write_text(
            'class_name BuildConfig\nextends RefCounted\n\n'
            'const MODE: String = "debug"\n'
            'const DEBUG_TOOLS_ENABLED: bool = true\n'
            'const VERBOSE_LOGGING: bool = true\n'
            f'const VISUAL_STYLES: Array[String] = ["{VISUAL_STYLE}"]\n'
            f'const DEFAULT_VISUAL_STYLE: String = "{VISUAL_STYLE}"\n\n'
            'static func debug_log(message: String) -> void:\n\tprint(message)\n'
        )
        print("导入 Godot 资源…", flush=True)
        run([godot, "--headless", "--path", source, "--editor", "--import"], timeout=600)
        print("导出并签名 Android 测试 APK…", flush=True)
        staged_apk = Path(temporary) / "buffsolo-debug.apk"
        run([godot, "--headless", "--path", source, "--export-debug", "Android", staged_apk], timeout=600)
        if not staged_apk.is_file() or staged_apk.stat().st_size < 1000:
            raise RuntimeError("Godot 未生成有效 APK")
        staged_apk.replace(apk)
    print(f"完成：{apk}\n大小：{apk.stat().st_size / 1024 / 1024:.1f} MiB")
    print("将 APK 发送到安卓手机安装；尚未代表真机运行验证通过。")


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, OSError, subprocess.TimeoutExpired) as error:
        print(f"Android 构建失败：{error}", file=sys.stderr)
        sys.exit(1)
