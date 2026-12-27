import AppKit
import XCTest
@testable import LoomUI

final class WindowProof: NSObject, XCTestObservation {
    static let shared = WindowProof()
    private var closed: [NSWindow] = [], started = false

    func start() {
        if started { return }
        started = true
        XCTestObservationCenter.shared.addTestObserver(self)
        NotificationCenter.default.addObserver(self, selector: #selector(willClose), name: NSWindow.willCloseNotification, object: nil)
    }

    @objc private func willClose(_ note: Notification) {
        if let window = note.object as? NSWindow, !closed.contains(where: { $0 === window }) { closed.append(window) }
    }

    func testCaseWillStart(_ testCase: XCTestCase) { closed = [] }

    func testCaseDidFinish(_ testCase: XCTestCase) {
        print("\nWINDOWS \(testCase.name) closed \(closed.count) still holding a page \(closed.filter { $0.contentView is LoomView }.count)")
        closed = []
    }
}
