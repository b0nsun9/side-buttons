# SideButtons Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A tiny invisible macOS app that turns the Logitech M590 thumb buttons into Cmd+[ (back) and Cmd+] (forward).

**Architecture:** A Swift package with two targets. `SideButtonsCore` holds one pure function that decides, for each mouse event, whether to pass it, drop it, or replace it with a shortcut; it is unit-tested. `SideButtons` is the executable: it waits for the Accessibility permission, installs a `CGEventTap`, and acts on that decision. `install.sh` wraps the executable in a signed `.app` and starts it at login with a LaunchAgent; `uninstall.sh` removes every trace. (The design said "one Swift file compiled with swiftc"; a package with a separate core target is used instead so `swift test` can test the mapping.)

**Tech Stack:** Swift 6.4 (Command Line Tools, no Xcode), Swift Package Manager, Swift Testing, CoreGraphics, ApplicationServices, launchd, bash.

**Spec:** `docs/superpowers/specs/2026-11-28-side-buttons-design.md`

## Global Constraints

- `// swift-tools-version:6.0`, `platforms: [.macOS(.v13)]`. No Xcode project.
- No dependencies: Apple frameworks only. `Package.swift` has no `dependencies:`.
- Back = mouse button index 3 → Cmd+[ (virtual key code `0x21`). Forward = index 4 → Cmd+] (`0x1E`). Flags `.maskCommand`. The original press is swallowed.
- No UI: `LSUIElement` = true.
- Bundle ID `com.b0nsun9.SideButtons`. App `~/Applications/SideButtons.app`. LaunchAgent `~/Library/LaunchAgents/com.b0nsun9.SideButtons.plist`, label `com.b0nsun9.SideButtons`.
- Public repo `b0nsun9/side-buttons`: no personal data in any committed file. The signing identity is found at install time, never written into the repo (its name contains a private email address).
- Repo lives at `~/Works/side-buttons`. All files in English.
- Tests use Swift Testing (`import Testing`); XCTest is not in the Command Line Tools.

## Review Focus

