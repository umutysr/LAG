#!/bin/zsh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
GODOT="$(command -v godot)"
mkdir -p "$ROOT/builds/android"
"$GODOT" --headless --path "$ROOT/game" --editor --quit
"$GODOT" --headless --path "$ROOT/game" --export-debug "Android Debug" "$ROOT/builds/android/LAG_Debug.apk"
