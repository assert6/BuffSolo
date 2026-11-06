#!/usr/bin/env python3
"""Prepare a WXGLX comparison from an existing, unchanged WeChat build."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

from build_wechat import CLI_DEFAULT, MAIN_PACKAGE_LIMIT, ROOT, TOTAL_PACKAGE_LIMIT, run, write_json


def hashes(directory):
    return {p.relative_to(directory).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in directory.rglob("*") if p.is_file()
            and p.name not in (".DS_Store", "project.private.config.json")}


def main():
    parser = argparse.ArgumentParser(description="复用已测试微信包，生成独立 WXGLX 对照工程")
    parser.add_argument("--source", type=Path, default=ROOT / "build/wechat")
    parser.add_argument("--open", action="store_true", help="生成后打开微信开发者工具")
    args = parser.parse_args()
    source = args.source.resolve()
    output = source.with_name(source.name + "-wxglx")
    manifest = json.loads((source / "buffsolo-build.json").read_text())
    if manifest.get("rendering") != "webgl2":
        raise RuntimeError("对照源必须是普通 WebGL2 构建。")
    before = hashes(source)
    if before.get("engine/buffsolo.bin") != manifest.get("pack_sha256"):
        raise RuntimeError("源游戏资源包与构建记录不一致，请先检查源工程。")
    cli = Path(os.environ.get("BUFFSOLO_WECHAT_CLI", CLI_DEFAULT))
    if args.open and not cli.is_file():
        raise RuntimeError("未找到微信开发者工具 CLI。")
    with tempfile.TemporaryDirectory(prefix=".wechat-wxglx-", dir=source.parent) as temporary:
        stage = Path(temporary) / "project"
        shutil.copytree(source, stage, ignore=shutil.ignore_patterns(".DS_Store", "project.private.config.json"))
        (stage / "glx-config.js").write_text("GameGlobal.__GODOT_DISABLE_WXGLX = false;\n")
        # A one-shot startup report stops before sustained gameplay measurement.
        diagnostic = (ROOT / "tools/wechat/wxglx_diagnostics.js").read_text()
        with (stage / "game.js").open("a") as entry:
            entry.write("\n" + diagnostic)
        project = json.loads((stage / "project.config.json").read_text())
        project["projectname"] = project.get("projectname", "BuffSolo") + "-WXGLX"
        write_json(stage / "project.config.json", project)
        manifest.update(rendering="wxglx", runtime_verified=False, device_runtime_verified=False,
                        comparison_source=str(source), comparison_pack_unchanged=True,
                        comparison_engine_unchanged=True, rendering_diagnostics="startup-once")
        write_json(stage / "buffsolo-build.json", manifest)
        after = hashes(stage)
        allowed = {"glx-config.js", "game.js", "project.config.json", "buffsolo-build.json"}
        changed = {name for name in before.keys() | after.keys() if before.get(name) != after.get(name)}
        if changed != allowed or hashes(source) != before:
            raise RuntimeError("单变量检查失败：存在非预期差异，或源包在准备期间被修改。")
        main_bytes = sum(p.stat().st_size for p in stage.rglob("*") if p.is_file()
                         and "engine" not in p.relative_to(stage).parts)
        total_bytes = sum(p.stat().st_size for p in stage.rglob("*") if p.is_file())
        if main_bytes > MAIN_PACKAGE_LIMIT or total_bytes > TOTAL_PACKAGE_LIMIT:
            raise RuntimeError("WXGLX 对照包超过微信构建体积预算。")
        previous = output.with_name(output.name + ".previous")
        if previous.exists():
            shutil.rmtree(previous)
        if output.exists():
            output.rename(previous)
        try:
            stage.rename(output)
        except OSError:
            if previous.exists():
                previous.rename(output)
            raise
    print(f"WXGLX 对照工程：{output}")
    print(f"原 WebGL2 工程保留：{source}")
    print(f"AppID 沿用源工程：{project['appid']}")
    print(f"游戏资源及全部 engine 文件逐字节一致：{manifest['pack_sha256']}")
    print(f"主包 {main_bytes / 1024:.0f} KiB，总包 {total_bytes / 1024 / 1024:.2f} MiB")
    print("手机启动后提示实际模式；不支持 WXGLX 的环境会回退 WebGL2。尚未验证手机性能。")
    if args.open:
        subprocess.run([str(cli), "close", "--project", str(output)],
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=45)
        print(run([cli, "cache", "--clean", "compile", "--project", output], timeout=45))
        print(run([cli, "open", "--project", output], timeout=45))


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, OSError, ValueError, subprocess.TimeoutExpired) as error:
        raise SystemExit(f"WXGLX 对照包准备失败：{error}")
