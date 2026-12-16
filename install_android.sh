#!/bin/zsh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
APK="$ROOT/builds/android/LAG_Debug.apk"
[[ -f "$APK" ]] || { print -u2 "APK yok; önce ./build_android.sh çalıştırın."; exit 1; }
ADB="$HOME/Library/Android/sdk/platform-tools/adb"
"$ADB" get-state >/dev/null
"$ADB" install -r "$APK"
"$ADB" shell monkey -p com.umutyasar.lag 1
