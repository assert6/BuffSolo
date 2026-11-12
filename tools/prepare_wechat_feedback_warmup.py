#!/usr/bin/env python3
"""V15: render pooled damage digits and actual hit overlays during loading."""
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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=ROOT / "build/wechat-render-v14/project")
    parser.add_argument("--output", type=Path, default=ROOT / "build/wechat-feedback-v15")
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
    if metadata.get("diagnostic_variant") != "render-v14" or metadata["pack_sha256"] != before["engine/buffsolo.bin"]:
        raise RuntimeError("Expected verified V14")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".feedback-warmup-", dir=output) as temporary:
        stage = Path(temporary)
        project = stage / "project"
        shutil.copytree(source, project, ignore=shutil.ignore_patterns(".DS_Store", "project.private.config.json"))
        paths = ["scripts/presentation/battle_view.gd", "scripts/app/training_app.gd", "scripts/app/graphics_runtime.gd"]
        run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin",
             "--script", ROOT / "tools/wechat/extract_optimization_scripts.gd", "--", stage, *paths])
        print(run(["/usr/bin/patch", "--batch", "--fuzz=0", "-p1", "-d", stage,
                   "-i", ROOT / "tools/wechat/optimization_v15.patch"]).strip(), flush=True)
        graphics = stage / "godot" / paths[2]
        graphics.write_text(replace_once(graphics.read_text(), "TRACE V14 | Render calls |", "OPT V15 | Feedback shaders ready |"))
        meter = stage / "hitch_meter.gd"
        meter.write_text((ROOT / "tools/wechat/hitch_meter_v14.gd").read_text().replace("HITCH V14:", "HITCH V15:"))
        replacements = {"res://" + path: str(stage / "godot" / path) for path in paths}
        replacements["res://diagnostics/hitch_meter_v12.gd"] = str(meter)
        write_json(stage / "replacements.json", replacements)
        pack = project / "engine/buffsolo.bin"
        entries = output / "pack-entries.json"
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin",
                   "--script", ROOT / "tools/wechat/repack_optimized.gd", "--", pack, stage / "replacements.json", entries]).strip(), flush=True)
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                   "--script", ROOT / "tools/wechat/verify_optimized_pack.gd", "--", entries]).strip(), flush=True)
        for script, extra in [
            ("tools/verify_wechat_pack.gd", ["--", "debug", "--wechat-optimized"]),
            ("godot/tests/presentation_batch_test.gd", []),
            ("godot/tests/combat_presentation_test.gd", []),
            ("godot/tests/combat_vfx_pool_test.gd", []),
            ("tools/wechat/verify_hitch_probe.gd", ["--", "--all-instances", "--gl-trace"]),
            ("tools/wechat/verify_feedback_warmup.gd", []),
        ]:
            log = run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                       "--script", ROOT / script, *extra], timeout=180)
            (output / (Path(script).stem + ".log")).write_text(log)
            if "SCRIPT ERROR" in log or "ERROR:" in log:
                raise RuntimeError("Validation reported errors: " + script)
            print(log.strip().splitlines()[-1], flush=True)
        config = json.loads((project / "project.config.json").read_text())
        config.update(appid=args.appid, projectname="BuffSolo-FEEDBACK-V15")
        write_json(project / "project.config.json", config)
        metadata.update(diagnostic_variant="feedback-v15", comparison_source=str(source), pack_sha256=hashlib.sha256(pack.read_bytes()).hexdigest(),
                        pack_bytes=pack.stat().st_size, runtime_verified=False, device_runtime_verified=False)
        write_json(project / "buffsolo-build.json", metadata)
        after = hashes(project)
        changes = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
        total = sum(p.stat().st_size for p in project.rglob("*") if p.is_file())
        if set(changes) != {"engine/buffsolo.bin", "project.config.json", "buffsolo-build.json"} or total > TOTAL_PACKAGE_LIMIT or hashes(source) != before:
            raise RuntimeError("Unexpected file changes, source mutation or package size")
        write_json(output / "manifest.json", {"source_pack_sha256": before["engine/buffsolo.bin"], "pack_sha256": metadata["pack_sha256"],
            "replaced_pack_resources": list(replacements), "changed_files": changes,
            "main_scene_unchanged": True, "gameplay_simulation_script_unchanged": True, "normal_hp_and_waves": True,
            "physics_rate_and_catch_up_limit_unchanged": True, "wasm_loader_sdk_js_unchanged": True,
            "render_settings_and_canvas_unchanged": True, "v14_gl_trace_retained": True,
            "feedback_warmup": "128 actual Label3D instances with +-0123456789; every loaded body's actual hit overlay; maximum 4 per loading frame",
            "headless_validation_passed": True, "phone_performance_verified": False, "total_bytes": total, "appid": args.appid})
        project.rename(output / "project")
    print("Playable V15 ready:", output / "project")


if __name__ == "__main__":
    main()
