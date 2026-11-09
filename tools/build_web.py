#!/usr/bin/env python3
"""Build a single-threaded Godot Web game and optionally serve a local preview."""
import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import threading
import webbrowser

from build_wechat import GODOT_VERSION, ROOT, VISUAL_STYLE, run, source_ignores


class PreviewHandler(SimpleHTTPRequestHandler):
    extensions_map = {
        **SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".pck": "application/octet-stream",
        ".js": "application/javascript",
    }

    def end_headers(self):
        # Local previews should always pick up the most recently exported files.
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


def serve(output, host, port, open_browser=False):
    handler = partial(PreviewHandler, directory=str(output))
    with ThreadingHTTPServer((host, port), handler) as server:
        url_host = "127.0.0.1" if host == "0.0.0.0" else host
        url = f"http://{url_host}:{server.server_port}/"
        print(f"本地预览：{url}\n按 Ctrl+C 停止预览服务。", flush=True)
        if host != "127.0.0.1":
            print("手机访问需使用电脑的局域网地址；需要安全上下文的浏览器功能请通过 HTTPS 验证。", flush=True)
        if open_browser:
            threading.Timer(0.3, webbrowser.open, args=(url,)).start()
        server.serve_forever()


def main():
    parser = argparse.ArgumentParser(description="导出不服Solo Web 静态网站（清新冒险风）")
    parser.add_argument("--mode", choices=("debug", "release"), default="debug")
    parser.add_argument("--serve", action="store_true", help="导出后启动本地预览服务")
    parser.add_argument("--open", action="store_true", help="导出后启动预览并打开浏览器")
    parser.add_argument("--host", default="127.0.0.1", help="预览监听地址，局域网可设为 0.0.0.0")
    parser.add_argument("--port", type=int, default=8080, help="预览端口，默认 8080")
    args = parser.parse_args()
    if not 1 <= args.port <= 65535:
        parser.error("端口必须在 1–65535 之间")
    godot = os.environ.get("BUFFSOLO_GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
    version = run([godot, "--version"]).strip()
    if version != GODOT_VERSION:
        raise RuntimeError(f"需要 Godot {GODOT_VERSION} 及匹配的 Web 导出模板；当前为 {version}")
    output = ROOT / "build" / ("web" if args.mode == "debug" else "web-release")
    output.parent.mkdir(parents=True, exist_ok=True)
    debug = args.mode == "debug"
    print(f"Godot：{version}\n构建模式：{args.mode}\n构建风格：清新冒险\nWeb：单线程", flush=True)
    with tempfile.TemporaryDirectory(prefix=".web-source-", dir=output.parent) as temporary:
        source = Path(temporary) / "godot"
        stage = Path(temporary) / "site"
        stage.mkdir()
        shutil.copytree(ROOT / "godot", source, ignore=source_ignores)
        (source / "scripts/app/build_config.gd").write_text(
            'class_name BuildConfig\nextends RefCounted\n\n'
            f'const MODE: String = "{args.mode}"\n'
            f'const DEBUG_TOOLS_ENABLED: bool = {str(debug).lower()}\n'
            f'const VERBOSE_LOGGING: bool = {str(debug).lower()}\n'
            f'const VISUAL_STYLES: Array[String] = ["{VISUAL_STYLE}"]\n'
            f'const DEFAULT_VISUAL_STYLE: String = "{VISUAL_STYLE}"\n\n'
            'static func debug_log(message: String) -> void:\n'
            '\tif VERBOSE_LOGGING:\n\t\tprint(message)\n'
        )
        if not debug:
            for relative in ("debug", "scripts/debug", "scenes/debug", "assets/debug"):
                path = source / relative
                if path.is_dir():
                    shutil.rmtree(path)
        print("导入资源…", flush=True)
        run([godot, "--headless", "--path", source, "--editor", "--import"], timeout=600)
        print("导出 Web 网站…", flush=True)
        run([godot, "--headless", "--path", source,
             "--export-debug" if debug else "--export-release", "Web", stage / "index.html"], timeout=600)
        for name in ("index.html", "index.js", "index.wasm", "index.pck"):
            if not (stage / name).is_file() or (stage / name).stat().st_size == 0:
                raise RuntimeError(f"导出缺少文件：{name}")
        # Keep the stock Godot loader; add a landscape entry/fallback without
        # adding external assets that would be missed by the Pages publisher.
        html_path = stage / "index.html"
        html = html_path.read_text()
        if '"experimentalVK":true' not in html:
            raise RuntimeError("Web 导出未启用手机虚拟键盘，房间号等输入框将无法可靠接收软键盘输入。")
        if html.count("</body>") != 1:
            raise RuntimeError("Web HTML 模板结构变化，无法加入横屏入口。")
        landscape = (ROOT / "tools/web/landscape.html").read_text()
        html_path.write_text(html.replace("</body>", landscape + "\n</body>"))
        print("验证资源包、构建模式与大厅/战斗入口…", flush=True)
        print(run([godot, "--headless", "--path", stage, "--main-pack", stage / "index.pck",
                   "--script", ROOT / "tools/verify_wechat_pack.gd", "--", args.mode]).strip(), flush=True)
        total = sum(p.stat().st_size for p in stage.iterdir() if p.is_file())
        (stage / "buffsolo-build.json").write_text(json.dumps({
            "editor": version, "platform": "web", "mode": args.mode,
            "visual_styles": [VISUAL_STYLE], "threads": False,
            "debug_tools_enabled": debug, "pack_checks_passed": True,
            "browser_runtime_verified": False, "total_bytes": total,
        }, ensure_ascii=False, indent=2) + "\n")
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
    print(f"完成：{output}\n文件总计约 {total / 1024 / 1024:.1f} MiB", flush=True)
    print("部署时上传此目录全部文件，保留文件名，使用 HTTPS 静态托管。", flush=True)
    if args.serve or args.open:
        serve(output, args.host, args.port, args.open)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("\n已停止预览。")
    except (RuntimeError, OSError, subprocess.TimeoutExpired) as error:
        print(f"Web 构建或预览失败：{error}", file=sys.stderr)
        sys.exit(1)
