#!/usr/bin/env python3
"""Add an automatic workload-isolation entry to one existing WeChat export."""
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
    parser.add_argument("--source", type=Path, default=ROOT / "build/wechat")
    parser.add_argument("--output", type=Path, default=ROOT / "build/wechat-battle-probe")
    parser.add_argument("--appid", required=True)
    parser.add_argument("--version", choices=("v3", "v4"), default="v3")
    parser.add_argument("--godot", default="/Applications/Godot.app/Contents/MacOS/Godot")
    args = parser.parse_args()
    if not re.fullmatch(r"wx[0-9a-fA-F]{16}", args.appid):
        raise RuntimeError("Invalid AppID")
    source, output = args.source.resolve(), args.output.resolve()
    if source == output or source in output.parents or output in source.parents:
        raise RuntimeError("Output must be independent of source")
    target = output / "project"
    if target.exists():
        raise RuntimeError("Refusing to overwrite existing probe")
    before = hashes(source)
    metadata = json.loads((source / "buffsolo-build.json").read_text())
    if metadata["pack_sha256"] != before["engine/buffsolo.bin"]:
        raise RuntimeError("Source pack differs from recorded build")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".probe-", dir=output) as temporary:
        stage = Path(temporary)
        project = stage / "project"
        shutil.copytree(source, project, ignore=shutil.ignore_patterns(".DS_Store", "project.private.config.json"))
        scene = stage / "game.tscn"
        scene.write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://diagnostics/battle_probe.gd" id="1"]\n[node name="BattleProbe" type="Node"]\nscript = ExtResource("1")\n')
        pack = project / "engine/buffsolo.bin"
        entry_hashes = output / "original-entry-hashes.json"
        script_name = "battle_probe_v4.gd" if args.version == "v4" else "battle_probe.gd"
        repack = [args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin",
                   "--script", ROOT / "tools/wechat/repack_battle_probe.gd", "--", pack,
                   ROOT / "tools/wechat" / script_name, scene, entry_hashes]
        if args.version == "v4":
            repack.append(ROOT / "tools/wechat/probe_meter.gd")
        print(run(repack).strip())
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                   "--script", ROOT / "tools/wechat/verify_battle_probe_pack.gd", "--", entry_hashes]).strip())
        smoke = run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                     "--", "--probe-auto", "--probe-quick"], timeout=90)
        (output / "isolation-smoke.log").write_text(smoke)
        if "Battle probe isolation smoke: PASS" not in smoke:
            raise RuntimeError("Probe isolation check did not complete")
        project_config = json.loads((project / "project.config.json").read_text())
        project_config.update(appid=args.appid, projectname="BuffSolo-BATTLE-" + args.version.upper())
        write_json(project / "project.config.json", project_config)
        metadata.update(diagnostic_variant="battle-" + args.version, comparison_source=str(source),
                        pack_sha256=hashlib.sha256(pack.read_bytes()).hexdigest(), pack_bytes=pack.stat().st_size,
                        runtime_verified=False, device_runtime_verified=False)
        write_json(project / "buffsolo-build.json", metadata)
        after = hashes(project)
        changes = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
        if set(changes) != {"engine/buffsolo.bin", "project.config.json", "buffsolo-build.json"}:
            raise RuntimeError(f"Unexpected modified files: {changes}")
        total = sum(p.stat().st_size for p in project.rglob("*") if p.is_file())
        if total > TOTAL_PACKAGE_LIMIT or hashes(source) != before:
            raise RuntimeError("Package budget exceeded or original build changed")
        write_json(output / "manifest.json", {
            "source_pack_sha256": before["engine/buffsolo.bin"], "probe_pack_sha256": metadata["pack_sha256"],
            "changed_files": changes, "wasm_loader_sdk_js_unchanged": True,
            "original_pack_entries_preserved": len(json.loads(entry_hashes.read_text())),
            "original_entry_route_replaced": "res://scenes/app/game.tscn.remap",
            "headless_isolation_smoke_passed": True, "phone_performance_verified": False,
            "probe_version": args.version,
            "total_bytes": total, "appid": args.appid,
        })
        project.rename(target)
    print(f"BATTLE {args.version.upper()} ready: {target}")


if __name__ == "__main__":
    main()
