#!/usr/bin/env python3
"""V12: normal gameplay, visible loading-time FX warm-up, bounded hitch capture."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import tempfile

from build_wechat import ROOT, TOTAL_PACKAGE_LIMIT, run, write_json
from prepare_wechat_diagnostics import hashes

METHODS = {
    "app/training_app.gd": {"_physics_process": "PHYSICS", "_process": "IDLE", "_update_battle": "SYNC", "_present_events": "EVENTS", "_cast_skill": "INPUT"},
    "presentation/battle_view.gd": {"_body": "BODY"},
    "presentation/combat_vfx.gd": {"play": "VFX", "advance": "VFX_TICK"},
    "audio/game_audio.gd": {"handle_battle_event": "AUDIO"},
}
METER = 'const HITCH = preload("res://diagnostics/hitch_meter_v12.gd")'


def replace_once(text, old, new):
    if text.count(old) != 1:
        raise RuntimeError("Changed instrumentation anchor: " + old)
    return text.replace(old, new)


def instrument(text, relative):
    text, count = re.subn(r"(?m)^(extends [^\n]+)$", lambda m: m[0] + "\n" + METER, text, count=1)
    if count != 1:
        raise RuntimeError("Missing script base")
    wrappers = []
    for method, bucket in METHODS[relative].items():
        match = re.search(r"(?m)^func " + re.escape(method) + r"\(([^\n]*)\) -> ([^:\n]+):$", text)
        if not match:
            raise RuntimeError("Missing method: " + relative + ":" + method)
        params, return_type = match.groups()
        arguments = ", ".join(part.split(":", 1)[0].strip() for part in params.split(",") if part.strip())
        name = "_v12_original_" + method.lstrip("_")
        text = text[:match.start()] + match[0].replace("func " + method + "(", "func " + name + "(", 1) + text[match.end():]
        call = name + "(" + arguments + ")"
        lines = [match[0], "\tvar started: int = HITCH.begin()",
                 "\t" + (call if return_type == "void" else "var result: " + return_type + " = " + call),
                 "\tHITCH.end(HITCH." + bucket + ", started)"]
        if return_type != "void":
            lines.append("\treturn result")
        wrappers.append("\n".join(lines))
    if relative == "app/training_app.gd":
        text = replace_once(text, "\tget_tree().paused = paused", "\tget_tree().paused = paused\n\tHITCH.set_active(not paused)")
        text = replace_once(text, "func _exit_tree() -> void:", "func _exit_tree() -> void:\n\tHITCH.set_active(false)")
        text = replace_once(text, "\tfor event: Dictionary in battle.consume_events():", "\tfor event: Dictionary in battle.consume_events():\n\t\tHITCH.event_seen(event)")
    if relative == "presentation/combat_vfx.gd":
        text = replace_once(text, "\t\tvar created: MeshInstance3D = MeshInstance3D.new()", "\t\tHITCH.part_created()\n\t\tvar created: MeshInstance3D = MeshInstance3D.new()")
    return text + "\n\n" + "\n\n".join(wrappers) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=ROOT / "build/wechat-optimized-v11/project")
    parser.add_argument("--output", type=Path, default=ROOT / "build/wechat-hitch-v12")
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
    if metadata.get("diagnostic_variant") != "optimized-v11" or metadata["pack_sha256"] != before["engine/buffsolo.bin"]:
        raise RuntimeError("Expected verified playable V11")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".hitch-", dir=output) as temporary:
        stage = Path(temporary)
        project = stage / "project"
        shutil.copytree(source, project, ignore=shutil.ignore_patterns(".DS_Store", "project.private.config.json"))
        run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin",
             "--script", ROOT / "tools/wechat/extract_optimization_scripts.gd", "--", stage,
             *["scripts/" + path for path in METHODS], "scripts/app/graphics_runtime.gd"])
        print(run(["/usr/bin/patch", "--batch", "--fuzz=0", "-p1", "-d", stage,
                   "-i", ROOT / "tools/wechat/optimization_v12.patch"]).strip(), flush=True)
        replacements = {}
        for relative in METHODS:
            path = stage / "godot/scripts" / relative
            path.write_text(instrument(path.read_text(), relative))
            replacements["res://scripts/" + relative] = str(path)
        graphics = stage / "godot/scripts/app/graphics_runtime.gd"
        text = replace_once(graphics.read_text(), "extends Node", "extends Node\n" + METER)
        text = replace_once(text, "OPT V11 | Minion bars smooth |", "OPT V12 | FX render warmup |")
        text = replace_once(text, "func _ready() -> void:", "func _ready() -> void:\n\tadd_child(HITCH.new())")
        text = re.sub(r"(?m)^(\t_label.text = _stats_text\([^\n]+)$", r"\1 + HITCH.overlay()", text)
        graphics.write_text(text)
        replacements["res://scripts/app/graphics_runtime.gd"] = str(graphics)
        write_json(stage / "replacements.json", replacements)
        write_json(stage / "additions.json", {"res://diagnostics/hitch_meter_v12.gd": str(ROOT / "tools/wechat/hitch_meter_v12.gd")})
        pack = project / "engine/buffsolo.bin"
        entries = output / "pack-entries.json"
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin",
                   "--script", ROOT / "tools/wechat/repack_optimized.gd", "--", pack, stage / "replacements.json", entries, stage / "additions.json"]).strip(), flush=True)
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                   "--script", ROOT / "tools/wechat/verify_optimized_pack.gd", "--", entries]).strip(), flush=True)
        for script, extra in [
            ("tools/verify_wechat_pack.gd", ["--", "debug", "--wechat-optimized"]),
            ("godot/tests/presentation_batch_test.gd", []),
            ("godot/tests/combat_presentation_test.gd", []),
            ("godot/tests/combat_vfx_pool_test.gd", []),
            ("tools/wechat/verify_hitch_probe.gd", []),
        ]:
            log = run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                       "--script", ROOT / script, *extra], timeout=180)
            (output / (Path(script).stem + ".log")).write_text(log)
            if "SCRIPT ERROR" in log or "ERROR:" in log:
                raise RuntimeError("Validation reported errors: " + script)
            print(log.strip().splitlines()[-1], flush=True)
        config = json.loads((project / "project.config.json").read_text())
        config.update(appid=args.appid, projectname="BuffSolo-HITCH-V12")
        write_json(project / "project.config.json", config)
        metadata.update(diagnostic_variant="hitch-v12", comparison_source=str(source), pack_sha256=hashlib.sha256(pack.read_bytes()).hexdigest(),
                        pack_bytes=pack.stat().st_size, runtime_verified=False, device_runtime_verified=False)
        write_json(project / "buffsolo-build.json", metadata)
        after = hashes(project)
        changes = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
        total = sum(p.stat().st_size for p in project.rglob("*") if p.is_file())
        if set(changes) != {"engine/buffsolo.bin", "project.config.json", "buffsolo-build.json"} or total > TOTAL_PACKAGE_LIMIT or hashes(source) != before:
            raise RuntimeError("Unexpected file changes, source mutation or package size")
        write_json(output / "manifest.json", {"source_pack_sha256": before["engine/buffsolo.bin"], "pack_sha256": metadata["pack_sha256"],
            "instrumented_scripts": list(METHODS), "main_scene_unchanged": True, "gameplay_simulation_script_unchanged": True,
            "normal_hp_and_waves": True, "physics_rate_and_catch_up_limit_unchanged": True, "wasm_loader_sdk_js_unchanged": True,
            "fx_warmup": "one rendered representative per prepared pool plus rage aura behind loading cover",
            "hitch_threshold_ms": 150, "ring_capacity": 12, "timings": "inclusive CPU; post-draw wall intervals; submit is not GPU time",
            "headless_validation_passed": True, "phone_performance_verified": False, "total_bytes": total, "appid": args.appid})
        project.rename(output / "project")
    print("Playable V12 ready:", output / "project")


if __name__ == "__main__":
    main()
