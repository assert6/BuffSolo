#!/usr/bin/env python3
"""Import the user-downloaded Fab FREE package; keep originals outside Godot.

Usage: python3 tools/import_crimson.py /path/to/idle_fbx.zip
Requires Pillow. Originals are preserved; runtime maps use 512px (unused spec: 128px).
"""
import hashlib
import json
from pathlib import Path
import shutil
import sys
from zipfile import ZipFile
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "source/暗黑史诗风/角色/CrimsonKnight"
RUNTIME = ROOT / "godot/assets/characters/crimson_knight"


def main(archive):
    archive = Path(archive)
    SOURCE.mkdir(parents=True, exist_ok=True)
    RUNTIME.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(archive, SOURCE / "idle_fbx.zip")
    with ZipFile(archive) as package:
        for name in package.namelist():
            path = SOURCE / "原始文件" / name
            if not path.resolve().is_relative_to((SOURCE / "原始文件").resolve()):
                raise ValueError("Unsafe archive path: " + name)
            if name.endswith("/"):
                continue
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(package.read(name))
    shutil.copyfile(SOURCE / "原始文件/Idle.fbx", RUNTIME / "Idle.fbx")
    for path in (SOURCE / "原始文件/White Texture").rglob("*.png"):
        # FBX references Textures/, while the author's ZIP calls it White Texture/.
        target = RUNTIME / "Textures" / path.relative_to(SOURCE / "原始文件/White Texture")
        target.parent.mkdir(parents=True, exist_ok=True)
        with Image.open(path) as image:
            image = image.convert("RGB")
            size = 128 if "Spec" in path.name else 512
            image.thumbnail((size, size), Image.Resampling.LANCZOS)
            image.save(target, optimize=True)
        print(target.relative_to(ROOT))
    (SOURCE / "来源记录.json").write_text(json.dumps({
        "asset": "Crimson Knight Warrior — Free Version", "author": "PolyReady",
        "source_url": "https://www.fab.com/listings/1fc0baa6-fc4f-487b-92e2-0d369709d819",
        "license": "Fab Standard License", "license_url": "https://www.fab.com/eula",
        "acquired_on": "2026-11-03", "acquisition": "User downloaded; user approved Fab EULA in chat",
        "archive_sha256": hashlib.sha256(archive.read_bytes()).hexdigest(),
        "original_animation": "Idle", "texture_variant": "White Texture",
        "modifications": "Runtime color/normal maps resized to 512px, unused spec maps to 128px; FBX texture paths repaired via directory layout; original Idle plus project-authored basic run in CrimsonCharacter",
        "redistribution": "Do not distribute standalone source assets publicly; not CC0"
    }, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    main(sys.argv[1])
