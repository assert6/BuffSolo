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
VISUAL_STYLE = "fresh_adventure"
# These belong exclusively to the desktop dark style. Keep the originals;
# omit them before import so their generated resources cannot enter the pack.
STYLE_EXCLUSIONS = (
    "assets/characters/crimson_knight",
    "scripts/presentation/crimson_character.gd",
    "scripts/presentation/crimson_character.gd.uid",
    "scripts/presentation/dark_lane.gd",
    "scripts/presentation/dark_lane.gd.uid",
    "scripts/presentation/material_pack.gd",
    "scripts/presentation/material_pack.gd.uid",
)
RESOURCE_PROFILE = "wechat-mobile-v1"
MAIN_PACKAGE_LIMIT = 4 * 1024 * 1024
# Current AppID preview/debug preflight accepts at most 16 MiB with the
# official bigPackageSizeSupport option (8 MiB without it).
TOTAL_PACKAGE_LIMIT = 16 * 1024 * 1024


def set_import_parameter(text, key, value):
    pattern = r"(?m)^" + re.escape(key) + r"=.*$"
    if not re.search(pattern, text):
        raise RuntimeError(f"微信资源导入配置缺少参数：{key}")
    return re.sub(pattern, lambda _: f"{key}={value}", text)


def wechat_ffmpeg():
    """Find an encoder supporting both existing music formats."""
    explicit = os.environ.get("BUFFSOLO_FFMPEG")
    candidates = [explicit] if explicit else [shutil.which("ffmpeg")]
    if not explicit:
        try:
            import imageio_ffmpeg
            candidates.append(imageio_ffmpeg.get_ffmpeg_exe())
        except (ImportError, RuntimeError):
            pass
    for candidate in candidates:
        if not candidate or not Path(candidate).is_file():
            continue
        encoders = run([candidate, "-hide_banner", "-encoders"])
        if all(re.search(r"\b" + codec + r"\b", encoders)
               for codec in ("libmp3lame", "libvorbis")):
            return candidate
    raise RuntimeError("微信音乐压缩需要含 libmp3lame/libvorbis 的 FFmpeg。"
                       "请设置 BUFFSOLO_FFMPEG，或运行 python3 -m pip install imageio-ffmpeg。")


