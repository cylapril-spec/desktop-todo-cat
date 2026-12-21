#!/bin/zsh
# Build and install the desktop todo cat app on macOS.
# Usage: install.sh [target-dir]
#   target-dir defaults to /Applications

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_SRC="$SCRIPT_DIR/../assets/app"
TARGET_DIR="${1:-/Applications}"
APP_NAME="WorkBuddyTodo.app"

echo "==> Checking environment"
if [[ "$(uname)" != "Darwin" ]]; then
  echo "ERROR: This app only runs on macOS." >&2
  exit 1
fi
if ! command -v swiftc >/dev/null 2>&1; then
  echo "ERROR: swiftc not found. Install Xcode Command Line Tools:"
  echo "  xcode-select --install"
  exit 1
fi
SWIFT_VER="$(swiftc --version 2>&1 | head -1)"
echo "    $SWIFT_VER"

BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/wb-todo-build.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT
cp -R "$APP_SRC/." "$BUILD_DIR/"

echo "==> Compiling app"
bash "$BUILD_DIR/build.sh" 2>/dev/null || zsh "$BUILD_DIR/build.sh"

echo "==> Installing to $TARGET_DIR"
# Quit a running copy before replacing it
pkill -f "$TARGET_DIR/$APP_NAME/Contents/MacOS/WorkBuddyTodo" 2>/dev/null || true
rm -rf "$TARGET_DIR/$APP_NAME"
cp -R "$BUILD_DIR/$APP_NAME" "$TARGET_DIR/$APP_NAME"

echo "==> Launching"
open "$TARGET_DIR/$APP_NAME"

echo ""
echo "DONE: $TARGET_DIR/$APP_NAME"
echo "On first launch, click Allow when macOS asks for Calendar access."
echo "Find the widget at the top-right of your desktop; the menu bar shows a cat icon."
