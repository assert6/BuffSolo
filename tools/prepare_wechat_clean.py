#!/usr/bin/env python3
"""Create a quiet playable copy of the phone-verified V15, removing diagnostics."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import tempfile

from build_wechat import ROOT, TOTAL_PACKAGE_LIMIT, run, write_json
from prepare_wechat_diagnostics import hashes
from prepare_wechat_hitch_probe import METHODS, METER, replace_once

VERIFIED_V15_SHA256 = "23a8fa051a8149405b88ee42755840746459d2591551441a0ea114b5a4cc1b77"


def remove_instrumentation(text, relative):
    text = replace_once(text, METER + "\n", "")
    for method, bucket in METHODS[relative].items():
        match = re.search(r"(?m)^func " + re.escape(method) + r"\(([^\n]*)\) -> ([^:\n]+):$", text)
        if not match:
            raise RuntimeError("Missing wrapper: " + relative + ":" + method)
        params, return_type = match.groups()
        arguments = ", ".join(part.split(":", 1)[0].strip() for part in params.split(",") if part.strip())
        original = "_v12_original_" + method.lstrip("_")
        call = original + "(" + arguments + ")"
        lines = [match[0], "\tvar started: int = HITCH.begin()",
                 "\t" + (call if return_type == "void" else "var result: " + return_type + " = " + call),
                 "\tHITCH.end(HITCH." + bucket + ", started)"]
        if return_type != "void":
            lines.append("\treturn result")
        text = replace_once(text, "\n".join(lines) + "\n", "")
        text = replace_once(text, "func " + original + "(", "func " + method + "(")
    if relative == "app/training_app.gd":
        for line in ["\tHITCH.set_active(not paused)\n", "\tHITCH.set_active(false)\n", "\t\tHITCH.event_seen(event)\n"]:
            text = replace_once(text, line, "")
    if relative == "presentation/combat_vfx.gd":
        text = replace_once(text, '\t\tHITCH.part_created(str(effect.get("pool_key", "unpooled")))\n', "")
    if "HITCH" in text or "_v12_original_" in text:
        raise RuntimeError("Instrumentation remains: " + relative)
    return text.rstrip() + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=ROOT / "build/wechat-feedback-v15/project")
    parser.add_argument("--output", type=Path, default=ROOT / "build/wechat-clean-v15")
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
    if metadata.get("diagnostic_variant") != "feedback-v15" or before["engine/buffsolo.bin"] != VERIFIED_V15_SHA256:
        raise RuntimeError("Expected phone-verified V15")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".quiet-v15-", dir=output) as temporary:
        stage = Path(temporary)
        project = stage / "project"
        shutil.copytree(source, project, ignore=shutil.ignore_patterns(".DS_Store", "project.private.config.json"))
        paths = ["scripts/" + path for path in METHODS] + ["scripts/app/build_config.gd", "scripts/ui/graphics_settings.gd", "scripts/ui/battle_loading.gd"]
        run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin",
             "--script", ROOT / "tools/wechat/extract_optimization_scripts.gd", "--", stage, *paths])
        for relative in METHODS:
            path = stage / "godot/scripts" / relative
            path.write_text(remove_instrumentation(path.read_text(), relative))
        config_script = stage / "godot/scripts/app/build_config.gd"
        config_script.write_text(replace_once(config_script.read_text(), "const VERBOSE_LOGGING: bool = true", "const VERBOSE_LOGGING: bool = false"))
        graphics_settings = stage / "godot/scripts/ui/graphics_settings.gd"
        text = graphics_settings.read_text()
        block = re.search(r"(?ms)^\tif BuildConfig.DEBUG_TOOLS_ENABLED:\n.*?^\t\tadd_child\(stats\)\n", text)
        if not block or "RenderStatsToggle" not in block[0]:
            raise RuntimeError("Changed render stats toggle")
        graphics_settings.write_text(text[:block.start()] + text[block.end():])
        loading = stage / "godot/scripts/ui/battle_loading.gd"
        loading.write_text(replace_once(loading.read_text(), "\tprocess_mode = Node.PROCESS_MODE_ALWAYS\n",
            "\tprocess_mode = Node.PROCESS_MODE_ALWAYS\n\t# Keep paused loading advancing without any diagnostic sampler.\n\tset_process(true)\n"))
        replacements = {"res://" + path: str(stage / "godot" / path) for path in paths}
        replacements["res://scripts/app/graphics_runtime.gd"] = str(ROOT / "tools/wechat/graphics_runtime_clean.gd")
        write_json(stage / "replacements.json", replacements)
        write_json(stage / "additions.json", {})
        removed = ["res://diagnostics/hitch_meter_v12.gd"]
        write_json(stage / "removals.json", removed)
        pack = project / "engine/buffsolo.bin"
        entries = output / "pack-entries.json"
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", source / "engine/buffsolo.bin",
                   "--script", ROOT / "tools/wechat/repack_optimized.gd", "--", pack, stage / "replacements.json", entries,
                   stage / "additions.json", stage / "removals.json"]).strip(), flush=True)
        print(run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                   "--script", ROOT / "tools/wechat/verify_optimized_pack.gd", "--", entries]).strip(), flush=True)
        engine = project / "engine/godot.js"
        text = replace_once(engine.read_text(), 'if(GLctx&&typeof GameGlobal!=="undefined"&&GameGlobal.buffsoloGLTrace){GameGlobal.buffsoloGLTrace.install(GLctx)}', "")
        text = replace_once(text, "var out=console.log.bind(console);", "var out=function(){};")
        engine.write_text(text)
        entry = project / "game.js"
        entry.write_text(replace_once(entry.read_text(), "import './gl-trace-v14'\n", ""))
        (project / "gl-trace-v14.js").unlink()
        # No global console override: engine stderr and genuine errors remain.
        run(["node", "--check", engine])
        for script, extra in [
            ("tools/verify_wechat_pack.gd", ["--", "debug", "--quiet", "--wechat-optimized"]),
            ("godot/tests/presentation_batch_test.gd", []),
            ("godot/tests/combat_presentation_test.gd", []),
            ("godot/tests/combat_vfx_pool_test.gd", []),
            ("tools/wechat/verify_feedback_warmup.gd", []),
        ]:
            log = run([args.godot, "--headless", "--path", stage, "--main-pack", pack,
                       "--script", ROOT / script, *extra], timeout=180)
            (output / (Path(script).stem + ".log")).write_text(log)
            if "SCRIPT ERROR" in log or "ERROR:" in log:
                raise RuntimeError("Validation reported errors: " + script)
            print(log.strip().splitlines()[-1], flush=True)
        config = json.loads((project / "project.config.json").read_text())
        config.update(appid=args.appid, projectname="BuffSolo-V15-CLEAN")
        write_json(project / "project.config.json", config)
        metadata.update(diagnostic_variant="clean-v15", comparison_source=str(source), pack_sha256=hashlib.sha256(pack.read_bytes()).hexdigest(),
                        pack_bytes=pack.stat().st_size, verbose_logging=False, diagnostics_enabled=False, runtime_verified=False, device_runtime_verified=False)
        write_json(project / "buffsolo-build.json", metadata)
        after = hashes(project)
        changes = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
        expected = {"engine/buffsolo.bin", "engine/godot.js", "game.js", "gl-trace-v14.js", "project.config.json", "buffsolo-build.json"}
        total = sum(p.stat().st_size for p in project.rglob("*") if p.is_file())
        if set(changes) != expected or total > TOTAL_PACKAGE_LIMIT or hashes(source) != before:
            raise RuntimeError("Unexpected file changes, source mutation or package size")
        write_json(output / "manifest.json", {"source_pack_sha256": before["engine/buffsolo.bin"], "pack_sha256": metadata["pack_sha256"],
            "replaced_pack_resources": list(replacements), "removed_pack_resources": removed, "changed_files": changes,
            "main_scene_unchanged": True, "battle_simulation_unchanged": True, "v15_warmup_preserved": True,
            "wasm_loader_sdk_unchanged": True, "render_settings_and_canvas_unchanged": True,
            "performance_overlay_removed": True, "cpu_wrappers_removed": True, "gl_trace_removed": True,
            "loading_progress_independent_of_diagnostics": True,
            "ordinary_engine_stdout_disabled": True, "errors_retained": True, "debug_gameplay_controls_preserved": True,
            "headless_validation_passed": True, "phone_performance_verified": False, "total_bytes": total, "appid": args.appid})
        project.rename(output / "project")
    print("Clean V15 ready:", output / "project")


if __name__ == "__main__":
    main()
