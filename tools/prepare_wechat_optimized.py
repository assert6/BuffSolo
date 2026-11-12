#!/usr/bin/env python3
"""Build a playable optimization comparison from the known slow export."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import tempfile

from build_wechat import ROOT, TOTAL_PACKAGE_LIMIT, run, write_json
from prepare_wechat_diagnostics import hashes

SCRIPTS = {
    "v5": ("scripts/app/training_app.gd", "scripts/ui/battle_skill_button.gd", "scripts/ui/hero_health_bar.gd"),
    "v6": ("scripts/combat/pve_battle.gd", "scripts/presentation/battle_view.gd"),
    "v8": ("scripts/combat/pve_battle.gd", "scripts/presentation/combat_vfx.gd"),
    "v10": ("scripts/ui/hero_health_bar.gd",),
    "v11": ("scripts/presentation/battle_view.gd", "assets/shaders/unit_health_bar.gdshader"),
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--version", choices=tuple(SCRIPTS), default="v5")
    parser.add_argument("--source", type=Path)
    parser.add_argument("--output", type=Path)
    parser.add_argument("--appid", required=True)
    parser.add_argument("--godot", default="/Applications/Godot.app/Contents/MacOS/Godot")
    args = parser.parse_args()
    version = args.version
    scripts = SCRIPTS[version]
    defaults = {"v5": "build/wechat", "v6": "build/wechat-optimized-v5/project", "v8": "build/wechat-optimized-v6/project", "v10": "build/wechat-optimized-v8/project", "v11": "build/wechat-optimized-v10/project"}
    source = (args.source or ROOT / defaults[version]).resolve()
    output = (args.output or ROOT / f"build/wechat-optimized-{version}").resolve()
    if source == output or source in output.parents or output in source.parents:
        raise RuntimeError("Output must be separate from source")
    if not re.fullmatch(r"wx[0-9a-fA-F]{16}", args.appid):
        raise RuntimeError("Invalid AppID")
    if (output / "project").exists():
        raise RuntimeError("Refusing to overwrite an existing comparison")
    before = hashes(source)
    metadata = json.loads((source / "buffsolo-build.json").read_text())
    if before["engine/buffsolo.bin"] != metadata["pack_sha256"]:
        raise RuntimeError("Source pack does not match its manifest")
    if version == "v6" and metadata.get("diagnostic_variant") != "optimized-v5":
        raise RuntimeError("V6 is a single-variable comparison against OPT V5")
    if version == "v8" and metadata.get("diagnostic_variant") != "optimized-v6":
        raise RuntimeError("V8 requires the verified playable OPT V6 baseline")
    if version == "v10" and metadata.get("diagnostic_variant") != "optimized-v8":
        raise RuntimeError("V10 requires the verified playable OPT V8 baseline")
    if version == "v11" and metadata.get("diagnostic_variant") != "optimized-v10":
        raise RuntimeError("V11 requires the verified playable OPT V10 baseline")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".opt-", dir=output) as temporary:
        stage = Path(temporary)
        project = stage / "project"
        shutil.copytree(source, project, ignore=shutil.ignore_patterns(".DS_Store", "project.private.config.json"))
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin",
                   "--script", ROOT / "tools/wechat/extract_optimization_scripts.gd", "--", stage,
                   *scripts, "scripts/app/graphics_runtime.gd"]).strip())
        # Apply just this optimization to the older exported scripts. Copying
        # current repo scripts would silently include unrelated newer changes.
        print(run(["/usr/bin/patch", "--batch", "--fuzz=0", "-p1", "-d", stage,
                   "-i", ROOT / f"tools/wechat/optimization_{version}.patch"]).strip())
        # Isolated overlay: label the playable build and count real engine steps.
        graphics = (stage / "godot/scripts/app/graphics_runtime.gd").read_text()
        if version == "v5":
            graphics = graphics.replace("var _frames: int = 0", "var _sample_physics_start: int = 0\nvar _physics_per_frame: float = 0.0\nvar _frames: int = 0")
            graphics = graphics.replace("\tprocess_mode = Node.PROCESS_MODE_ALWAYS", '\tprocess_mode = Node.PROCESS_MODE_ALWAYS\n\tGraphicsQuality.set_choice("smooth", false)\n\tShadowQuality.set_choice("off", false)')
            graphics = re.sub(r"\tstats_visible = BuildConfig[^\n]+", "\tstats_visible = true", graphics)
            graphics = graphics.replace("\t_sample_start = Time.get_ticks_usec()", "\t_sample_start = Time.get_ticks_usec()\n\t_sample_physics_start = Engine.get_physics_frames()")
            graphics = graphics.replace("\t_label.text = _stats_text(float(_frames)", "\t_physics_per_frame = float(Engine.get_physics_frames() - _sample_physics_start) / maxi(1, _frames)\n\t_label.text = _stats_text(float(_frames)")
            graphics = graphics.replace('return "FPS %s', 'return ("OPT V5 | physics/frame %.2f\\n" % _physics_per_frame) + "FPS %s')
        elif version == "v6":
            if graphics.count("OPT V5 |") != 1:
                raise RuntimeError("Missing V5 comparison label")
            graphics = graphics.replace("OPT V5 |", "OPT V6 | Minion numbers OFF |")
        elif version == "v8":
            if graphics.count("OPT V6 | Minion numbers OFF |") != 1:
                raise RuntimeError("Missing V6 comparison label")
            graphics = graphics.replace("OPT V6 | Minion numbers OFF |", "OPT V8 | Combat cache + FX pool |")
        elif version == "v10":
            if graphics.count("OPT V8 | Combat cache + FX pool |") != 1:
                raise RuntimeError("Missing V8 comparison label")
            graphics = graphics.replace("OPT V8 | Combat cache + FX pool |", "OPT V10 | Bounded health ticks |")
        else:
            if graphics.count("OPT V10 | Bounded health ticks |") != 1:
                raise RuntimeError("Missing V10 comparison label")
            graphics = graphics.replace("OPT V10 | Bounded health ticks |", "OPT V11 | Minion bars smooth |")
        graphics_path = stage / "graphics_runtime.gd"
        graphics_path.write_text(graphics)
        replacements = {"res://" + relative: str(stage / "godot" / relative) for relative in scripts}
        replacements["res://scripts/app/graphics_runtime.gd"] = str(graphics_path)
        replacements_path = stage / "replacements.json"
        write_json(replacements_path, replacements)
        entry_report = output / "pack-entries.json"
        pack = project / "engine/buffsolo.bin"
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin",
                   "--script", ROOT / "tools/wechat/repack_optimized.gd", "--", pack, replacements_path, entry_report]).strip())
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                   "--script", ROOT / "tools/wechat/verify_optimized_pack.gd", "--", entry_report]).strip())
        verification = run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                            "--script", ROOT / "tools/verify_wechat_pack.gd", "--", "debug", "--wechat-optimized"], timeout=180)
        (output / "pack-verification.log").write_text(verification)
        regression = run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                          "--script", ROOT / "godot/tests/presentation_batch_test.gd"], timeout=90)
        (output / "presentation-regression.log").write_text(regression)
        if version in ("v6", "v8", "v10", "v11"):
            combat = run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                          "--script", ROOT / "godot/tests/combat_presentation_test.gd"], timeout=90)
            (output / "combat-regression.log").write_text(combat)
        if version == "v10":
            log = run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                       "--script", ROOT / "godot/tests/health_bar_ticks_test.gd", "--quit-after", "1"], timeout=60)
            (output / "health-bar-regression.log").write_text(log)
        if version == "v8":
            for name in ("combat_vfx_pool_test", "moving_skill_cast_test", "boss_variants_test", "boss_attack_timing_test"):
                log = run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                           "--script", ROOT / "godot/tests" / (name + ".gd")], timeout=90)
                (output / (name + ".log")).write_text(log)
            replay = output / "combat-replay.json"
            log = run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                       "--script", ROOT / "tools/performance/combat_replay.gd", "--", replay], timeout=90)
            (output / "combat-replay.log").write_text(log)
            baseline = output / "baseline-replay.json"
            run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin",
                 "--script", ROOT / "tools/performance/combat_replay.gd", "--", baseline], timeout=90)
            if json.loads(replay.read_text()) != json.loads(baseline.read_text()):
                raise RuntimeError("Optimized combat diverged from V6 replay")
        config = json.loads((project / "project.config.json").read_text())
        config.update(appid=args.appid, projectname="BuffSolo-OPT-" + version.upper())
        write_json(project / "project.config.json", config)
        metadata.update(diagnostic_variant="optimized-" + version, comparison_source=str(source),
                        pack_sha256=hashlib.sha256(pack.read_bytes()).hexdigest(), pack_bytes=pack.stat().st_size,
                        runtime_verified=False, device_runtime_verified=False)
        write_json(project / "buffsolo-build.json", metadata)
        after = hashes(project)
        changed = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
        if set(changed) != {"engine/buffsolo.bin", "project.config.json", "buffsolo-build.json"}:
            raise RuntimeError(f"Unexpected differences: {changed}")
        total_bytes = sum(p.stat().st_size for p in project.rglob("*") if p.is_file())
        if total_bytes > TOTAL_PACKAGE_LIMIT or hashes(source) != before:
            raise RuntimeError("Package budget exceeded or source modified")
        write_json(output / "manifest.json", {
            "source_pack_sha256": before["engine/buffsolo.bin"], "optimized_pack_sha256": metadata["pack_sha256"],
            "changed_files": changed, "replaced_pack_scripts": list(replacements),
            "wasm_loader_sdk_js_unchanged": True, "gameplay_simulation_script_unchanged": version in ("v5", "v10", "v11"),
            "damage_calculation_unchanged": True, "physics_rate_and_catch_up_limit_unchanged": True,
            "comparison_change": {"v5": "batched presentation", "v6": "hide damage numbers sourced from melee/ranged minions; retain all hit effects and audio", "v8": "reuse per-step unit queries; typed small-wave separation; stable building projection early exit; cached geometry and prepared combat effect pools", "v10": "cache and batch health-bar ticks; merge identical pixel columns; bound geometry by bar width", "v11": "continuous health-bar fill for melee/ranged minions on both teams"}[version],
            "main_scene_unchanged": True, "pack_regression_passed": True,
            "phone_performance_verified": False, "total_bytes": total_bytes, "appid": args.appid,
        })
        project.rename(output / "project")
    print("Playable OPT " + version.upper() + " ready:", output / "project")


if __name__ == "__main__":
    main()
