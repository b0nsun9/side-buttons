import CoreGraphics

/// A keyboard shortcut to send in place of a side-button press.
public struct Shortcut: Equatable, Sendable {
    public let keyCode: CGKeyCode
    public let flags: CGEventFlags

    /// Cmd+[ (virtual key 0x21, the `[` key on a US layout).
    public static let back = Shortcut(keyCode: 0x21, flags: .maskCommand)
    /// Cmd+] (virtual key 0x1E, the `]` key on a US layout).
    public static let forward = Shortcut(keyCode: 0x1E, flags: .maskCommand)
}

/// What the event tap does with one event.
public enum TapAction: Equatable, Sendable {
    /// Let the event through unchanged.
    case pass
    /// Drop the event.
    case swallow
    /// Drop the event and send this shortcut instead.
    case send(Shortcut)
    /// macOS switched the tap off; switch it back on.
    case reenableTap
}

/// Mouse button index 3 is the back thumb button, 4 the forward one.
private let sideButtons: [Int64: Shortcut] = [3: .back, 4: .forward]

/// Decides what to do with an event of `type` from mouse `button`.
public func tapAction(for type: CGEventType, button: Int64) -> TapAction {
    switch type {
    case .tapDisabledByTimeout, .tapDisabledByUserInput:
        return .reenableTap
    case .otherMouseDown:
        return sideButtons[button].map(TapAction.send) ?? .pass
    case .otherMouseUp, .otherMouseDragged:
        return sideButtons[button] == nil ? .pass : .swallow
    default:
        return .pass
    }
}
