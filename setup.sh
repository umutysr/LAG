#!/bin/zsh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
SDK="$HOME/Library/Android/sdk"
printf 'Godot: '; godot --version
printf 'Java: '; java -version 2>&1 | head -1
printf 'Python: '; python3 --version
printf 'ADB: '; "$SDK/platform-tools/adb" version | head -1
for item in "$SDK/platforms/android-35" "$SDK/build-tools/35.0.1" "$SDK/ndk/28.1.13356709" "$SDK/cmake/3.10.2.4988404" "$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable/android_debug.apk"; do
  [[ -e "$item" ]] || { print -u2 "Eksik araç bileşeni: $item"; exit 1; }
done
print "L.A.G. Android araç zinciri doğrulandı."