def optimize_wechat_resources(source, ffmpeg):
    """Change only the disposable WeChat source copy, before Godot imports it."""
    changed = 0
    for directory in ("assets/characters", "assets/ui", "assets/styles/fresh_adventure"):
        for path in (source / directory).rglob("*.import"):
            text = path.read_text()
            if 'importer="texture"' not in text:
                continue
            if directory == "assets/characters":
                # KayKit's low-color palettes compress much better losslessly
                # than as two fixed-rate GPU formats. Preserve UV dimensions.
                parameters = {"compress/mode": 0, "detect_3d/compress_to": 0}
            elif directory == "assets/ui":
                # Keep atlas dimensions/coordinates and alpha unchanged.
                parameters = {"compress/mode": 1, "compress/lossy_quality": 0.85,
                              "detect_3d/compress_to": 0}
                if path.name == "app_icon.png.import":
                    parameters["process/size_limit"] = 256
            else:
                # Keep normal-map compression, with a smaller mobile texture.
                if path.name == "normal.png.import":
                    parameters = {"process/size_limit": 256}
                else:
                    parameters = {"compress/mode": 1, "compress/lossy_quality": 0.85,
                                  "detect_3d/compress_to": 0, "process/size_limit": 1024}
                    if path.name == "grass004_color_1k.jpg.import":
                        parameters["process/size_limit"] = 512
            for key, value in parameters.items():
                text = set_import_parameter(text, key, value)
            path.write_text(text)
            changed += 1
    # WeChat uses the icon configured in its developer portal. Godot otherwise
    # exports the full desktop PNG in addition to its imported texture.
    project = source / "project.godot"
    project.write_text(set_import_parameter(project.read_text(), "config/icon", '""'))
    importer = source / "wechat_build" / "trim_skeleton_animations.gd"
    importer.parent.mkdir()
    shutil.copy2(ROOT / "tools/wechat/trim_skeleton_animations.gd", importer)
    for model in ("Skeleton_Minion", "Skeleton_Rogue", "Skeleton_Warrior"):
        path = source / "assets/characters/kaykit_skeletons" / f"{model}.glb.import"
        text = path.read_text()
        match = re.search(r'(?m)^import_script/path=(".*")$', text)
        if not match:
            raise RuntimeError(f"{model} 缺少有效的导入脚本配置。")
        original_script = json.loads(match.group(1))
        script_path = "res://wechat_build/trim_skeleton_animations.gd"
        if original_script:
            if not original_script.startswith("res://") or not (source / original_script[6:]).is_file():
                raise RuntimeError(f"{model} 的原导入脚本不存在：{original_script}")
            # Inherit the original hook so its source-file/import context is
            # preserved. Apply WeChat trimming only after its geometry changes.
            wrapper = importer.with_name(f"{model}_post_import.gd")
            wrapper.write_text(
                '@tool\n'
                f'extends {json.dumps(original_script, ensure_ascii=False)}\n'
                'const WeChatAnimations = preload("res://wechat_build/trim_skeleton_animations.gd")\n\n'
                'func _post_import(scene: Node) -> Object:\n'
                '\tvar imported: Object = super._post_import(scene)\n'
                '\tif not imported is Node:\n'
                '\t\tpush_error("原模型导入脚本未返回有效场景，无法执行微信动画裁剪。")\n'
                '\t\treturn null\n'
                '\treturn WeChatAnimations.trim(imported as Node)\n')
            script_path = f"res://wechat_build/{wrapper.name}"
        path.write_text(set_import_parameter(text, "import_script/path", json.dumps(script_path)))
    for filename, codec in (("lobby.mp3", "libmp3lame"), ("battle.ogg", "libvorbis")):
        path = source / "assets/audio/music" / filename
        compressed = path.with_name("wechat-" + filename)
        # Keep the complete tracks, stereo layout, file names and Godot import
        # settings. Transient WAV effects and the original recordings stay intact.
        run([ffmpeg, "-hide_banner", "-loglevel", "error", "-nostdin", "-y",
             "-i", path, "-map", "0:a:0", "-vn", "-sn", "-dn", "-map_metadata", "-1",
             "-c:a", codec, "-b:a", "64k", "-ar", "32000", "-ac", "2", compressed])
        compressed.replace(path)
    return changed


def source_ignores(directory, names):
    relative = Path(directory).relative_to(ROOT / "godot")
    ignored = {name for name in names if name in (".godot", ".DS_Store")}
    for name in names:
        path = (relative / name).as_posix()
        if path == "tests" or path in STYLE_EXCLUSIONS:
            ignored.add(name)
        if relative.as_posix() == "assets/styles" and name != VISUAL_STYLE:
            ignored.add(name)
    return ignored


