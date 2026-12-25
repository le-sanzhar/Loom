#if LOOM_PORTABLE
@testable import LoomDesktop
import LoomNavigation
@_spi(LoomDesktop) import LoomUI
import XCTest

final class WindowLimitsOnScreenTests: XCTestCase {
    private final class Places: LoomWindowPresenter {
        var frames: [CGRect] = []
        func present(_ window: LoomPresentedWindow) {}
        func withdraw(_ window: LoomPresentedWindow) {}
        func place(_ window: LoomPresentedWindow, _ frame: CGRect) { frames.append(frame) }
        func setFullScreen(_ window: LoomPresentedWindow, _ full: Bool) {}
        func setTitle(_ window: LoomPresentedWindow, _ title: String) {}
    }

    private let main = LoomPresentedWindow(size: CGSize(width: 300, height: 200))
    private let presenter = PresentedWindows.shared
    private let keepOnTop = Desktop.keepOnTop, drag = Desktop.drag, retitle = Desktop.retitle

    override func setUpWithError() throws {
        DesktopStage.install()
        prepareDesktopText()
        Desktop.retitle = { _ in }
        main.makeKeyAndOrderFront(nil)
        let stage = try DesktopStage(main, title: "Main")
        stage.show()
        presenter.start(with: stage)
        frame(300, 200, 1, 1)
    }

    override func tearDown() {
        presenter.end()
        for id in Desktop.windows.keys where id != 0 { Desktop.windows[id] = nil }
        Desktop.window = Desktop.main
        (Desktop.layers, Desktop.screen, Desktop.back, Desktop.stage, Desktop.main.place) = ([], nil, nil, nil, nil)
        (Desktop.keepOnTop, Desktop.drag, Desktop.retitle, LoomPresentedWindow.presenter) = (keepOnTop, drag, retitle, nil)
    }

    private func open(_ change: (LoomPresentedWindow) -> Void) throws -> (LoomPresentedWindow, HostWindow) {
        let window = LoomPresentedWindow(size: CGSize(width: 320, height: 180))
        window.origin = CGPoint(x: 40, y: 30)
        change(window)
        window.orderFront(nil)
        let host = try XCTUnwrap(presenter.host(of: window))
        draw(host, 320, 180)
        return (window, host)
    }

    private func draw(_ host: HostWindow, _ width: Float, _ height: Float) { host.perform { frame(width, height, 1, 1) } }

    func testAWindowPulledPastItsLimitsComesBackWhenTheUserLetsGo() throws {
        let (window, host) = try open {
            $0.limits.maximum = CGSize(width: 640, height: 640)
            $0.limits.aspectRatio = CGSize(width: 16, height: 9)
        }
        let places = Places(), ended = expectation(description: "resized")
        LoomPresentedWindow.presenter = places
        window.onResizeEnd = { ended.fulfill() }
        for width in [500, 700, 900] as [Float] { draw(host, width, 200) }
        XCTAssertEqual(places.frames, [])
        wait(for: [ended], timeout: 5)
        XCTAssertEqual(places.frames, [CGRect(x: 40, y: 30, width: 640, height: 360)])
    }

    func testMovesAndSizesOfTheUserAreHeard() throws {
        let (window, host) = try open { _ in }
        var frames: [CGRect] = []
        window.onFrameChange = { [weak window] in window.map { frames.append($0.frame) } }
        host.moved(to: WindowPlace(frame: CGRect(x: 40, y: 30, width: 320, height: 180)))
        host.moved(to: WindowPlace(frame: CGRect(x: 90, y: 70, width: 320, height: 180)))
        draw(host, 400, 180)
        XCTAssertEqual(frames.last, CGRect(x: 90, y: 70, width: 400, height: 180))
        XCTAssertTrue(frames.contains(CGRect(x: 90, y: 70, width: 320, height: 180)))
    }

    func testAWindowOpensOnTopAndTheMainWindowCanBeRaisedAndDragged() throws {
        var asked: [String] = []
        Desktop.keepOnTop = { asked.append("\(Desktop.window.id) top \($0)") }
        Desktop.drag = { asked.append("\(Desktop.window.id) drag") }
        let (_, host) = try open { $0.staysOnTop = true }
        XCTAssertEqual(asked, ["\(host.id) top true"])
        main.staysOnTop = true
        main.drag()
        XCTAssertEqual(asked.dropFirst(), ["0 top true", "0 drag"])
    }

    func testAWindowWithoutABorderDrawsOnItsOwnAndLeavesWithTheMainOne() throws {
        let (_, focused) = try open { $0.isBorderless = true }
        let (window, host) = try open {
            $0.isBorderless = true
            $0._canBecomeKey = false
        }
        XCTAssertEqual([focused, host].map { $0.screen?.paintsBackground }, [false, false])
        Desktop.main.wasClosed?()
        XCTAssertFalse(window.isVisible)
        XCTAssertNil(presenter.host(of: window))
    }
}
#endif
