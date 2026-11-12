#!/usr/bin/env python3
"""V14: attribute existing WebGL calls inside V13's measured render interval."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import tempfile

from build_wechat import ROOT, TOTAL_PACKAGE_LIMIT, run, write_json
from prepare_wechat_diagnostics import hashes
from prepare_wechat_hitch_probe import replace_once


def patch_engine(text):
    anchor = 'Module["ctx"]=GLctx=GL.currentContext?.GLctx;return!(contextHandle&&!GLctx)'
    return replace_once(text, anchor, 'Module["ctx"]=GLctx=GL.currentContext?.GLctx;'
        'if(GLctx&&typeof GameGlobal!=="undefined"&&GameGlobal.buffsoloGLTrace){GameGlobal.buffsoloGLTrace.install(GLctx)}'
        'return!(contextHandle&&!GLctx)')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=ROOT / "build/wechat-hitch-v13/project")
    parser.add_argument("--output", type=Path, default=ROOT / "build/wechat-render-v14")
    parser.add_argument("--appid", required=True)
    parser.add_argument("--godot", default="/Applications/Godot.app/Contents/MacOS/Godot")
    args = parser.parse_args()
    source, output = args.source.resolve(), args.output.resolve()
    if source == output or source in output.parents or output in source.parents or (output / "project").exists():
        raise RuntimeError("Output must be new and independent")
    if not re.fullmatch(r"wx[0-9a-fA-F]{16}", args.appid):
        raise RuntimeError("Invalid AppID")
    before = hashes(source)
    metadata = json.loads((source / "buffsolo-build.json").read_text())
    if metadata.get("diagnostic_variant") != "hitch-v13" or metadata["pack_sha256"] != before["engine/buffsolo.bin"]:
        raise RuntimeError("Expected verified V13")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".gl-probe-", dir=output) as temporary:
        stage = Path(temporary)
        project = stage / "project"
        shutil.copytree(source, project, ignore=shutil.ignore_patterns(".DS_Store", "project.private.config.json"))
        engine = project / "engine/godot.js"
        engine.write_text(patch_engine(engine.read_text()))
        entry = project / "game.js"
        entry.write_text(replace_once(entry.read_text(), "import './weapp-adapter'", "import './weapp-adapter'\nimport './gl-trace-v14'"))
        shutil.copy2(ROOT / "tools/wechat/gl_trace_v14.js", project / "gl-trace-v14.js")
        log = run(["node", ROOT / "tools/tests/test_gl_trace_v14.cjs", project])
        (output / "gl-trace-tests.log").write_text(log)
        print(log.strip(), flush=True)
        run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin",
             "--script", ROOT / "tools/wechat/extract_optimization_scripts.gd", "--", stage, "scripts/app/graphics_runtime.gd"])
        graphics = stage / "godot/scripts/app/graphics_runtime.gd"
        text = replace_once(graphics.read_text(), "OPT V13 | Death FX pool ready |", "TRACE V14 | Render calls |")
        text = replace_once(text, "Vector2(96, 245)", "Vector2(96, 170)")
        text = replace_once(text, 'add_theme_font_size_override("font_size", 15)', 'add_theme_font_size_override("font_size", 14)')
        graphics.write_text(text)
        replacements = {"res://scripts/app/graphics_runtime.gd": str(graphics),
                        "res://diagnostics/hitch_meter_v12.gd": str(ROOT / "tools/wechat/hitch_meter_v14.gd")}
        write_json(stage / "replacements.json", replacements)
        pack = project / "engine/buffsolo.bin"
        entries = output / "pack-entries.json"
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin",
                   "--script", ROOT / "tools/wechat/repack_optimized.gd", "--", pack, stage / "replacements.json", entries]).strip(), flush=True)
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                   "--script", ROOT / "tools/wechat/verify_optimized_pack.gd", "--", entries]).strip(), flush=True)
        for script, extra in [
            ("tools/verify_wechat_pack.gd", ["--", "debug", "--wechat-optimized"]),
            ("tools/wechat/verify_hitch_probe.gd", ["--", "--all-instances", "--gl-trace"]),
        ]:
            log = run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                       "--script", ROOT / script, *extra], timeout=180)
            (output / (Path(script).stem + ".log")).write_text(log)
            if "SCRIPT ERROR" in log or "ERROR:" in log:
                raise RuntimeError("Validation reported errors: " + script)
            print(log.strip().splitlines()[-1], flush=True)
        config = json.loads((project / "project.config.json").read_text())
        config.update(appid=args.appid, projectname="BuffSolo-RENDER-V14")
        write_json(project / "project.config.json", config)
        metadata.update(diagnostic_variant="render-v14", comparison_source=str(source), pack_sha256=hashlib.sha256(pack.read_bytes()).hexdigest(),
                        pack_bytes=pack.stat().st_size, runtime_verified=False, device_runtime_verified=False)
        write_json(project / "buffsolo-build.json", metadata)
        after = hashes(project)
        changes = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
        expected = {"engine/buffsolo.bin", "engine/godot.js", "game.js", "gl-trace-v14.js", "project.config.json", "buffsolo-build.json"}
        total = sum(p.stat().st_size for p in project.rglob("*") if p.is_file())
        if set(changes) != expected or total > TOTAL_PACKAGE_LIMIT or hashes(source) != before:
            raise RuntimeError("Unexpected file changes, source mutation or package size")
        write_json(output / "manifest.json", {"source_pack_sha256": before["engine/buffsolo.bin"], "pack_sha256": metadata["pack_sha256"],
            "replaced_pack_resources": list(replacements), "changed_files": changes, "main_scene_unchanged": True,
            "gameplay_and_fx_scripts_unchanged": True, "render_settings_and_canvas_unchanged": True, "wasm_loader_sdk_unchanged": True,
            "diagnostic_only": True, "additional_gl_calls": False, "timing_clock": "Date.now; integer milliseconds; CPU wall time, not GPU time",
            "timing_overhead": "2 bridge calls per rendered frame and wrappers around selected GL methods; not a zero-overhead FPS baseline",
            "phone_bridge_verified": False, "headless_validation_passed": True, "phone_performance_verified": False, "total_bytes": total, "appid": args.appid})
        project.rename(output / "project")
    print("Render trace V14 ready:", output / "project")


if __name__ == "__main__":
    main()
