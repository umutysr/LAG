#!/bin/zsh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
python3 "$ROOT/tools/animation/validate_animation_assets.py"
godot --headless --path "$ROOT/game" --editor --quit
godot --headless --path "$ROOT/game" --script res://tests/smoke_test.gd
godot --headless --path "$ROOT/game" --script res://tests/tap_navigation_test.gd
godot --headless --path "$ROOT/game" --script res://tests/animation_coverage_test.gd
godot --headless --path "$ROOT/game" --script res://tests/hero_visual_test.gd
godot --headless --path "$ROOT/game" --script res://tests/dungeon_generation_test.gd
godot --headless --path "$ROOT/game" --script res://tests/persistent_population_test.gd
godot --headless --path "$ROOT/game" --script res://tests/combat_system_test.gd

godot --headless --path "$ROOT/game" --script res://tests/turn_system_test.gd
