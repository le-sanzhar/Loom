#if LOOM_PORTABLE
import Foundation
import LoomCompiler
import LoomCore
@testable import LoomNavigation
@_spi(LoomDesktop) @testable import LoomUI
import XCTest

final class PortableWindowsTests: XCTestCase {
    private final class Presenter: LoomWindowPresenter {
        var log: [String] = []
        func present(_ window: LoomPresentedWindow) { log.append("present \(window.name)") }
        func withdraw(_ window: LoomPresentedWindow) { log.append("withdraw \(window.name)") }
        func activate(_ window: LoomPresentedWindow) { log.append("activate \(window.name)") }
        func place(_ window: LoomPresentedWindow, _ frame: CGRect) { log.append("place \(Int(frame.minX)) \(Int(frame.width))") }
        func setFullScreen(_ window: LoomPresentedWindow, _ full: Bool) { log.append("full \(full)") }
        func setTitle(_ window: LoomPresentedWindow, _ title: String) { log.append("title \(title)") }
        func setOnTop(_ window: LoomPresentedWindow, _ onTop: Bool) { log.append("top \(onTop)") }
        func drag(_ window: LoomPresentedWindow) { log.append("drag") }
    }

    private final class Window: LoomPresentedWindow {
        var seen: [String] = []
        override func shownChanged(_ shown: Bool) { seen.append(shown ? "shown" : "hidden") }
        override func fullScreenChanged(_ full: Bool) { seen.append("full \(full)") }
        override func willClose() { seen.append("closing") }
    }

    private let presenter = Presenter()
    private let window = Window(size: CGSize(width: 200, height: 100))

    override func setUp() { LoomPresentedWindow.presenter = presenter }
    override func tearDown() { LoomPresentedWindow.presenter = nil }

    func testAWindowTellsItsPresenterWhatToShow() {
        window.name = "Sample"
        window.isKeyWindow = false
        window._canBecomeKey = false
        window.makeKeyAndOrderFront(nil)
        XCTAssertFalse(window.isKeyWindow)
        window._canBecomeKey = true
        window.makeKeyAndOrderFront(nil)
        XCTAssertTrue(window.isKeyWindow)
        window.title = "Title"
        window.setFrameOrigin(CGPoint(x: 5, y: 6))
        window.slide(by: CGSize(width: 10, height: 0))
        window.toggleFullScreen(nil)
        window.orderOut(nil)
        XCTAssertEqual(presenter.log, ["present Sample", "present Sample", "activate Sample", "title Title", "place 5 200", "place 15 200", "full true", "withdraw Sample"])
        XCTAssertEqual(window.seen, ["shown", "shown", "full true", "hidden"])
        XCTAssertFalse(window.isVisible)
    }

    func testAWindowThatRefusesToCloseStays() {
        window.closeInterceptor = { true }
        window.close()
        XCTAssertEqual(window.seen, [])
        window.closeInterceptor = nil
        window.close()
        XCTAssertEqual(window.seen, ["closing", "hidden"])
    }

    func testTheSystemClosesAndTurnsAWindowWithoutBeingAskedBack() {
        window.closeInterceptor = { true }
        window.turned(fullScreen: true)
        window.turned(fullScreen: true)
        window.closedBySystem()
        window.closedBySystem()
        XCTAssertEqual(presenter.log, [])
        XCTAssertEqual(window.seen, ["full true", "closing", "hidden"])
        XCTAssertFalse(window.isVisible)
    }

