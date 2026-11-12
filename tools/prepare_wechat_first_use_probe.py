#!/usr/bin/env python3
"""Instrument the tested V6 pack for first-use versus repeated combat."""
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
    "app/training_app.gd": {"_physics_process": "Physics", "_process": "AppIdle", "_update_battle": "ViewSync", "_present_events": "Events"},
    "combat/pve_battle.gd": {"step": "Sim", "cast": "Cast", "snapshot": "Snapshot", "_step_units": "Units", "_separate_units": "Separation"},
    "presentation/battle_view.gd": {"sync": "Bodies", "handle_event": "ViewEvent", "_number": "Numbers", "_flash_body": "Flash", "_process": "ViewIdle"},
    "presentation/combat_vfx.gd": {"play": "VfxCreate", "advance": "VfxTick", "sync_hero": "VfxSync", "sync_damage": "VfxSync", "sync_mobility": "VfxSync", "_crescent": "Geometry", "_diamond": "Geometry", "_straight_ribbon": "Geometry", "_group": "Groups", "_part": "Parts"},
    "presentation/hero_view.gd": {"play_combat": "HeroEvent", "_process": "HeroAnim"},
    "presentation/kaykit_battle_unit.gd": {"play_attack": "NpcPose", "confirm_attack_impact": "NpcPose", "cancel_attack": "NpcPose"},
    "audio/game_audio.gd": {"handle_battle_event": "Audio", "play_cue": "AudioCue"},
    "ui/training_hud.gd": {"update_battle": "HUD"},
}


