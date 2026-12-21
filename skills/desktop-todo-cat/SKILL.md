---
name: desktop-todo-cat
description: Build and install a macOS desktop todo widget with a pixel-cat companion that syncs bidirectionally with Apple Calendar. This skill should be used when the user asks to install, set up, or rebuild the "desktop todo cat" / "待办小猫" / "桌面待办" app on a Mac, or mentions wanting a floating desktop todo panel synced with Apple Calendar. It compiles bundled Swift sources into a .app and launches it. Requires macOS with a Swift compiler.
agent_created: true
---

# Desktop Todo Cat — installer

Build and install a native macOS desktop todo widget from bundled Swift sources. The widget is a floating, draggable panel with a pixel-cat companion and bidirectional Apple Calendar sync through a dedicated "WorkBuddy 待办" calendar.

## When to use

- The user asks to install / set up / rebuild the desktop todo cat app (also called "待办小猫", "桌面待办", "desktop todo widget").
- The user wants a floating todo panel on the macOS desktop that syncs with Apple Calendar.
- The user wants to (re)compile this app from source.

Do not use for non-macOS systems, or for web / mobile todo apps unrelated to this native widget.

## Environment requirements

Confirm before installing:

- Host is macOS (`uname` returns `Darwin`).
- A Swift compiler is available (`command -v swiftc`). If missing, instruct the user to run `xcode-select --install` and stop.
- Write permission to the install target (default `/Applications`; a user-writable path such as `~/Applications` is a valid fallback).

## Install procedure

1. Run the bundled installer script, which compiles the sources into `WorkBuddyTodo.app`, installs it into the target directory, and launches it:

   ```bash
   bash "<skill-dir>/scripts/install.sh" [target-dir]
   ```

   `target-dir` defaults to `/Applications`. Pass a user-writable path (for example `$HOME/Applications`) when the user lacks admin rights or prefers a personal install.

2. The installer performs: environment checks, copying sources to a temp build dir, compiling with `swiftc` (SwiftUI + AppKit + EventKit), ad-hoc codesigning, quitting any running copy, replacing the old `.app`, and opening the new one.

3. After launch, tell the user:
   - A translucent panel appears at the top-right of the desktop; the menu bar shows a cat icon labeled "待办".
   - On first launch, approve the Calendar permission prompt so sync works.
   - Interactions: type in the bottom field and press Enter or click + to add; click the circle to complete (the cat celebrates); double-click the "Today" title to hide the panel; use the menu bar icon to show/hide or quit.
   - Quick add from a browser: `workbuddy-todo://add?title=<url-encoded text>`.

## Manual build (if the script cannot be used)

Copy `assets/app/` to a writable directory and run `./build.sh` there. It produces `WorkBuddyTodo.app` beside the script. Then move that `.app` to the desired location and `open` it.

## Bundled resources

- `assets/app/Sources/main.swift` — CalendarStore: EventKit permission, dedicated calendar creation, bidirectional sync, URL scheme handling.
- `assets/app/Sources/UI.swift` — SwiftUI interface: floating NSPanel, pixel cat with moods and speech bubble, todo cards, input field.
- `assets/app/Info.plist` — app metadata, Calendar usage description, `workbuddy-todo` URL scheme, `LSUIElement`.
- `assets/app/build.sh` — compiles the two Swift files into a `.app` bundle and ad-hoc signs it.
- `scripts/install.sh` — env check → compile → install → launch.

## Troubleshooting

- **"swiftc not found"** → run `xcode-select --install`, then retry.
- **Calendar permission denied** → System Settings → Privacy & Security → Calendar, enable the app, then relaunch.
- **Panel hidden behind other windows** → click the menu bar cat icon → "显示 / 隐藏挂件", or open `workbuddy-todo://noop`.
- **Compile errors on older macOS** → the app targets macOS 13+; confirm the OS version with `sw_vers`.
