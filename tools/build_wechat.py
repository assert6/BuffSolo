#!/usr/bin/env python3
"""Build the Godot training prototype into a WeChat minigame directory."""
from pathlib import Path
import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
GODOT_VERSION = "4.7.2.stable.official.ed1daf0bf"
TEMPLATE = "minigame4.7.0.8.tpz"
TEMPLATE_SHA = "6e9938ec4f8de0cd9b693a1d851a6b361a7397d6f3ee6a6de4909b053bac8a23"
TEMPLATE_URL = "https://github.com/godothub/godot-minigame/releases/download/4.7/" + TEMPLATE
CACHE = ROOT / ".cache" / "wechat"
OUTPUT = ROOT / "build" / "wechat"
CLI_DEFAULT = "/Applications/wechatwebdevtools.app/Contents/MacOS/cli"


def run(command, timeout=180):
    result = subprocess.run([str(x) for x in command], stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True, timeout=timeout)
    clean = re.sub(r"\x1b\[[0-9;]*m", "", result.stdout)
    if result.returncode or re.search(r"(?:SCRIPT ERROR|ERROR):", clean):
        raise RuntimeError(clean.strip() or f"命令失败：{command[0]}")
    return clean


def write_json(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")


def template_archive():
    CACHE.mkdir(parents=True, exist_ok=True)
    archive = CACHE / TEMPLATE
    if not archive.exists():
        print("首次下载微信运行模板（约 11 MB）…", flush=True)
        temporary = CACHE / (TEMPLATE + ".download")
        run(["curl", "--fail", "--location", "--retry", "2", "--max-time", "120",
             TEMPLATE_URL, "--output", temporary])
        if hashlib.sha256(temporary.read_bytes()).hexdigest() != TEMPLATE_SHA:
            temporary.unlink()
            raise RuntimeError("模板 SHA-256 不匹配，已停止构建。")
        temporary.replace(archive)
    if hashlib.sha256(archive.read_bytes()).hexdigest() != TEMPLATE_SHA:
        raise RuntimeError(f"缓存模板损坏，请删除后重试：{archive}")
    return archive


def main():
    parser = argparse.ArgumentParser(description="一键构建 Godot 微信小游戏（不上传）")
    parser.add_argument("--open", action="store_true", help="构建后打开微信开发者工具")
    parser.add_argument("--check", action="store_true", help="仅检查本机依赖")
    parser.add_argument("--wxglx", action="store_true", help="启用模板的 WXGLX；默认标准 WebGL2")
    args = parser.parse_args()
    godot = os.environ.get("BUFFSOLO_GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
    cli = Path(os.environ.get("BUFFSOLO_WECHAT_CLI", CLI_DEFAULT))
    if not Path(godot).is_file():
        raise RuntimeError("未找到 Godot。安装 Godot 4.7.2，或设置 BUFFSOLO_GODOT。")
    version = run([godot, "--version"]).strip()
    if version != GODOT_VERSION:
        raise RuntimeError(f"当前锁定 {GODOT_VERSION}，实际为 {version}；更换引擎须先验证模板。")
    config = json.loads((ROOT / "project.config.json").read_text())
    appid = config.get("appid", "")
    if not re.fullmatch(r"wx[0-9a-fA-F]{16}", appid):
        raise RuntimeError("根 project.config.json 中缺少有效小游戏 AppID。")
    if not shutil.which("curl"):
        raise RuntimeError("下载模板需要 curl。")
    print(f"Godot：{version}\nAppID：{appid}\n微信开发者工具：{'已安装' if cli.is_file() else '未找到'}", flush=True)
    if args.check:
        return
    if args.open and not cli.is_file():
        raise RuntimeError("未找到微信 CLI，安装开发者工具或设置 BUFFSOLO_WECHAT_CLI。")
    archive = template_archive()
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".wechat-stage-", dir=OUTPUT.parent) as temporary:
        stage = Path(temporary)
        with zipfile.ZipFile(archive) as bundle:
            for member in bundle.infolist():
                path = Path(member.filename)
                if path.is_absolute() or ".." in path.parts or (member.external_attr >> 16) & 0o170000 == 0o120000:
                    raise RuntimeError("模板中含不安全路径。")
            bundle.extractall(stage)
        # Remove the upstream demo and developer-specific preferences.
        for relative in ["engine/empty-tips.bin", "subpackages", "subpacks", ".godot-subpack-managed.json",
                         "project.private.config.json"]:
            path = stage / relative
            if path.is_dir():
                shutil.rmtree(path)
            elif path.exists():
                path.unlink()
        print("导入 Godot 资源…", flush=True)
        run([godot, "--headless", "--path", ROOT / "godot", "--editor", "--import"])
        print("导出游戏资源包…", flush=True)
        pack = stage / "engine" / "buffsolo.pck"
        run([godot, "--headless", "--path", ROOT / "godot", "--export-pack", "WeChat Pack", pack])
        if not pack.is_file() or pack.stat().st_size < 1000:
            raise RuntimeError("Godot 没有生成有效资源包。")
        print("检查导出包能否独立加载…", flush=True)
        run([godot, "--headless", "--path", stage, "--main-pack", pack, "--quit-after", "5"])
        (stage / "engine" / "game.js").write_text(
            "import './godot-sdk'\nimport './godot'\nGODOTSDK.startGame('/engine/godot', '/engine/buffsolo.pck')\n")
        (stage / "glx-config.js").write_text(
            "GameGlobal.__GODOT_DISABLE_WXGLX = " + ("false" if args.wxglx else "true") + ";\n")
        project = json.loads((stage / "project.config.json").read_text())
        project.update(appid=appid, projectname="BuffSolo-Godot", description="不服Solo · Godot 操作原型")
        write_json(stage / "project.config.json", project)
        game = json.loads((stage / "game.json").read_text())
        game.update(deviceOrientation="landscape", subpackages=[{"name": "engine", "root": "engine/"}])
        write_json(stage / "game.json", game)
        manifest = {"editor": version, "template": TEMPLATE, "template_sha256": TEMPLATE_SHA,
                    "template_kernel": "4.7.2-rc (upstream)", "pack_sha256": hashlib.sha256(pack.read_bytes()).hexdigest(),
                    "runtime_verified": False, "rendering": "wxglx" if args.wxglx else "webgl2"}
        write_json(stage / "buffsolo-build.json", manifest)
        shutil.copy2(ROOT / "tools" / "wechat-template.LICENSE", stage / "wechat-template.LICENSE")
        main_bytes = sum(p.stat().st_size for p in stage.rglob("*") if p.is_file() and "engine" not in p.relative_to(stage).parts)
        total_bytes = sum(p.stat().st_size for p in stage.rglob("*") if p.is_file())
        if main_bytes > 4 * 1024 * 1024 or total_bytes > 20 * 1024 * 1024:
            raise RuntimeError("当前产物超过脚本采用的主包 4 MiB / 总包 20 MiB 门槛，请先配置分包。")
        # Keep the previous successful build until a complete new build exists.
        previous = OUTPUT.with_name("wechat.previous")
        if previous.exists():
            shutil.rmtree(previous)
        if OUTPUT.exists():
            OUTPUT.rename(previous)
        try:
            stage.rename(OUTPUT)
        except OSError:
            if previous.exists():
                previous.rename(OUTPUT)
            raise
    print(f"构建完成：{OUTPUT}\n主包约 {main_bytes / 1024:.0f} KiB，总包约 {total_bytes / 1024 / 1024:.1f} MiB")
    print("下一步在微信开发者工具编译并检查运行；生成工程不代表真机验证通过。")
    if args.open:
        try:
            print(run([cli, "open", "--project", OUTPUT], timeout=45))
        except (RuntimeError, subprocess.TimeoutExpired) as error:
            print(f"工程已构建成功，但自动打开工具未完成：{error}")
            print("请在微信开发者工具 → 设置 → 安全设置中开启服务端口，再重试；也可手动导入上方目录。")


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, OSError, ValueError, subprocess.TimeoutExpired, zipfile.BadZipFile) as error:
        print(f"构建失败：{error}", file=sys.stderr)
        sys.exit(1)
