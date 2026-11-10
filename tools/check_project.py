#!/usr/bin/env python3
"""Check the authored Godot prototype without requiring a desktop window."""
from pathlib import Path
import os
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.environ.get("BUFFSOLO_GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")


def run(*arguments: str) -> None:
    command = [GODOT, "--headless", "--path", str(ROOT / "godot"), *arguments]
    result = subprocess.run(command, capture_output=True, text=True, timeout=90)
    output = re.sub(r"\x1b\[[0-9;]*m", "", result.stdout + result.stderr)
    lines = output.splitlines()
    if len(lines) > 110:
        print("\n".join(lines[:65] + ["…完整日志见 /tmp/buffsolo-*.log…"] + lines[-35:]))
    else:
        print(output, end="", flush=True)
    # Godot can exit 0 even after a runtime error; do not accept that as a pass.
    if result.returncode or re.search(r"(?m)^(?:SCRIPT ERROR:|ERROR:)", output) or "Parse Error:" in output:
        raise SystemExit(result.returncode or 1)


if __name__ == "__main__":
    try:
        run("--editor", "--import", "--log-file", "/tmp/buffsolo-import.log")
        run("--script", "res://tests/graphics_quality_test.gd", "--log-file", "/tmp/buffsolo-graphics-quality-tests.log")
        run("--script", "res://tests/graphics_runtime_test.gd", "--log-file", "/tmp/buffsolo-graphics-runtime-tests.log")
        run("--script", "res://tests/shadow_quality_test.gd", "--log-file", "/tmp/buffsolo-shadow-quality-tests.log")
        run("--script", "res://tests/kaykit_mesh_batch_test.gd", "--log-file", "/tmp/buffsolo-mesh-batch-tests.log")
        run("--script", "res://tests/screen_shake_test.gd", "--log-file", "/tmp/buffsolo-screen-shake-tests.log")
        run("--script", "res://tests/hero_combat_test.gd", "--log-file", "/tmp/buffsolo-hero-combat-tests.log")
        run("--script", "res://tests/death_presentation_test.gd", "--log-file", "/tmp/buffsolo-death-tests.log")
        run("--script", "res://tests/combat_presentation_test.gd", "--log-file", "/tmp/buffsolo-combat-presentation-tests.log")
        run("--script", "res://tests/moving_skill_cast_test.gd", "--log-file", "/tmp/buffsolo-moving-skill-cast-tests.log")
        run("--script", "res://tests/player_controls_test.gd", "--log-file", "/tmp/buffsolo-player-controls-tests.log")
        run("--script", "res://tests/mouse_skill_aim_test.gd", "--log-file", "/tmp/buffsolo-mouse-skill-aim-tests.log")
        run("--script", "res://tests/skill_preview_test.gd", "--log-file", "/tmp/buffsolo-skill-preview-tests.log")
        run("--script", "res://tests/combat_vfx_pool_test.gd", "--log-file", "/tmp/buffsolo-combat-vfx-pool-tests.log")
        run("--script", "res://tests/hit_feedback_pool_test.gd", "--log-file", "/tmp/buffsolo-hit-feedback-pool-tests.log")
        run("--script", "res://tests/player_attack_test.gd", "--log-file", "/tmp/buffsolo-player-attack-tests.log")
        run("--script", "res://tests/crowd_collision_test.gd", "--log-file", "/tmp/buffsolo-crowd-collision-tests.log")
        run("--script", "res://tests/tower_combat_test.gd", "--log-file", "/tmp/buffsolo-tower-combat-tests.log")
        run("--script", "res://tests/combat_test.gd", "--log-file", "/tmp/buffsolo-combat-tests.log")
        run("--script", "res://tests/boss_variants_test.gd", "--log-file", "/tmp/buffsolo-boss-variants-tests.log")
        run("--script", "res://tests/pvp_combat_test.gd", "--log-file", "/tmp/buffsolo-pvp-combat-tests.log")
        run("--script", "res://tests/pvp_ui_test.gd", "--log-file", "/tmp/buffsolo-pvp-ui-tests.log")
        run("--script", "res://tests/pvp_draft_controls_test.gd", "--log-file", "/tmp/buffsolo-pvp-draft-controls-tests.log")
        run("--script", "res://tests/profession_combat_test.gd", "--log-file", "/tmp/buffsolo-profession-combat-tests.log")
        run("--script", "res://tests/buff_skills_test.gd", "--log-file", "/tmp/buffsolo-buff-skills-tests.log")
        run("--script", "res://tests/mobility_skills_test.gd", "--log-file", "/tmp/buffsolo-mobility-skills-tests.log")
        run("--script", "res://tests/damage_skills_test.gd", "--log-file", "/tmp/buffsolo-damage-skills-tests.log")
        run("--script", "res://tests/climb_ui_test.gd", "--log-file", "/tmp/buffsolo-climb-ui-tests.log")
        run("--script", "res://tests/skill_button_test.gd", "--log-file", "/tmp/buffsolo-skill-button-tests.log")
        run("--script", "res://tests/battle_integration_test.gd", "--log-file", "/tmp/buffsolo-climb-integration-tests.log")
        run("--script", "res://tests/lobby_pages_test.gd", "--log-file", "/tmp/buffsolo-lobby-pages-tests.log")
        run("--script", "res://tests/profession_selection_test.gd", "--log-file", "/tmp/buffsolo-profession-selection-tests.log")
        run("--script", "res://tests/buff_skill_selection_test.gd", "--log-file", "/tmp/buffsolo-buff-selection-tests.log")
        run("--script", "res://tests/mobility_skill_selection_test.gd", "--log-file", "/tmp/buffsolo-mobility-selection-tests.log")
        run("--script", "res://tests/damage_skill_selection_test.gd", "--log-file", "/tmp/buffsolo-damage-selection-tests.log")
        run("--script", "res://tests/buff_presentation_test.gd", "--log-file", "/tmp/buffsolo-buff-presentation-tests.log")
        run("--script", "res://tests/mobility_presentation_test.gd", "--log-file", "/tmp/buffsolo-mobility-presentation-tests.log")
        run("--script", "res://tests/damage_presentation_test.gd", "--log-file", "/tmp/buffsolo-damage-presentation-tests.log")
        run("--script", "res://tests/test_runner.gd", "--log-file", "/tmp/buffsolo-tests.log")
        run("--script", "res://tests/style_smoke.gd", "--log-file", "/tmp/buffsolo-style-tests.log")
        run("--script", "res://tests/material_smoke.gd", "--log-file", "/tmp/buffsolo-material-tests.log")
        run("--script", "res://tests/kaykit_smoke.gd", "--log-file", "/tmp/buffsolo-kaykit-tests.log")
        run("--script", "res://tests/crimson_smoke.gd", "--log-file", "/tmp/buffsolo-crimson-tests.log")
        run("--script", "res://tests/structure_smoke.gd", "--log-file", "/tmp/buffsolo-structure-tests.log")
    except (OSError, subprocess.TimeoutExpired) as error:
        print(f"Godot 检查失败：{error}", file=sys.stderr)
        raise SystemExit(1)
    print("Godot 导入与原型行为检查通过。")
