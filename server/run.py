#!/usr/bin/env python3
"""Run the authoritative Godot server without the client's main scene."""

import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys


ROOT = Path(__file__).resolve().parents[1]


def godot_path(requested: str | None) -> str:
    candidates = [requested, os.environ.get("BUFFSOLO_GODOT"), shutil.which("godot"),
                  shutil.which("godot4"), "/Applications/Godot.app/Contents/MacOS/Godot"]
    for candidate in candidates:
        if candidate and Path(candidate).is_file() and os.access(candidate, os.X_OK):
            return str(Path(candidate).resolve())
        if candidate and shutil.which(candidate):
            return shutil.which(candidate)
        if candidate == requested and requested:
            raise SystemExit(f"Godot executable not found: {requested}")
    raise SystemExit("Godot not found. Set BUFFSOLO_GODOT or pass --godot PATH.")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", help="Godot executable; otherwise BUFFSOLO_GODOT/PATH/macOS app")
    parser.add_argument("--port", type=int, default=9080)
    parser.add_argument("--bind", default="0.0.0.0")
    parser.add_argument("--reconnect-seconds", type=float, default=20.0,
                        help="disconnect grace period (default 20; shorter values useful in tests)")
    args = parser.parse_args()
    if not 1 <= args.port <= 65535 or not 0 < args.reconnect_seconds <= 300:
        parser.error("port must be 1..65535 and reconnect-seconds must be >0 and <=300")
    command = [godot_path(args.godot), "--headless", "--path", str(ROOT / "godot"),
               "--script", str(ROOT / "server/main.gd"), "--",
               f"--port={args.port}", f"--bind={args.bind}",
               f"--reconnect-seconds={args.reconnect_seconds}"]
    print(f"Starting BuffSolo server on {args.bind}:{args.port}", flush=True)
    try:
        return subprocess.call(command, cwd=ROOT)
    except KeyboardInterrupt:
        return 130


if __name__ == "__main__":
    sys.exit(main())
