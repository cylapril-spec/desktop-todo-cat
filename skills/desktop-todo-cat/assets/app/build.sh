#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/WorkBuddyTodo.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$ROOT/Info.plist" "$APP/Contents/Info.plist"

swiftc -parse-as-library -O -o "$APP/Contents/MacOS/WorkBuddyTodo" "$ROOT/Sources/main.swift" "$ROOT/Sources/UI.swift"

if command -v codesign >/dev/null 2>&1; then
  codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true
fi

echo "BUILT: $APP"
