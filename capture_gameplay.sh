#!/bin/zsh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
ADB="$HOME/Library/Android/sdk/platform-tools/adb"
SECONDS="${1:-10}"
mkdir -p "$ROOT/previews/gameplay"
"$ADB" shell screenrecord --time-limit "$SECONDS" /sdcard/LAG_Gameplay.mp4
"$ADB" pull /sdcard/LAG_Gameplay.mp4 "$ROOT/previews/gameplay/LAG_Gameplay.mp4"
