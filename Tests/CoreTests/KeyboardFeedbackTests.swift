import XCTest
@testable import Core

final class KeyboardFeedbackTests: XCTestCase {
    func testDoubleEscape() {
        var shortcut = DoubleEscape()
        XCTAssertFalse(shortcut.press(at: 1))
        XCTAssertFalse(shortcut.press(at: 1.1, repeating: true))
        XCTAssertTrue(shortcut.press(at: 1.32))
        XCTAssertFalse(shortcut.press(at: 1.35))
        XCTAssertFalse(shortcut.press(at: 2))
        shortcut.reset()
        XCTAssertFalse(shortcut.press(at: 2.1))
        XCTAssertTrue(shortcut.press(at: 2.5))
    }

    @MainActor
    func testShortTapAndOverlappingKeys() async throws {
        let keys = KeyboardFeedback()
        keys.down(18, label: "1")
        keys.up(18)
        XCTAssertTrue(keys.isPressed("1"))
        keys.down(19, label: "2")
        try await Task.sleep(for: .milliseconds(160))
        XCTAssertFalse(keys.isPressed("1"))
        XCTAssertTrue(keys.isPressed("2"))
        keys.up(19)
        XCTAssertFalse(keys.isPressed("2"))
    }

    @MainActor
    func testRepressAndNumpad() async throws {
        let keys = KeyboardFeedback()
        keys.down(18, label: "1")
        keys.up(18)
        keys.down(18, label: "1")
        keys.down(83, label: "1")
        try await Task.sleep(for: .milliseconds(160))
        keys.up(83)
        XCTAssertTrue(keys.isPressed("1"))
        keys.reset()
        XCTAssertFalse(keys.isPressed("1"))
    }
}
