import LoomCore
import XCTest

final class WindowLimitsTests: XCTestCase {
    private let start = CGRect(x: 100, y: 50, width: 300, height: 200)

    private func limits(_ minimum: CGSize = .zero, _ maximum: CGSize? = nil, ratio: CGSize = .zero) -> LoomWindowLimits {
        var limits = LoomWindowLimits()
        (limits.minimum, limits.aspectRatio) = (minimum, ratio)
        if let maximum { limits.maximum = maximum }
        return limits
    }

    func testAWindowWithoutLimitsKeepsTheSizeOfTheUser() {
        for frame in [CGRect(x: 0, y: 0, width: 5000, height: 1), CGRect(x: 100, y: 50, width: 1, height: 4000)] {
            XCTAssertEqual(LoomWindowLimits().settled(frame, from: start), frame)
        }
    }

    func testEachSideStaysBetweenItsLimits() {
        let limits = limits(CGSize(width: 250, height: 200), CGSize(width: 1000, height: 900))
        XCTAssertEqual(limits.settled(CGRect(x: 100, y: 50, width: 120, height: 1200), from: start), CGRect(x: 100, y: 50, width: 250, height: 900))
        XCTAssertEqual(limits.settled(CGRect(x: 100, y: 50, width: 1200, height: 90), from: start), CGRect(x: 100, y: 50, width: 1000, height: 200))
        XCTAssertEqual(limits.settled(start, from: start), start)
    }

    func testTheEdgeThatTheUserDidNotPullStays() {
        let limits = limits(CGSize(width: 250, height: 150))
        XCTAssertEqual(limits.settled(CGRect(x: 300, y: 50, width: 100, height: 200), from: start), CGRect(x: 150, y: 50, width: 250, height: 200))
        XCTAssertEqual(limits.settled(CGRect(x: 100, y: 200, width: 300, height: 50), from: start), CGRect(x: 100, y: 100, width: 300, height: 150))
        XCTAssertEqual(limits.settled(CGRect(x: 20, y: 90, width: 100, height: 50), from: start), CGRect(x: 20, y: 90, width: 250, height: 150))
    }

    func testTheProportionsFollowTheSideThatChangedMost() {
        let limits = limits(ratio: CGSize(width: 16, height: 9)), start = CGRect(x: 0, y: 0, width: 320, height: 180)
        XCTAssertEqual(limits.settled(CGRect(x: 0, y: 0, width: 640, height: 180), from: start).size, CGSize(width: 640, height: 360))
        XCTAssertEqual(limits.settled(CGRect(x: 0, y: 0, width: 320, height: 90), from: start).size, CGSize(width: 160, height: 90))
        XCTAssertEqual(limits.settled(CGRect(x: 0, y: 0, width: 640, height: 200), from: start).size, CGSize(width: 640, height: 360))
    }

    func testTheLimitsKeepTheProportions() {
        let limits = limits(CGSize(width: 100, height: 100), CGSize(width: 400, height: 400), ratio: CGSize(width: 2, height: 1)), start = CGRect(x: 0, y: 0, width: 300, height: 150)
        XCTAssertEqual(limits.settled(CGRect(x: 0, y: 0, width: 700, height: 200), from: start).size, CGSize(width: 400, height: 200))
        XCTAssertEqual(limits.settled(CGRect(x: 0, y: 0, width: 60, height: 100), from: start).size, CGSize(width: 200, height: 100))
    }

    func testASettledSizeIsNotCorrectedAgain() {
        let limits = limits(ratio: CGSize(width: 16, height: 9)), start = CGRect(x: 0, y: 0, width: 320, height: 180)
        for width in 100 ... 700 {
            let once = limits.settled(CGRect(x: 0, y: 0, width: CGFloat(width), height: 180), from: start)
            XCTAssertEqual(limits.settled(once, from: start), once)
            XCTAssertEqual(limits.settled(once, from: once), once)
        }
    }
}
