#!/usr/bin/env python3
"""Create isolated WeChat comparisons from one existing game/engine build."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import tempfile

from build_wechat import ROOT, MAIN_PACKAGE_LIMIT, TOTAL_PACKAGE_LIMIT, run, write_json

VARIANTS = ("baseline", "resize-fixed", "canvas-1280", "empty-baseline", "empty-fixed")
SCREEN_END = ";var GodotInputGamepads="


def patch_engine(text, variant):
    start = text.index("var GodotDisplayScreen=")
    end = text.index(SCREEN_END, start)
    screen = text[start:end]
    needle = "if(canvas.style.width!==csw"
    if screen.count(needle) != 1:
        raise RuntimeError("Template resize implementation changed; inspect it before patching")
    if variant in ("resize-fixed", "empty-fixed", "canvas-1280"):
        clamp = ""
        if variant == "canvas-1280":
            clamp = "const cap=Math.min(1,1280/Math.max(width,height),720/Math.min(width,height));width*=cap;height*=cap;"
        # Preserve the CSS rect above this point; touch conversion uses canvas/rect.
        screen = screen.replace(needle, clamp + "width=Math.max(1,Math.floor(width));height=Math.max(1,Math.floor(height));" + needle)
    # Same counters in every variant, including the uncorrected baseline.
    observer = (';{const original=GodotDisplayScreen.updateSize;'
                'GodotDisplayScreen.updateSize=function(){'
                'const d=GameGlobal.buffsoloDiagnostic;'
                'if(d)d.sizeChecks++;const result=original.call(this);'
                'if(d&&result)d.resizeRequests++;return result}}')
    return text[:start] + screen + observer + text[end:]


def patch_loader(text):
    needle = "this.onScreenCanvas.width = width * this.dpr;"
    if text.count(needle) != 1:
        raise RuntimeError("Template loader changed; inspect it before patching")
    text = text.replace(needle,
        "const cap = Math.min(1, 1280 / (Math.max(width, height) * this.dpr), 720 / (Math.min(width, height) * this.dpr));\n"
        "            const pixelsWide = Math.max(1, Math.floor(width * this.dpr * cap));\n"
        "            const pixelsHigh = Math.max(1, Math.floor(height * this.dpr * cap));\n"
        "            this.onScreenCanvas.width = pixelsWide;")
    for needle, replacement in (
        ("this.onScreenCanvas.height = height * this.dpr;", "this.onScreenCanvas.height = pixelsHigh;"),
        ("this.offScreenCanvas.width = width * this.dpr;", "this.offScreenCanvas.width = pixelsWide;"),
        ("this.offScreenCanvas.height = height * this.dpr;", "this.offScreenCanvas.height = pixelsHigh;"),
    ):
        if text.count(needle) != 1:
            raise RuntimeError("Template loader resize changed")
        text = text.replace(needle, replacement)
    return text


def hashes(directory):
    return {p.relative_to(directory).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in directory.rglob("*") if p.is_file()
            and p.name not in (".DS_Store", "project.private.config.json")}


def empty_pack(output, godot):
    project = output / "empty-source"
    project.mkdir(exist_ok=True)
    shutil.copy2(ROOT / "tools/wechat/empty_probe.gd", project / "empty_probe.gd")
    (project / "empty.tscn").write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://empty_probe.gd" id="1"]\n[node name="EmptyProbe" type="Node3D"]\nscript = ExtResource("1")\n')
    (project / "project.godot").write_text('config_version=5\n[application]\nconfig/name="BuffSolo Empty Diagnostic"\nrun/main_scene="res://empty.tscn"\n[display]\nwindow/size/viewport_width=1280\nwindow/size/viewport_height=720\nwindow/stretch/mode="canvas_items"\nwindow/stretch/aspect="expand"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\nrenderer/rendering_method.mobile="gl_compatibility"\n')
    (project / "export_presets.cfg").write_text('[preset.0]\nname="Probe"\nplatform="Web"\nrunnable=false\nexport_filter="all_resources"\ninclude_filter=""\nexclude_filter=""\nexport_path=""\nscript_export_mode=0\n[preset.0.options]\nvariant/thread_support=false\n')
    run([godot, "--headless", "--path", project, "--editor", "--import"])
    pack = output / "empty.pck"
    run([godot, "--headless", "--path", project, "--export-pack", "Probe", pack])
    pack = pack.replace(output / "empty.bin")
    run([godot, "--headless", "--path", project, "--main-pack", pack, "--quit-after", "90"])
    return pack


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=ROOT / "build/wechat")
    parser.add_argument("--output", type=Path, default=ROOT / "build/wechat-diagnostics")
    parser.add_argument("--godot", default="/Applications/Godot.app/Contents/MacOS/Godot")
    parser.add_argument("--appid", help="Override AppID in diagnostic projects only")
    args = parser.parse_args()
    if args.appid and not re.fullmatch(r"wx[0-9a-fA-F]{16}", args.appid):
        raise RuntimeError("Expected a WeChat AppID: wx followed by 16 hex characters")
    source, output = args.source.resolve(), args.output.resolve()
    if source == output or source in output.parents or output in source.parents:
        raise RuntimeError("Comparison output must be independent of the source build")
    before = hashes(source)
    manifest = json.loads((source / "buffsolo-build.json").read_text())
    if before.get("engine/buffsolo.bin") != manifest["pack_sha256"]:
        raise RuntimeError("Source pack differs from its build manifest")
    output.mkdir(parents=True, exist_ok=True)
    pack = empty_pack(output, args.godot)
    report = {"source": str(source), "source_pack_sha256": manifest["pack_sha256"],
              "phone_performance_verified": False, "appid_override": args.appid, "variants": {}}
    for variant in VARIANTS:
        target = output / variant
        if target.exists():
            raise RuntimeError(f"Refusing to overwrite an existing comparison: {target}")
        with tempfile.TemporaryDirectory(prefix=".stage-", dir=output) as temporary:
            stage = Path(temporary) / "project"
            shutil.copytree(source, stage, ignore=shutil.ignore_patterns(".DS_Store", "project.private.config.json"))
            engine = stage / "engine/godot.js"
            engine.write_text(patch_engine(engine.read_text(), variant))
            if variant == "canvas-1280":
                loader = stage / "godot-loader.js"
                loader.write_text(patch_loader(loader.read_text()))
            if variant.startswith("empty-"):
                shutil.copy2(pack, stage / "engine/buffsolo.bin")
            (stage / "diagnostic-config.js").write_text("GameGlobal.buffsoloDiagnosticConfig = " + json.dumps({"variant": variant}) + ";\n")
            shutil.copy2(ROOT / "tools/wechat/frame_diagnostics.js", stage / "frame-diagnostics.js")
            entry = stage / "game.js"
            text = entry.read_text()
            if text.count("import './weapp-adapter'") != 1:
                raise RuntimeError("Unexpected game entry point")
            entry.write_text(text.replace("import './weapp-adapter'", "import './weapp-adapter'\nimport './diagnostic-config'\nimport './frame-diagnostics'"))
            project = json.loads((stage / "project.config.json").read_text())
            project["projectname"] = "BuffSolo-diagnostic-" + variant
            if args.appid:
                project["appid"] = args.appid
            write_json(stage / "project.config.json", project)
            metadata = dict(manifest, diagnostic_variant=variant, comparison_source=str(source),
                            runtime_verified=False, device_runtime_verified=False)
            metadata["pack_sha256"] = hashlib.sha256((stage / "engine/buffsolo.bin").read_bytes()).hexdigest()
            metadata["pack_bytes"] = (stage / "engine/buffsolo.bin").stat().st_size
            write_json(stage / "buffsolo-build.json", metadata)
            after = hashes(stage)
            changed = sorted(name for name in before.keys() | after.keys() if before.get(name) != after.get(name))
            allowed = {"engine/godot.js", "game.js", "diagnostic-config.js", "frame-diagnostics.js", "project.config.json", "buffsolo-build.json"}
            if variant == "canvas-1280": allowed.add("godot-loader.js")
            if variant.startswith("empty-"): allowed.add("engine/buffsolo.bin")
            if set(changed) != allowed:
                raise RuntimeError(f"Unexpected comparison changes: {changed}")
            main_bytes = sum(p.stat().st_size for p in stage.rglob("*") if p.is_file() and "engine" not in p.relative_to(stage).parts)
            total_bytes = sum(p.stat().st_size for p in stage.rglob("*") if p.is_file())
            if main_bytes > MAIN_PACKAGE_LIMIT or total_bytes > TOTAL_PACKAGE_LIMIT:
                raise RuntimeError("Comparison exceeds configured package budget")
            report["variants"][variant] = {"changed_files": changed, "main_bytes": main_bytes,
                "total_bytes": total_bytes, "pack_unchanged": before["engine/buffsolo.bin"] == after["engine/buffsolo.bin"],
                "wasm_unchanged": before["engine/godot.wasm.br"] == after["engine/godot.wasm.br"],
                "engine_js_sha256": after["engine/godot.js"]}
            stage.rename(target)
            print(target, flush=True)
    if hashes(source) != before:
        raise RuntimeError("Source build changed during preparation")
    write_json(output / "manifest.json", report)
    print("Source unchanged; game A/B packs identical; all engine WASM binaries identical.")
    print("These are test builds, not a verified phone performance fix.")


if __name__ == "__main__":
    main()
