import CoreGraphics
import Testing
@testable import SideButtonsCore

@Test func backButtonDownSendsCommandLeftBracket() {
    #expect(tapAction(for: .otherMouseDown, button: 3) == .send(.back))
    #expect(Shortcut.back.keyCode == 0x21)
    #expect(Shortcut.back.flags == .maskCommand)
}

@Test func forwardButtonDownSendsCommandRightBracket() {
    #expect(tapAction(for: .otherMouseDown, button: 4) == .send(.forward))
    #expect(Shortcut.forward.keyCode == 0x1E)
    #expect(Shortcut.forward.flags == .maskCommand)
}

@Test(arguments: [Int64(3), 4], [CGEventType.otherMouseUp, .otherMouseDragged])
func sideButtonUpAndDragAreSwallowed(button: Int64, type: CGEventType) {
    #expect(tapAction(for: type, button: button) == .swallow)
}

@Test func otherButtonsPassThrough() {
    #expect(tapAction(for: .otherMouseDown, button: 2) == .pass)
    #expect(tapAction(for: .otherMouseUp, button: 2) == .pass)
    #expect(tapAction(for: .otherMouseDown, button: 5) == .pass)
}

@Test func otherEventTypesPassThrough() {
    #expect(tapAction(for: .leftMouseDown, button: 0) == .pass)
    #expect(tapAction(for: .rightMouseUp, button: 1) == .pass)
    #expect(tapAction(for: .keyDown, button: 0) == .pass)
}

@Test func disabledTapIsReenabled() {
    #expect(tapAction(for: .tapDisabledByTimeout, button: 0) == .reenableTap)
    #expect(tapAction(for: .tapDisabledByUserInput, button: 0) == .reenableTap)
}