    func testAWindowResizedPastItsLimitsAsksForTheNearestAllowedSizeOnce() {
        var changes = 0, ends = 0
        (window.onFrameChange, window.onResizeEnd) = ({ changes += 1 }, { ends += 1 })
        window.limits.maximum = CGSize(width: 400, height: 400)
        window.limits.aspectRatio = CGSize(width: 2, height: 1)
        func resize(_ width: CGFloat, _ height: CGFloat) {
            window.root.frame.size = CGSize(width: width, height: height)
            window.resizedBySystem()
            window.resizeEnded()
        }
        resize(700, 200)
        XCTAssertEqual(presenter.log, ["place 0 400"])
        XCTAssertEqual([changes, ends], [1, 1])
        resize(400, 200)
        XCTAssertEqual(presenter.log, ["place 0 400"])
        XCTAssertEqual([changes, ends], [2, 1])
        resize(300, 200)
        XCTAssertEqual(presenter.log, ["place 0 400", "place 0 300"])
    }

    func testAWindowThatTheSystemKeepsTooLargeIsNotAskedForever() {
        window.limits.maximum = CGSize(width: 100, height: 100)
        for width in [300, 301] as [CGFloat] {
            window.root.frame.size.width = width
            window.resizeEnded()
        }
        XCTAssertEqual(presenter.log, ["place 0 100"])
    }

    func testAFullScreenWindowKeepsItsSize() {
        window.limits.maximum = CGSize(width: 100, height: 100)
        window.turned(fullScreen: true)
        window.root.frame.size.width = 900
        window.resizeEnded()
        XCTAssertEqual(presenter.log, [])
    }

    func testAWindowMovedByTheUserHoldsItsNewEdges() {
        window.setFrame(CGRect(x: 10, y: 10, width: 200, height: 100), display: true)
        window.limits.minimum = CGSize(width: 150, height: 50)
        window.origin = CGPoint(x: 60, y: 10)
        window.movedBySystem()
        window.frame = CGRect(x: 160, y: 10, width: 100, height: 100)
        window.resizeEnded()
        XCTAssertEqual(presenter.log, ["place 10 200", "place 110 150"])
    }

    func testTheAppSizesAWindowWithoutLimitsAndHearsIt() {
        var frames: [CGRect] = []
        window.onFrameChange = { [weak window] in window.map { frames.append($0.frame) } }
        window.limits.minimum = CGSize(width: 150, height: 50)
        let small = CGRect(x: 1, y: 2, width: 30, height: 20)
        window.setFrame(small, display: true)
        window.setFrame(small, display: true)
        XCTAssertEqual(frames, [small])
    }

    func testAWindowIsDraggedAndKeptOnTop() {
        window.staysOnTop = true
        window.staysOnTop = true
        window.drag()
        window.staysOnTop = false
        XCTAssertEqual(presenter.log, ["top true", "drag", "top false"])
    }

    func testContentFillsTheWindowAndFollowsItsSize() {
        let first = LoomHostView(frame: .zero), second = LoomHostView(frame: .zero)
        window.fill(with: first)
        window.fill(with: second)
        XCTAssertNil(first.superview)
        window.setFrame(CGRect(x: 0, y: 0, width: 320, height: 240), display: true)
        XCTAssertEqual(second.frame, CGRect(x: 0, y: 0, width: 320, height: 240))
    }

    func testAPopoverSurfaceGivesTheViewBackAsItWas() throws {
        let view = LoomHostView(frame: CGRect(x: 1, y: 2, width: 3, height: 4))
        (view.cornerRadius, view.masksToBounds, view.autoresizingMask) = (2, false, .width)
        let surface = LoomPopoverSurface(view, in: window.root, frame: CGRect(x: 10, y: 10, width: 50, height: 40), corner: 8, background: .white)
        XCTAssertTrue(view.superview === window.root)
        XCTAssertEqual(view.frame, CGRect(x: 10, y: 10, width: 50, height: 40))
        XCTAssertEqual(view.cornerRadius, 8)
        XCTAssertEqual(view.backgroundColor, .white)
        surface.move(to: CGRect(x: 20, y: 30, width: 60, height: 40), corner: 8)
        let shade = try XCTUnwrap(window.root.subviews.first as? LoomLayerView)
        XCTAssertTrue(shade.hosted is LoomMenuShadowLayer && shade.isEventLess)
        XCTAssertEqual([shade.frame, view.frame], [CGRect](repeating: CGRect(x: 20, y: 30, width: 60, height: 40), count: 2))
        surface.appear(.classic, from: .zero, of: window.root) { _ in }
        XCTAssertEqual(view.alphaValue, 1)
        surface.remove()
        XCTAssertTrue(view.superview == nil && window.root.subviews.isEmpty)
        XCTAssertEqual(view.frame, CGRect(x: 1, y: 2, width: 3, height: 4))
        XCTAssertEqual(view.cornerRadius, 2)
        XCTAssertFalse(view.masksToBounds)
        XCTAssertEqual(view.backgroundColor.alpha, 0)
    }

