#!/usr/bin/env python3
"""Build V10: isolate the synthetic million-HP bar and provide normal gameplay."""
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
    parser.add_argument("--source", type=Path, default=ROOT / "build/wechat-optimized-v10/project")
    parser.add_argument("--output", type=Path, default=ROOT / "build/wechat-health-v10")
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
    if metadata.get("diagnostic_variant") != "optimized-v10" or metadata["pack_sha256"] != before["engine/buffsolo.bin"]:
        raise RuntimeError("Expected verified playable V10")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".runtime-probe-", dir=output) as temporary:
        stage = Path(temporary)
        project = stage / "project"
        shutil.copytree(source, project, ignore=shutil.ignore_patterns(".DS_Store", "project.private.config.json"))
        scene = stage / "game.tscn"
        scene.write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://diagnostics/health_probe_v10.gd" id="1"]\n[node name="HealthProbe" type="Node"]\nscript = ExtResource("1")\n')
        additions = {"res://scenes/app/game.tscn": str(scene)}
        for name in ("health_probe_v10.gd", "health_probe_bars.gd"):
            additions["res://diagnostics/" + name] = str(ROOT / "tools/wechat" / name)
        write_json(stage / "replacements.json", {})
        write_json(stage / "additions.json", additions)
        pack = project / "engine/buffsolo.bin"
        entries = output / "pack-entries.json"
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin", "--script", ROOT / "tools/wechat/repack_first_use.gd", "--", pack, stage / "replacements.json", stage / "additions.json", entries]).strip(), flush=True)
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", pack, "--script", ROOT / "tools/wechat/verify_optimized_pack.gd", "--", entries]).strip(), flush=True)
        entry_report = json.loads(entries.read_text())
        if entry_report["changes"]:
            raise RuntimeError("Health probe must not modify the playable V10 scripts")
        verification = run([args.godot, "--headless", "--path", stage, "--main-pack", pack, "--script", ROOT / "tools/wechat/verify_health_probe.gd", "--quit-after", "1"], timeout=60)
        (output / "probe-regression.log").write_text(verification)
        print(verification.strip(), flush=True)
        smoke = run([args.godot, "--headless", "--path", stage, "--main-pack", pack, "--", "--probe-auto", "--probe-verify"], timeout=90)
        (output / "probe-validation.log").write_text(smoke)
        if "Health probe validation: PASS" not in smoke:
            raise RuntimeError("Health fixture / HP / normal-play handoff validation failed")
        config = json.loads((project / "project.config.json").read_text())
        config.update(appid=args.appid, projectname="BuffSolo-HEALTH-V10")
        write_json(project / "project.config.json", config)
        metadata.update(diagnostic_variant="health-v10", comparison_source=str(source), pack_sha256=hashlib.sha256(pack.read_bytes()).hexdigest(), pack_bytes=pack.stat().st_size, runtime_verified=False, device_runtime_verified=False)
        write_json(project / "buffsolo-build.json", metadata)
        after = hashes(project)
        changes = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
        total = sum(p.stat().st_size for p in project.rglob("*") if p.is_file())
        if set(changes) != {"engine/buffsolo.bin", "project.config.json", "buffsolo-build.json"} or total > TOTAL_PACKAGE_LIMIT or hashes(source) != before:
            raise RuntimeError("Unexpected file changes, source mutation or package size")
        write_json(output / "manifest.json", {"source_pack_sha256": before["engine/buffsolo.bin"], "probe_pack_sha256": metadata["pack_sha256"], "original_scripts_modified": [], "raw_phases": "A-E; original PveBattle class", "hero_hp": [1000000, "normal", 1000000, "normal", "normal"], "bar": ["legacy", "legacy", "cached", "cached", "cached"], "rates": [60, 60, 60, 60, 60], "normal_play_button": True, "max_physics_steps_per_frame": 8, "wasm_loader_sdk_js_unchanged": True, "headless_validation_passed": True, "phone_performance_verified": False, "total_bytes": total, "appid": args.appid})
        project.rename(output / "project")
    print("Health V10 ready:", output / "project")


if __name__ == "__main__":
    main()