def run(command, timeout=180):
    result = subprocess.run([str(x) for x in command], stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True, timeout=timeout)
    clean = re.sub(r"\x1b\[[0-9;]*m", "", result.stdout)
    if result.returncode or re.search(r"(?:SCRIPT ERROR|ERROR):|(?m:^\s*\[error\])", clean):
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
    parser.add_argument("--mode", choices=("debug", "release"), default="debug",
                        help="构建模式，默认 debug；release 关闭游戏调试入口")
    parser.add_argument("--check", action="store_true", help="仅检查本机依赖")
    parser.add_argument("--wxglx", action="store_true", help="启用模板的 WXGLX；默认标准 WebGL2")
    args = parser.parse_args()
    output = OUTPUT if args.mode == "debug" else OUTPUT.with_name("wechat-release")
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
    ffmpeg = wechat_ffmpeg()
    print(f"Godot：{version}\nAppID：{appid}\n构建模式：{args.mode}\n微信开发者工具：{'已安装' if cli.is_file() else '未找到'}\n音乐编码器：{ffmpeg}", flush=True)
    if args.check:
        return
    if args.open and not cli.is_file():
        raise RuntimeError("未找到微信 CLI，安装开发者工具或设置 BUFFSOLO_WECHAT_CLI。")
    archive = template_archive()
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".wechat-stage-", dir=OUTPUT.parent) as temporary, \
            tempfile.TemporaryDirectory(prefix=".wechat-source-", dir=OUTPUT.parent) as source_directory:
        stage = Path(temporary)
        # Export an isolated project so release builds never change editor defaults.
        source = Path(source_directory) / "godot"
        print("构建风格：清新冒险（其他风格保留在仓库，不导入、不打包）", flush=True)
        shutil.copytree(ROOT / "godot", source, ignore=source_ignores)
        texture_count = optimize_wechat_resources(source, ffmpeg)
        print(f"微信资源优化：{texture_count} 张纹理、骷髅动画和两首背景音乐（仅修改构建副本）", flush=True)
        project_file = source / "project.godot"
        project_file.write_text(project_file.read_text().replace(
            "[application]", "[application]\n\nconfig/wechat_minigame=true", 1))
        # The shared editor preset includes the dark material manifest. Only
        # the isolated WeChat preset should omit that editor-only include.
        preset = source / "export_presets.cfg"
        preset.write_text(preset.read_text().replace(
            ",assets/styles/dark_epic/material_test/material_pack.json", "").replace(
            'exclude_filter="', 'exclude_filter="wechat_build/*,tools/import/*,'))
        build_config = source / "scripts/app/build_config.gd"
        build_config.write_text(
            'class_name BuildConfig\nextends RefCounted\n\n'
            f'const MODE: String = "{args.mode}"\n'
            f'const DEBUG_TOOLS_ENABLED: bool = {str(args.mode == "debug").lower()}\n'
            f'const VERBOSE_LOGGING: bool = {str(args.mode == "debug").lower()}\n'
            f'const VISUAL_STYLES: Array[String] = ["{VISUAL_STYLE}"]\n'
            f'const DEFAULT_VISUAL_STYLE: String = "{VISUAL_STYLE}"\n\n'
            'static func debug_log(message: String) -> void:\n'
            '\tif VERBOSE_LOGGING:\n\t\tprint(message)\n')
        if args.mode == "release":
            # Reserved locations for standalone debug assets/scenes/scripts.
            # Shared gameplay scripts remain in the pack with guarded debug entries.
            for relative in ("debug", "scripts/debug", "scenes/debug", "assets/debug"):
                path = source / relative
                if path.is_dir():
                    shutil.rmtree(path)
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
        run([godot, "--headless", "--path", source, "--editor", "--import"])
        print("导出游戏资源包…", flush=True)
        pack = stage / "engine" / "buffsolo.pck"
        run([godot, "--headless", "--path", source, "--export-pack", "WeChat Pack", pack])
        if not pack.is_file() or pack.stat().st_size < 1000:
            raise RuntimeError("Godot 没有生成有效资源包。")
        # WeChat denies runtime reads of .pck files. Keep Godot's PCK contents,
        # but ship with the .bin extension used by the upstream exporter.
        pack = pack.rename(pack.with_suffix(".bin"))
        print("检查导出包能否独立加载…", flush=True)
        run([godot, "--headless", "--path", stage, "--main-pack", pack, "--quit-after", "5"])
        print("检查构建模式、清新冒险资源与调试入口…", flush=True)
        print(run([godot, "--headless", "--path", stage, "--main-pack", pack,
                   "--script", ROOT / "tools/verify_wechat_pack.gd", "--", args.mode, "--wechat-optimized"]).strip())
        (stage / "engine" / "game.js").write_text(
            "import './godot-sdk'\nimport './godot'\nGODOTSDK.startGame('/engine/godot', '/engine/buffsolo.bin')\n")
        (stage / "glx-config.js").write_text(
            "GameGlobal.__GODOT_DISABLE_WXGLX = " + ("false" if args.wxglx else "true") + ";\n")
        project = json.loads((stage / "project.config.json").read_text())
        project.update(appid=appid, projectname=f"BuffSolo-Godot-{args.mode}", description="不服Solo · Godot 操作原型")
        project.setdefault("setting", {})["bigPackageSizeSupport"] = True
        write_json(stage / "project.config.json", project)
        game = json.loads((stage / "game.json").read_text())
        game.update(deviceOrientation="landscape", subpackages=[{"name": "engine", "root": "engine/"}])
        write_json(stage / "game.json", game)
        manifest = {"editor": version, "template": TEMPLATE, "template_sha256": TEMPLATE_SHA,
                    "mode": args.mode, "debug_tools_enabled": args.mode == "debug",
                    "visual_styles": [VISUAL_STYLE], "default_visual_style": VISUAL_STYLE,
                    "style_checks_passed": True, "pack_bytes": pack.stat().st_size,
                    "verbose_logging": args.mode == "debug", "mode_checks_passed": True,
                    "template_kernel": "4.7.2-rc (upstream)", "pack_sha256": hashlib.sha256(pack.read_bytes()).hexdigest(),
                    "runtime_verified": False, "rendering": "wxglx" if args.wxglx else "webgl2"}
        manifest.update(resource_profile=RESOURCE_PROFILE, optimized_textures=texture_count,
                        graphics_profile="mobile-quality-v1", default_graphics_quality="smooth",
                        graphics_checks_passed=True,
                        big_package_size_support=True, device_runtime_verified=False,
                        package_budget_bytes=TOTAL_PACKAGE_LIMIT,
                        music_bitrate_kbps=64, music_sample_rate_hz=32000)
        write_json(stage / "buffsolo-build.json", manifest)
        shutil.copy2(ROOT / "tools" / "wechat-template.LICENSE", stage / "wechat-template.LICENSE")
        main_bytes = sum(p.stat().st_size for p in stage.rglob("*") if p.is_file() and "engine" not in p.relative_to(stage).parts)
        total_bytes = sum(p.stat().st_size for p in stage.rglob("*") if p.is_file())
        if main_bytes > MAIN_PACKAGE_LIMIT or total_bytes > TOTAL_PACKAGE_LIMIT:
            raise RuntimeError(f"当前主包 {main_bytes / 1024 / 1024:.2f} MiB / 总包 {total_bytes / 1024 / 1024:.2f} MiB，超过脚本采用的主包 4 MiB / 总包 16 MiB 门槛，请优化资源。")
        # Keep the previous successful build until a complete new build exists.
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
    print(f"构建完成：{output}\n主包约 {main_bytes / 1024:.0f} KiB，总包约 {total_bytes / 1024 / 1024:.1f} MiB")
    print("下一步在微信开发者工具编译并检查运行；生成工程不代表真机验证通过。")
    print("已启用微信预览/真机调试大包选项；其服务端限制仍以开发者工具实际返回为准。")
    if args.open:
        try:
            # Atomic directory replacement leaves the IDE's old file watcher
            # and config cache attached to the previous build. Reopen only this
            # project and clear compilation output, preserving saved game data.
            subprocess.run([str(cli), "close", "--project", str(output)],
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=45)
            print(run([cli, "cache", "--clean", "compile", "--project", output], timeout=45))
            print(run([cli, "open", "--project", output], timeout=45))
        except (RuntimeError, subprocess.TimeoutExpired) as error:
            print(f"工程已构建成功，但自动打开工具未完成：{error}")
            print("请在微信开发者工具 → 设置 → 安全设置中开启服务端口，再重试；也可手动导入上方目录。")


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, OSError, ValueError, subprocess.TimeoutExpired, zipfile.BadZipFile) as error:
        print(f"构建失败：{error}", file=sys.stderr)
        sys.exit(1)
