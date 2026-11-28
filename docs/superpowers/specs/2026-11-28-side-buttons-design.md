# Side Buttons: design

Date: 2026-11-28. Size: small (short design).

## Intent

Bonsung wants the two thumb buttons on his Logitech M590 (Bluetooth) to go
back and forward everywhere he browses: Safari, Finder, Chrome. macOS only
honours those buttons in some apps. He does not want third-party software
(he removed LinearMouse for that reason), so this is his own tiny app whose
whole source he can read.

## Goals

- Back thumb button (mouse button 4, index 3) sends Cmd+[.
- Forward thumb button (mouse button 5, index 4) sends Cmd+].
- The original button press is swallowed, so apps that already understand
  the buttons (Chrome) do not go back twice.
- Runs invisibly and starts at login.
- One command installs it, one command removes every trace of it.

## Non-goals

No settings, no menu bar or Dock icon, no other buttons, no gestures, no
per-device filtering, no per-app rules, no auto-update, no distribution to
other people (no notarisation).

## Anti-goals

- Any dependency or third-party install (no Homebrew packages, no Swift
  packages). Apple's own frameworks only.
- Leftovers after uninstall.
- One press producing two navigations.

## Constraints

- macOS 27.2.1, Apple Silicon, Swift 6.4 from the Command Line Tools. No
  Xcode, so no Xcode project.
- Intercepting mouse buttons needs the Accessibility permission, granted
  once by hand.
- Signing identity available: "Apple Development" certificate.

## Approaches

- **A. Event tap that swaps the button for the shortcut (chosen).** A
  `CGEventTap` sees the side-button press before any app, drops it, and posts
  Cmd+[ or Cmd+]. One permission, about 60 lines. It applies to the side
  buttons of any mouse, which in practice means the M590, the only mouse
  with side buttons.
- **B. Match the M590 by vendor/product ID (0x046D / 0xB01B) with
  IOHIDManager.** Leaves other mice untouched, but needs a second permission
  (Input Monitoring), two to three times the code, and still needs A's tap
  to swallow the original press, or Chrome goes back twice. Rejected: no
  benefit with only one mouse that has side buttons.
- Not considered further: trackpad-swipe imitation (Bonsung chose the
  keyboard shortcut), `hidutil` remapping (cannot turn a mouse button into a
  key combination).

Bonsung picked A on 2026-11-28.

## Decided by Bonsung

- Mapping: back = Cmd+[, forward = Cmd+]. Accepted side effect: in code
  editors where Cmd+[ means "outdent" (VS Code), the button outdents.
- Approach A.
- The GitHub repository is **public**. The code holds no personal data.
- Design approved 2026-11-28.

## Calls made by Claude (open to correction)

- One Swift source file compiled with `swiftc`, wrapped by a build script
  into a minimal `SideButtons.app` with an `Info.plist` that hides it from
  the Dock (`LSUIElement`).
- Signed with the Apple Development certificate, so the Accessibility
  permission survives rebuilds (an ad-hoc signature changes every build and
  macOS would ask again).
- Installed to `~/Applications/SideButtons.app`; started at login by a
  LaunchAgent in `~/Library/LaunchAgents/`. `install.sh` builds, signs,
  copies and loads; `uninstall.sh` unloads and deletes the app, the
  LaunchAgent and the permission entry.
- Key presses use the US-layout key codes for `[` and `]`, which match the
  HHKB and the Korean 2-set layout.
- Holding a side button sends one shortcut, not a repeat.
- Bundle ID `com.b0nsun9.SideButtons`; repo `side-buttons` on GitHub account
  b0nsun9, cloned at `~/Works/side-buttons`.

## Left to the builder

- First-run permission flow: prompt for Accessibility, wait until granted,
  then create the tap.
- Re-enable the tap if macOS disables it (timeout or user input).
- Swallow the side buttons' down, up and drag events alike.
- Confirm by pressing the real buttons which index is back on the M590.
- Testing: keep the button-to-key mapping a small pure function with a unit
  test; the tap itself is checked by hand with a short checklist in the
  README.
