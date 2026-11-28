// SideButtons: the mouse's back and forward thumb buttons become Cmd+[ and
// Cmd+]. Runs with no window, no Dock icon and no menu bar icon.

import ApplicationServices
import CoreGraphics
import Foundation
import SideButtonsCore

/// The event tap. Global so the C callback can switch it back on when macOS
/// turns it off. Only touched on the main run loop.
nonisolated(unsafe) var eventTap: CFMachPort?

/// Called by macOS for every side-button and other-button mouse event.
func handleEvent(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    let button = event.getIntegerValueField(.mouseEventButtonNumber)
    switch tapAction(for: type, button: button) {
    case .pass:
        return Unmanaged.passUnretained(event)
    case .swallow:
        return nil
    case .send(let shortcut):
        send(shortcut)
        return nil
    case .reenableTap:
        if let eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: true)
        }
        return Unmanaged.passUnretained(event)
    }
}

/// Presses and releases the shortcut's key with its modifier flags.
func send(_ shortcut: Shortcut) {
    let source = CGEventSource(stateID: .hidSystemState)
    for keyDown in [true, false] {
        guard let key = CGEvent(
            keyboardEventSource: source,
            virtualKey: shortcut.keyCode,
            keyDown: keyDown
        ) else { continue }
        key.flags = shortcut.flags
        key.post(tap: .cgSessionEventTap)
    }
}

/// Whether the user has allowed SideButtons under Accessibility. With
/// `prompt`, macOS shows its permission dialog if not.
func isTrusted(prompt: Bool) -> Bool {
    // The value of kAXTrustedCheckOptionPrompt, spelled out because Swift 6
    // treats the imported C global as unsafe to share.
    let options = ["AXTrustedCheckOptionPrompt": prompt] as CFDictionary
    return AXIsProcessTrustedWithOptions(options)
}

/// Installs the event tap on the main run loop. Exits if macOS refuses, so
/// launchd starts a fresh copy.
func startTap() {
    let types: [CGEventType] = [.otherMouseDown, .otherMouseUp, .otherMouseDragged]
    let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
    guard let tap = CGEvent.tapCreate(
        tap: .cgSessionEventTap,
        place: .headInsertEventTap,
        options: .defaultTap,
        eventsOfInterest: mask,
        callback: handleEvent,
        userInfo: nil
    ) else {
        exit(1)
    }
    eventTap = tap
    let source = CFMachPortCreateRunLoopSource(nil, tap, 0)
    CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    CGEvent.tapEnable(tap: tap, enable: true)
}

if isTrusted(prompt: true) {
    startTap()
} else {
    // Wait for the user to allow it, then start without needing a restart.
    Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { timer in
        guard AXIsProcessTrusted() else { return }
        timer.invalidate()
        startTap()
    }
}

CFRunLoopRun()
