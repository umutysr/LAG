#!/bin/zsh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
godot --headless --path "$ROOT/game" --editor --quit
godot --headless --path "$ROOT/game" --script res://tests/smoke_test.gd
