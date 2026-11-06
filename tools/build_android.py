#!/usr/bin/env python3
"""Export a fresh-adventure debug or release APK in an isolated project copy."""
from pathlib import Path
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

from build_wechat import GODOT_VERSION, ROOT, VISUAL_STYLE, run, source_ignores


def configure_release_signing(test_signing):
    if test_signing:
        # Reuse the editor's debug key so this APK can replace the existing
        # test install. Signing does not change the selected engine template.
        if sys.platform == "darwin":
            settings_dir = Path.home() / "Library/Application Support/Godot"
        elif sys.platform == "win32":
            settings_dir = Path(os.environ.get("APPDATA", Path.home())) / "Godot"
        else:
            settings_dir = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / "godot"
        version = ".".join(GODOT_VERSION.split(".")[:2])
        settings = settings_dir / f"editor_settings-{version}.tres"
        values = {}
        if settings.is_file():
            for key, value in re.findall(r'^export/android/(debug_keystore(?:_user|_pass)?)\s*=\s*(".*")$', settings.read_text(), re.M):
                values[key] = json.loads(value)
        signing = {
            "PATH": os.environ.get("GODOT_ANDROID_KEYSTORE_DEBUG_PATH") or values.get("debug_keystore") or str(Path.home() / ".android/debug.keystore"),
            "USER": os.environ.get("GODOT_ANDROID_KEYSTORE_DEBUG_USER") or values.get("debug_keystore_user") or "androiddebugkey",
            "PASSWORD": os.environ.get("GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD") or values.get("debug_keystore_pass") or "android",
        }
        for key, value in signing.items():
            os.environ[f"GODOT_ANDROID_KEYSTORE_RELEASE_{key}"] = value
    required = [f"GODOT_ANDROID_KEYSTORE_RELEASE_{key}" for key in ("PATH", "USER", "PASSWORD")]
    if any(not os.environ.get(key) for key in required):
        raise RuntimeError("Release 需要签名：请设置 GODOT_ANDROID_KEYSTORE_RELEASE_PATH、"
                           "GODOT_ANDROID_KEYSTORE_RELEASE_USER、GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD。"
                           "仅手机性能测试可加 --test-signing，复用本机测试证书。")
    key_path = Path(os.environ[required[0]]).expanduser().resolve()
    if not key_path.is_file():
        raise RuntimeError("签名证书文件不存在，请检查签名路径；测试证书可先用原 Debug 命令生成。")
    os.environ[required[0]] = str(key_path)


def main():
    parser = argparse.ArgumentParser(description="导出不服Solo Android APK（清新冒险风）")
    parser.add_argument("--mode", choices=("debug", "release"), default="debug")
    parser.add_argument("--test-signing", action="store_true", help="Release 使用本机 Debug 证书签名，仅用于手机测试")
    args = parser.parse_args()
    if args.test_signing and args.mode != "release":
        parser.error("--test-signing 仅用于 --mode release；Debug 默认使用测试证书")
    debug = args.mode == "debug"
    if not debug:
        configure_release_signing(args.test_signing)
    godot = os.environ.get("BUFFSOLO_GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
    version = run([godot, "--version"]).strip()
    if version != GODOT_VERSION:
        raise RuntimeError(f"需要 Godot {GODOT_VERSION}，当前为 {version}")
    output = ROOT / "build/android"
    output.mkdir(parents=True, exist_ok=True)
    suffix = "release-test" if args.test_signing else args.mode
    apk = output / f"buffsolo-{suffix}.apk"
    print(f"构建模式：{args.mode}\n签名：{'测试证书' if debug or args.test_signing else '正式证书'}", flush=True)
    with tempfile.TemporaryDirectory(prefix=".android-source-", dir=ROOT / "build") as temporary:
        source = Path(temporary) / "godot"
        print("准备清新冒险风资源（保留仓库其他风格）…", flush=True)
        shutil.copytree(ROOT / "godot", source, ignore=source_ignores)
        config = source / "scripts/app/build_config.gd"
        config.write_text(
            'class_name BuildConfig\nextends RefCounted\n\n'
            f'const MODE: String = "{args.mode}"\n'
            f'const DEBUG_TOOLS_ENABLED: bool = {str(debug).lower()}\n'
            f'const VERBOSE_LOGGING: bool = {str(debug).lower()}\n'
            f'const VISUAL_STYLES: Array[String] = ["{VISUAL_STYLE}"]\n'
            f'const DEFAULT_VISUAL_STYLE: String = "{VISUAL_STYLE}"\n\n'
            'static func debug_log(message: String) -> void:\n\tif VERBOSE_LOGGING:\n\t\tprint(message)\n'
        )
        if not debug:
            for relative in ("debug", "scripts/debug", "scenes/debug", "assets/debug"):
                path = source / relative
                if path.is_dir():
                    shutil.rmtree(path)
        print("导入 Godot 资源…", flush=True)
        run([godot, "--headless", "--path", source, "--editor", "--import"], timeout=600)
        print(f"导出并签名 Android {args.mode} APK…", flush=True)
        staged_apk = Path(temporary) / apk.name
        run([godot, "--headless", "--path", source,
             "--export-debug" if debug else "--export-release", "Android", staged_apk], timeout=600)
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
