#!/bin/zsh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
python3 "$ROOT/tools/animation/validate_animation_assets.py"
"$ROOT/tools/qa/.venv/bin/python" "$ROOT/tools/animation/validate_calm_idle.py"
godot --headless --path "$ROOT/game" --editor --quit
godot --headless --path "$ROOT/game" --script res://tests/smoke_test.gd
godot --headless --path "$ROOT/game" --script res://tests/tap_navigation_test.gd
godot --headless --path "$ROOT/game" --script res://tests/stage_04_6_2_grid_test.gd
godot --headless --path "$ROOT/game" --script res://tests/animation_coverage_test.gd
godot --headless --path "$ROOT/game" --script res://tests/hero_visual_test.gd
godot --headless --path "$ROOT/game" --script res://tests/dungeon_generation_test.gd
godot --headless --path "$ROOT/game" --script res://tests/vault_generation_test.gd
godot --headless --path "$ROOT/game" --script res://tests/vault_visibility_test.gd
godot --headless --path "$ROOT/game" --script res://tests/persistent_population_test.gd
godot --headless --path "$ROOT/game" --script res://tests/combat_system_test.gd

godot --headless --path "$ROOT/game" --script res://tests/turn_system_test.gd
godot --headless --path "$ROOT/game" --script res://tests/hero_idle_test.gd
godot --headless --path "$ROOT/game" --script res://tests/stage_04_8_camera_scale_test.gd
godot --headless --path "$ROOT/game" --script res://tests/stage_05_content_contract_test.gd
godot --headless --path "$ROOT/game" --script res://tests/dungeon_lights_regression_test.gd
godot --headless --path "$ROOT/game" --script res://tests/lag_run_content_test.gd
godot --headless --path "$ROOT/game" --script res://tests/art_binding_test.gd
godot --headless --path "$ROOT/game" --script res://tests/active_ability_mechanics_test.gd
godot --headless --path "$ROOT/game" --script res://tests/boss_encounters_test.gd