    func testAFloatingPictureLeavesWithItsOwner() throws {
        let image = try XCTUnwrap(LoomBitmap.image([0, 0, 0, 0], width: 1, height: 1, bytesPerRow: 4, space: LoomRasterSpace.sRGB))
        var picture: LoomFloatingPicture? = LoomFloatingPicture(image, frame: CGRect(x: 0, y: 0, width: 10, height: 10), in: window)
        XCTAssertEqual(window.root.subviews.count, 1)
        picture?.move(to: CGRect(x: 5, y: 5, width: 10, height: 10), alpha: 0.5)
        XCTAssertEqual(picture?.shown.frame.origin, CGPoint(x: 5, y: 5))
        XCTAssertEqual(picture?.shown.alpha, 0.5)
        picture = nil
        XCTAssertEqual(window.root.subviews.count, 0)
    }

    func testAPictureLayerReportsItsSizeOnce() throws {
        var sizes: [CGSize] = []
        let layer = LoomPictureLayer { sizes.append($0) }
        let view = LoomView(document: try LoomCompiler.compile("Rect()"), context: LoomUIContext(theme: .light, localize: { $0 }), trust: .app), element = try XCTUnwrap(view.runtime.root)
        for _ in 0 ..< 2 { layer.update(element, size: CGSize(width: 20, height: 10), scale: 2, space: LoomColorSpace(name: LoomColorSpace.sRGB)!, theme: .light) }
        XCTAssertEqual(sizes, [CGSize(width: 20, height: 10)])
        layer.fadeOut(duration: 1, animated: false)
        XCTAssertEqual(layer.layer.opacity, 0)
    }

    func testHoverReportsPointsInTheViewAndItsEnd() {
        let view = LoomHostView(frame: CGRect(x: 10, y: 10, width: 20, height: 20))
        window.root.addSubview(view)
        var points: [CGPoint?] = [], left = 0
        let monitor = view.trackHover(moved: { points.append($0) }, exited: { left += 1 })
        for x in [CGFloat(5), 15, 20, 60, 70] { _ = window.send(HostEvent(.moved, in: window, at: CGPoint(x: x, y: 15))) }
        XCTAssertEqual(points, [CGPoint(x: 5, y: 5), CGPoint(x: 10, y: 5), nil])
        XCTAssertEqual(left, 1)
        monitor.cancel()
        _ = window.send(HostEvent(.moved, in: window, at: CGPoint(x: 15, y: 15)))
        XCTAssertEqual(points.count, 3)
    }

    func testAForwardedEventAnswersLikeItsSource() {
        let source = HostEvent(.keyDown, in: window, at: CGPoint(x: 3, y: 4), key: 36, characters: "\r", modifiers: .shift), event = LoomForwardedEvent(source)
        XCTAssertEqual(event.eventKind, .keyDown)
        XCTAssertTrue(event.eventWindow === window)
        XCTAssertEqual(event.keyCode, 36)
        XCTAssertEqual(event.characters, "\r")
        XCTAssertEqual(event.eventModifiers, .shift)
        XCTAssertEqual(event.locationInWindow, CGPoint(x: 3, y: 4))
    }
}
#endif
