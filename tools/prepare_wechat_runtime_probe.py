#!/usr/bin/env python3
"""Build V9: raw playable V8, controlled tick rates, isolated CPU profiling."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import tempfile

from build_wechat import ROOT, TOTAL_PACKAGE_LIMIT, run, write_json
from prepare_wechat_diagnostics import hashes


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=ROOT / "build/wechat-optimized-v8/project")
    parser.add_argument("--output", type=Path, default=ROOT / "build/wechat-runtime-v9")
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
    if metadata.get("diagnostic_variant") != "optimized-v8" or metadata["pack_sha256"] != before["engine/buffsolo.bin"]:
        raise RuntimeError("Expected verified playable V8, without V7/V8 profiler wrappers")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".runtime-probe-", dir=output) as temporary:
        stage = Path(temporary)
        project = stage / "project"
        shutil.copytree(source, project, ignore=shutil.ignore_patterns(".DS_Store", "project.private.config.json"))
        scene = stage / "game.tscn"
        scene.write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://diagnostics/runtime_probe_v9.gd" id="1"]\n[node name="RuntimeProbe" type="Node"]\nscript = ExtResource("1")\n')
        additions = {"res://scenes/app/game.tscn": str(scene)}
        for name in ("runtime_probe_v9.gd", "runtime_profile_battle.gd"):
            additions["res://diagnostics/" + name] = str(ROOT / "tools/wechat" / name)
        write_json(stage / "replacements.json", {})
        write_json(stage / "additions.json", additions)
        pack = project / "engine/buffsolo.bin"
        entries = output / "pack-entries.json"
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin", "--script", ROOT / "tools/wechat/repack_first_use.gd", "--", pack, stage / "replacements.json", stage / "additions.json", entries]).strip(), flush=True)
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", pack, "--script", ROOT / "tools/wechat/verify_optimized_pack.gd", "--", entries]).strip(), flush=True)
        entry_report = json.loads(entries.read_text())
        if entry_report["changes"]:
            raise RuntimeError("Raw probe must not modify any original gameplay scripts")
        verification = run([args.godot, "--headless", "--path", stage, "--main-pack", pack, "--script", ROOT / "tools/wechat/verify_runtime_probe.gd", "--quit-after", "1"], timeout=60)
        (output / "probe-regression.log").write_text(verification)
        print(verification.strip(), flush=True)
        smoke = run([args.godot, "--headless", "--path", stage, "--main-pack", pack, "--", "--probe-auto", "--probe-quick"], timeout=90)
        (output / "probe-validation.log").write_text(smoke)
        if "Runtime probe validation: PASS" not in smoke:
            raise RuntimeError("Runtime fixture / tick-rate / timer isolation failed")
        config = json.loads((project / "project.config.json").read_text())
        config.update(appid=args.appid, projectname="BuffSolo-RUNTIME-V9")
        write_json(project / "project.config.json", config)
        metadata.update(diagnostic_variant="runtime-v9", comparison_source=str(source), pack_sha256=hashlib.sha256(pack.read_bytes()).hexdigest(), pack_bytes=pack.stat().st_size, runtime_verified=False, device_runtime_verified=False)
        write_json(project / "buffsolo-build.json", metadata)
        after = hashes(project)
        changes = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
        total = sum(p.stat().st_size for p in project.rglob("*") if p.is_file())
        if set(changes) != {"engine/buffsolo.bin", "project.config.json", "buffsolo-build.json"} or total > TOTAL_PACKAGE_LIMIT or hashes(source) != before:
            raise RuntimeError("Unexpected file changes, source mutation or package size")
        write_json(output / "manifest.json", {"source_pack_sha256": before["engine/buffsolo.bin"], "probe_pack_sha256": metadata["pack_sha256"], "original_scripts_modified": [], "raw_phases": "A-E; original PveBattle class", "profile_phase": "F only; inherited simulation wrappers", "rates": [60, 60, 30, 30, 60, 60], "max_physics_steps_per_frame": 8, "wasm_loader_sdk_js_unchanged": True, "headless_validation_passed": True, "phone_performance_verified": False, "total_bytes": total, "appid": args.appid})
        project.rename(output / "project")
    print("Runtime V9 ready:", output / "project")


if __name__ == "__main__":
    main()