def instrument(text, relative):
    if "FIRST_USE_METER" in text:
        raise RuntimeError("Already instrumented")
    text, count = re.subn(r"(?m)^(extends [^\n]+)$", r'\1\nconst FIRST_USE_METER = preload("res://diagnostics/first_use_meter.gd")', text, count=1)
    if count != 1:
        raise RuntimeError("Missing extends: " + relative)
    wrappers = []
    for method, bucket in METHODS[relative].items():
        match = re.search(r"(?m)^func " + re.escape(method) + r"\(([^\n]*)\) -> ([^:\n]+):$", text)
        if not match:
            raise RuntimeError("Missing signature: " + relative + ":" + method)
        params, return_type = match.groups()
        # All selected signatures use single-line, comma-free defaults.
        arguments = ", ".join(part.split(":", 1)[0].strip() for part in params.split(",") if part.strip())
        name = "_v7_original_" + method.lstrip("_")
        text = text[:match.start()] + match.group(0).replace("func " + method + "(", "func " + name + "(", 1) + text[match.end():]
        lines = [match.group(0)]
        if relative == "presentation/combat_vfx.gd" and method in ("play", "advance", "sync_hero", "sync_damage", "sync_mobility"):
            lines += ["\tif FIRST_USE_METER.skip_vfx:", "\t\treturn"]
        if relative == "audio/game_audio.gd" and method == "handle_battle_event":
            lines += ["\tif FIRST_USE_METER.skip_audio:", "\t\treturn"]
        lines.append("\tvar v7_started: int = FIRST_USE_METER.begin()")
        call = name + "(" + arguments + ")"
        lines.append("\t" + (call if return_type == "void" else "var v7_result: " + return_type + " = " + call))
        context = ', str(event.get("kind", "")) + "/" + str(event.get("visual", ""))' if relative == "presentation/combat_vfx.gd" and method == "play" else ''
        lines.append('\tFIRST_USE_METER.end("' + bucket + '", v7_started' + context + ')')
        if return_type != "void":
            lines.append("\treturn v7_result")
        wrappers.append("\n".join(lines))
    if relative == "presentation/combat_vfx.gd":
        for anchor, bucket in [("\t\tvar created: Node3D = Node3D.new()", "new_groups"), ("\t\tvar created: MeshInstance3D = MeshInstance3D.new()", "new_parts")]:
            if text.count(anchor) != 1:
                raise RuntimeError("Changed allocation anchor")
            text = text.replace(anchor, '\t\tFIRST_USE_METER.count("' + bucket + '")\n' + anchor)
    return text + "\n\n" + "\n\n".join(wrappers) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=ROOT / "build/wechat-optimized-v6/project")
    parser.add_argument("--output", type=Path, default=ROOT / "build/wechat-first-use-v7")
    parser.add_argument("--version", choices=("v7", "v8"), default="v7")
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
    expected = "optimized-v6" if args.version == "v7" else "optimized-v8"
    if metadata.get("diagnostic_variant") != expected or metadata["pack_sha256"] != before["engine/buffsolo.bin"]:
        raise RuntimeError("Expected verified " + expected + " source pack")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".first-use-", dir=output) as temporary:
        stage = Path(temporary)
        project = stage / "project"
        shutil.copytree(source, project, ignore=shutil.ignore_patterns(".DS_Store", "project.private.config.json"))
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin", "--script", ROOT / "tools/wechat/extract_optimization_scripts.gd", "--", stage, *["scripts/" + path for path in METHODS]]).strip())
        replacements = {}
        for relative in METHODS:
            path = stage / "godot/scripts" / relative
            path.write_text(instrument(path.read_text(), relative))
            replacements["res://scripts/" + relative] = str(path)
        scene = stage / "game.tscn"
        scene.write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://diagnostics/first_use_probe.gd" id="1"]\n[node name="FirstUseProbe" type="Node"]\nscript = ExtResource("1")\n')
        probe = stage / "first_use_probe.gd"
        probe.write_text((ROOT / "tools/wechat/first_use_probe.gd").read_text().replace("V7", args.version.upper()).replace("v7", args.version))
        additions = {"res://scenes/app/game.tscn": str(scene), "res://diagnostics/first_use_probe.gd": str(probe), "res://diagnostics/first_use_meter.gd": str(ROOT / "tools/wechat/first_use_meter.gd")}
        write_json(stage / "replacements.json", replacements)
        write_json(stage / "additions.json", additions)
        pack = project / "engine/buffsolo.bin"
        entries = output / "pack-entries.json"
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin", "--script", ROOT / "tools/wechat/repack_first_use.gd", "--", pack, stage / "replacements.json", stage / "additions.json", entries]).strip())
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", pack, "--script", ROOT / "tools/wechat/verify_optimized_pack.gd", "--", entries]).strip())
        for name in ("presentation_batch_test", "combat_presentation_test"):
            log = run([args.godot, "--headless", "--path", stage, "--main-pack", pack, "--script", ROOT / "godot/tests" / (name + ".gd")], timeout=90)
            (output / (name + ".log")).write_text(log)
        smoke = run([args.godot, "--headless", "--path", stage, "--main-pack", pack, "--", "--probe-auto", "--probe-quick"], timeout=120)
        (output / "probe-validation.log").write_text(smoke)
        if "First-use probe validation: PASS" not in smoke:
            raise RuntimeError("First-use fixture/isolation validation failed")
        config = json.loads((project / "project.config.json").read_text())
        config.update(appid=args.appid, projectname="BuffSolo-FIRST-USE-" + args.version.upper())
        write_json(project / "project.config.json", config)
        metadata.update(diagnostic_variant="first-use-" + args.version, comparison_source=str(source), pack_sha256=hashlib.sha256(pack.read_bytes()).hexdigest(), pack_bytes=pack.stat().st_size, runtime_verified=False, device_runtime_verified=False)
        write_json(project / "buffsolo-build.json", metadata)
        after = hashes(project)
        changes = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
        total = sum(p.stat().st_size for p in project.rglob("*") if p.is_file())
        if set(changes) != {"engine/buffsolo.bin", "project.config.json", "buffsolo-build.json"} or total > TOTAL_PACKAGE_LIMIT or hashes(source) != before:
            raise RuntimeError("Unexpected file changes, source mutation or package size")
        write_json(output / "manifest.json", {"source_pack_sha256": before["engine/buffsolo.bin"], "probe_pack_sha256": metadata["pack_sha256"], "instrumented_scripts": list(METHODS), "wasm_loader_sdk_js_unchanged": True, "physics_rate_unchanged": True, "headless_validation_passed": True, "phone_performance_verified": False, "total_bytes": total, "appid": args.appid})
        project.rename(output / "project")
    print("First-use " + args.version.upper() + " ready:", output / "project")


if __name__ == "__main__":
    main()
