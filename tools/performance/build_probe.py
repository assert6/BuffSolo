#!/usr/bin/env python3
"""Build an isolated performance probe. Never modifies or publishes the game."""
import argparse
from functools import partial
from http.server import ThreadingHTTPServer
import json
import re
from pathlib import Path
import shutil
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from build_wechat import ROOT, run, source_ignores
from build_web import PreviewHandler

OUTPUT = ROOT / "build/performance"
SOURCE = OUTPUT / "source"
GODOT = "/Applications/Godot.app/Contents/MacOS/Godot"


def instrument(text):
    text = text.replace("extends Node\n", 'extends Node\nconst PERF = preload("res://perf/metrics.gd")\n', 1)
    # Isolated automation only: don't silently benchmark a paused game when
    # the terminal takes focus. Browser visibility is recorded separately.
    text = text.replace("func set_window_active(active: bool) -> void:\n", "func set_window_active(active: bool) -> void:\n\tactive = true # Measurement build only.\n")
    calls = {
        "step": "battle.step(delta, movement.position, movement.facing, movement_requested, _attack_held)",
        "update_battle_total": "_update_battle()",
        "events_total": "_present_events()",
        "snapshot": "var state: Dictionary = battle.snapshot()",
        "hud_sync": "hud.update_battle(state)",
        "view_sync": "battle_view.sync(state)",
        "structure_sync": "_sync_structure_life(state)",
        "aim_update": "_update_aim()",
    }
    for key, call in calls.items():
        pattern = r"(?m)^(\t+)" + re.escape(call) + r"$"
        if not re.search(pattern, text):
            raise RuntimeError("Instrumentation anchor changed: " + call)
        text = re.sub(pattern, lambda match: match[1] + f"var perf_{key}: int = Time.get_ticks_usec()\n" + match[0] + "\n" + match[1] + f'PERF.add("{key}", perf_{key})', text)
    return text


class Handler(PreviewHandler):
    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        if self.path != "/__benchmark_result" or not 0 < length < 5_000_000:
            self.send_error(400)
            return
        value = json.loads(self.rfile.read(length))
        if "render_scenarios" not in value:
            self.send_error(400)
            return
        (OUTPUT / "web-result.json").write_text(json.dumps(value, ensure_ascii=False, indent=2))
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b"ok")
        print("Saved build/performance/web-result.json", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--serve", action="store_true")
    parser.add_argument("--serve-only", action="store_true")
    parser.add_argument("--port", type=int, default=8092)
    args = parser.parse_args()
    OUTPUT.mkdir(parents=True, exist_ok=True)
    if not args.serve_only:
        if SOURCE.exists():
            shutil.rmtree(SOURCE)
        shutil.copytree(ROOT / "godot", SOURCE, ignore=source_ignores)
        perf = SOURCE / "perf"
        perf.mkdir()
        for name in ("logic_benchmark.gd", "scene_probe.gd", "metrics.gd"):
            shutil.copy2(Path(__file__).parent / name, perf / name)
        (perf / "probe.tscn").write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://perf/scene_probe.gd" id="1"]\n[node name="PerformanceProbe" type="Node"]\nscript = ExtResource("1")\n')
        project = SOURCE / "project.godot"
        project.write_text(project.read_text().replace('run/main_scene="res://scenes/app/game.tscn"', 'run/main_scene="res://perf/probe.tscn"'))
        (SOURCE / "scripts/app/build_config.gd").write_text('class_name BuildConfig\nextends RefCounted\nconst MODE = "release"\nconst DEBUG_TOOLS_ENABLED = false\nconst VERBOSE_LOGGING = false\nconst VISUAL_STYLES: Array[String] = ["fresh_adventure"]\nconst DEFAULT_VISUAL_STYLE = "fresh_adventure"\nstatic func debug_log(_message: String) -> void:\n\tpass\n')
        training = SOURCE / "scripts/app/training_app.gd"
        training.write_text(instrument(training.read_text()))
        print("Importing isolated measurement project…", flush=True)
        print(run([GODOT, "--headless", "--path", SOURCE, "--editor", "--import"], timeout=600)[-400:])
        site = OUTPUT / "web"
        site.mkdir(exist_ok=True)
        print("Exporting Web release measurement build…", flush=True)
        print(run([GODOT, "--headless", "--path", SOURCE, "--export-release", "Web", site / "index.html"], timeout=600)[-400:])
        html = site / "index.html"
        # Fixed backing size makes the A/B render comparison independent of DPR.
        text = html.read_text().replace('"canvasResizePolicy":2', '"canvasResizePolicy":0')
        text = text.replace('<canvas id="canvas">', '<canvas id="canvas" width="1280" height="720" style="width:100vw;height:100vh">')
        html.write_text(text)
    if args.serve or args.serve_only:
        print(f"Probe: http://127.0.0.1:{args.port}/", flush=True)
        with ThreadingHTTPServer(("127.0.0.1", args.port), partial(Handler, directory=str(OUTPUT / "web"))) as server:
            server.serve_forever()


if __name__ == "__main__":
    main()