1. **First launch before permission is granted:** the app must wait, not exit or crash-loop, and start working within a few seconds of the grant without a reinstall. (Task 2, step 5.)
2. **macOS disables the tap** after a slow callback or on certain user input: the app must switch it back on, or the buttons silently stop until the next login. (Task 1, `disabledTapIsReenabled`.)
3. **Korean input source active:** Cmd+[ must still navigate. (Task 2, step 5.)
4. **Running `install.sh` twice:** exactly one running copy afterwards, and the permission is kept. (Task 2, step 6.)
5. **Uninstall order:** `tccutil reset` must run before the app is deleted; once the app is gone tccutil cannot resolve the bundle ID (seen with LinearMouse on 2026-11-28) and the permission entry is left behind. (Task 3, step 2.)

---

### Task 1: Package and the event decision

**Files:**
- Create: `Package.swift`, `.gitignore` (`.build/`, `build/`)
- Create: `Sources/SideButtonsCore/TapAction.swift`
- Test: `Tests/SideButtonsCoreTests/TapActionTests.swift`
- Commit with: `docs/superpowers/specs/2026-11-28-side-buttons-design.md`, `docs/superpowers/plans/2026-11-28-side-buttons.md` (already present)

**Interfaces:**
- Produces (in `SideButtonsCore`):
  ```swift
  public struct Shortcut: Equatable, Sendable {
      public let keyCode: CGKeyCode
      public let flags: CGEventFlags
      public static let back: Shortcut     // keyCode 0x21, flags .maskCommand
      public static let forward: Shortcut  // keyCode 0x1E, flags .maskCommand
  }
  public enum TapAction: Equatable, Sendable { case pass, swallow, send(Shortcut), reenableTap }
  public func tapAction(for type: CGEventType, button: Int64) -> TapAction
  ```
- `Package.swift` targets: `.target(name: "SideButtonsCore")`, `.executableTarget(name: "SideButtons", dependencies: ["SideButtonsCore"])`, `.testTarget(name: "SideButtonsCoreTests", dependencies: ["SideButtonsCore"])`.

- [ ] **Step 1: `git init` in `~/Works/side-buttons`, write `Package.swift` and `.gitignore`.** Task 2 creates the `SideButtons` executable target's source; until then add a placeholder `Sources/SideButtons/main.swift` containing `import SideButtonsCore` so the package resolves.

- [ ] **Step 2: Write the failing tests** (Swift Testing, `@testable import SideButtonsCore`):
  - `backButtonDownSendsCommandLeftBracket`: `tapAction(for: .otherMouseDown, button: 3) == .send(.back)`; `Shortcut.back.keyCode == 0x21`; `Shortcut.back.flags == .maskCommand`
  - `forwardButtonDownSendsCommandRightBracket`: `tapAction(for: .otherMouseDown, button: 4) == .send(.forward)`; `Shortcut.forward.keyCode == 0x1E`; `Shortcut.forward.flags == .maskCommand`
  - `sideButtonUpAndDragAreSwallowed`: for buttons 3 and 4, `.otherMouseUp` and `.otherMouseDragged` → `.swallow`
  - `otherButtonsPassThrough`: `(.otherMouseDown, 2)`, `(.otherMouseUp, 2)`, `(.otherMouseDown, 5)` → `.pass`
  - `otherEventTypesPassThrough`: `(.leftMouseDown, 0)`, `(.rightMouseUp, 1)`, `(.keyDown, 0)` → `.pass`
  - `disabledTapIsReenabled`: `(.tapDisabledByTimeout, 0)` and `(.tapDisabledByUserInput, 0)` → `.reenableTap`

- [ ] **Step 3: Run `swift test`.** Expected: FAIL, "cannot find 'tapAction' in scope".

- [ ] **Step 4: Implement `Shortcut`, `TapAction` and `tapAction(for:button:)` in `Sources/SideButtonsCore/TapAction.swift`.**

- [ ] **Step 5: Run `swift test`.** Expected: all 6 tests pass.

- [ ] **Step 6: Commit** everything above: `git commit -m "Add the side-button event decision with tests"`.

### Task 2: The app and install.sh

**Files:**
- Modify: `Sources/SideButtons/main.swift` (replace the placeholder)
- Create: `Resources/Info.plist`, `install.sh` (executable)

**Interfaces:**
- Consumes: `tapAction(for:button:)`, `TapAction`, `Shortcut` from Task 1.
- Produces: the installed app, its bundle ID and the LaunchAgent paths from Global Constraints; executable name `SideButtons`.

- [ ] **Step 1: Write `main.swift`.**
  - Ask with `AXIsProcessTrustedWithOptions` (prompt option true). While not trusted, check `AXIsProcessTrusted()` every 2 seconds on the main run loop; never exit while waiting.
  - Once trusted: `CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest:` mask of `.otherMouseDown`, `.otherMouseUp`, `.otherMouseDragged` `)`. Add its run-loop source to the main run loop (`.commonModes`). If `tapCreate` returns nil while trusted, `exit(1)` and let launchd restart it.
  - Callback: read the button with `.mouseEventButtonNumber`, then per `tapAction`: `.pass` → return the event; `.swallow` → return nil; `.send(s)` → post a key-down and a key-up with `s.keyCode` and `s.flags` from `CGEventSource(stateID: .hidSystemState)` to `.cgSessionEventTap`, return nil; `.reenableTap` → `CGEvent.tapEnable(tap:enable: true)`, return the event.
  - The tap handle is a `nonisolated(unsafe)` global so the C callback can reach it; the callback runs on the main run loop.

- [ ] **Step 2: Write `Resources/Info.plist`:** `CFBundleIdentifier` com.b0nsun9.SideButtons, `CFBundleName` SideButtons, `CFBundleExecutable` SideButtons, `CFBundlePackageType` APPL, `CFBundleShortVersionString` 1.0, `CFBundleVersion` 1, `LSMinimumSystemVersion` 13.0, `LSUIElement` true.

- [ ] **Step 3: Write `install.sh`** (`#!/bin/bash`, `set -euo pipefail`, runs from the repo root):
  1. `swift build -c release`; assemble `build/SideButtons.app` from `.build/release/SideButtons` and `Resources/Info.plist`.
  2. Identity: `$SIGN_IDENTITY` if set, else the SHA-1 of the first "Apple Development" line of `security find-identity -v -p codesigning`; if none, `-` (ad-hoc) with a warning that the permission will be asked again after every rebuild. `codesign --force --sign "$identity" build/SideButtons.app`.
  3. `launchctl bootout gui/$(id -u)/com.b0nsun9.SideButtons` ignoring "not loaded"; replace `~/Applications/SideButtons.app` (create `~/Applications` if missing).
  4. Write the LaunchAgent: `Label`, `ProgramArguments` = absolute path to `Contents/MacOS/SideButtons`, `RunAtLoad` true, `KeepAlive` true, `ProcessType` Interactive (a Background agent's lower priority makes tap timeouts likelier). `launchctl bootstrap gui/$(id -u)` it.
  5. Print one line telling the user to allow SideButtons under System Settings → Privacy & Security → Accessibility.

- [ ] **Step 4: Run `./install.sh`.** Expected: exits 0. Then `codesign -dv ~/Applications/SideButtons.app 2>&1 | grep Identifier` → `Identifier=com.b0nsun9.SideButtons`; `pgrep -x SideButtons` → one PID; `launchctl print gui/$(id -u)/com.b0nsun9.SideButtons | grep 'state ='` → `state = running`.

- [ ] **Step 5: Manual check with Bonsung (Review Focus 1, 3).** The Accessibility prompt appears. He grants it; within a few seconds and without reinstalling: Finder back and forward work; Safari back and forward work; Chrome moves exactly one page per press; with the Korean input source active, back still works; middle click still works. If back and forward are reversed, swap the indices in `tapAction` and the tests, rerun `swift test` and `./install.sh`. If the side buttons turn out not to be buttons 3 and 4, stop and report.

- [ ] **Step 6: Run `./install.sh` again (Review Focus 4).** Expected: `pgrep -x SideButtons | wc -l` → `1`; the buttons still work with no new prompt.

- [ ] **Step 7: Commit:** `git commit -m "Add the event-tap app and install script"`.

### Task 3: uninstall.sh

**Files:**
- Create: `uninstall.sh` (executable)

**Interfaces:**
- Consumes: the paths and bundle ID from Global Constraints.

- [ ] **Step 1: Write `uninstall.sh`** (`set -euo pipefail`), in this order: `launchctl bootout` ignoring "not loaded"; `tccutil reset Accessibility com.b0nsun9.SideButtons` ignoring failure only when the app is already gone; delete the LaunchAgent; delete `~/Applications/SideButtons.app`. Print each thing removed.

- [ ] **Step 2: Run `./uninstall.sh` (Review Focus 5).** Expected: exits 0 and prints `Successfully reset Accessibility approval status for com.b0nsun9.SideButtons`; then `test ! -e ~/Applications/SideButtons.app && test ! -e ~/Library/LaunchAgents/com.b0nsun9.SideButtons.plist && ! pgrep -x SideButtons && echo clean` → `clean`. Bonsung confirms SideButtons is gone from the Accessibility list.

- [ ] **Step 3: Run `./uninstall.sh` a second time.** Expected: exits 0.

- [ ] **Step 4: Reinstall with `./install.sh`; Bonsung grants the permission again and presses back once in Finder.** Expected: it works, leaving him with a working install.

- [ ] **Step 5: Commit:** `git commit -m "Add the uninstall script"`.

### Task 4: README and publish

**Files:**
- Create: `README.md`, `LICENSE` (MIT, copyright holder `b0nsun9`)

- [ ] **Step 1: Write `README.md`:** what it does (one paragraph: M590 thumb buttons → Cmd+[ / Cmd+], nothing else); requirements (macOS 13+, Command Line Tools); install (`./install.sh`, then grant Accessibility); uninstall (`./uninstall.sh`); how it works (three lines); the manual checklist from Task 2 step 5.

- [ ] **Step 2: Privacy check.** `git grep` the tracked files and `git log -p` the history for the signing certificate's name, ID and hash and for the owner's other email addresses (the pattern itself stays out of the repo) → no output. Run `./test.sh` → all pass.

- [ ] **Step 3: Commit:** `git commit -m "Add README and license"`.

- [ ] **Step 4: Publish.** `gh repo create b0nsun9/side-buttons --public --source . --remote origin --push --description "Logitech M590 side buttons as Cmd+[ and Cmd+] on macOS"`. Expected: prints the repo URL. `gh repo view b0nsun9/side-buttons --json visibility -q .visibility` → `PUBLIC`.
