# SideButtons

A tiny macOS app that makes the back and forward thumb buttons on a Logitech
M590 work everywhere: the back button sends **Cmd+[** and the forward button
sends **Cmd+]**, which Safari, Finder and Chrome all treat as back and
forward. It does nothing else. It has no window, no Dock icon, no menu bar
icon and no settings.

It acts on mouse buttons 4 and 5, so the side buttons of any other mouse
behave the same way.

## Requirements

- macOS 14 or later
- Apple's Command Line Tools (`xcode-select --install`). Xcode is not needed.

## Install

```sh
./install.sh
```

This builds the app, installs it to `~/Applications/SideButtons.app` and
starts it now and at every login. The first time, macOS asks for the
Accessibility permission: allow **SideButtons** under System Settings >
Privacy & Security > Accessibility. It starts working within a few seconds,
with no restart.

If you have an Apple Development certificate, the app is signed with it and
keeps the permission when you rebuild. Without one it is signed ad hoc and
macOS asks again after every rebuild. Set `SIGN_IDENTITY` to choose a
certificate.

## Uninstall

```sh
./uninstall.sh
```

This stops the app and removes the login agent, the Accessibility permission
and the app. This folder is left as it is.

## How it works

`Sources/SideButtons/main.swift` installs an event tap that sees mouse
buttons before any app does. `Sources/SideButtonsCore/TapAction.swift`
decides what to do with each event: a side-button press is dropped and
replaced with the shortcut, its release is dropped, and everything else
passes through untouched. Dropping the original press is what stops Chrome,
which already understands the buttons, from going back twice.

## Tests

```sh
./test.sh
```

`test.sh` runs `swift test` with the Swift Testing macro plugin loaded
explicitly, because Swift 6.4's default build system sometimes loses it on an
unchanged rebuild.

## Manual check

After installing and allowing the permission:

- [ ] Finder: back and forward between folders
- [ ] Safari: back and forward
- [ ] Chrome: exactly one page per press
- [ ] With a Korean (or other non-US) input source active, back still works
- [ ] Middle click still works (opens a link in a new tab)
- [ ] `./install.sh` a second time leaves one running copy and asks for nothing

## Licence

MIT. See [LICENSE](LICENSE).
