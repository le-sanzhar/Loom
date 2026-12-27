import AppKit
import XCTest
@testable import LoomCompiler
@testable import LoomUI

class LoomUITestCase: XCTestCase {
    var windows: [NSWindow] = []

    override class func setUp() {
        super.setUp()
        LoomCompilation.useInProcessCompiler()
    }

    override func tearDown() {
        windows.forEach { $0.contentView = nil; $0.close() }
        windows = []
        super.tearDown()
    }

    func shown(_ view: LoomView) -> LoomView {
        let window = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = view
        windows.append(window)
        view.updateNow()
        return view
    }
}
