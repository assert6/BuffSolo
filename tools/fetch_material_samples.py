#!/usr/bin/env python3
"""Download reviewed CC0 material samples via Poly Haven's public API.

Only the reviewed asset IDs and 1K Diffuse / OpenGL Normal / ARM files
are fetched. Existing mismatched files are not overwritten.
"""
from pathlib import Path
import hashlib
import json
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "source/暗黑史诗风/材质包/写实材质测试"
RUNTIME = ROOT / "godot/assets/styles/dark_epic/material_test"
ASSETS = ("cobblestone_floor_08", "wood_planks_grey", "monastery_stone_floor")
RUNTIME_ASSETS = {"wood_planks_grey", "monastery_stone_floor"}
MAPS = {"albedo": ("Diffuse", "jpg"), "normal_gl": ("nor_gl", "png"), "arm": ("arm", "png")}


def fetch(url, output):
    subprocess.run(["curl", "--fail", "--location", "--silent", "--show-error",
                    "--retry", "2", "--max-time", "60", "--user-agent",
                    "BuffSolo-Material-Test/1.0", url, "--output", str(output)], check=True)


def main():
    for asset in ASSETS:
        original = SOURCE / asset
        runtime = RUNTIME / asset
        original.mkdir(parents=True, exist_ok=True)
        if asset in RUNTIME_ASSETS:
            runtime.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(prefix="buffsolo-material-") as scratch:
            metadata_file = Path(scratch) / "files.json"
            fetch("https://api.polyhaven.com/files/" + asset, metadata_file)
            metadata = json.loads(metadata_file.read_text())
            records = {}
            for slot, (key, extension) in MAPS.items():
                info = metadata[key]["1k"][extension]
                destination = original / (slot + "." + extension)
                if not destination.exists():
                    downloaded = Path(scratch) / destination.name
                    fetch(info["url"], downloaded)
                    if hashlib.md5(downloaded.read_bytes()).hexdigest() != info["md5"]:
                        raise RuntimeError("Downloaded checksum mismatch: " + info["url"])
                    shutil.copyfile(downloaded, destination)
                data = destination.read_bytes()
                if hashlib.md5(data).hexdigest() != info["md5"]:
                    raise RuntimeError("Existing file differs; preserved: " + str(destination))
                if asset in RUNTIME_ASSETS:
                    runtime_file = runtime / destination.name
                    if asset == "monastery_stone_floor" and slot == "arm":
                        from PIL import Image
                        with Image.open(destination) as source_image:
                            source_image.resize((512, 512), Image.Resampling.LANCZOS).save(runtime_file)
                    else:
                        shutil.copyfile(destination, runtime_file)
                records[slot] = {"file": destination.name, "url": info["url"],
                                 "bytes": len(data), "md5": info["md5"],
                                 "sha256": hashlib.sha256(data).hexdigest()}
                print(asset, slot, len(data), "bytes; verified", flush=True)
            (original / "来源记录.json").write_text(json.dumps({
                "provider": "Poly Haven", "asset": asset,
                "source_url": "https://polyhaven.com/a/" + asset,
                "license": "CC0-1.0", "license_url": "https://polyhaven.com/license",
                "resolution": "1K", "downloaded_on": "2026-11-03", "files": records
            }, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    main()
