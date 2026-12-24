#if LOOM_PORTABLE
import Foundation
import LoomNavigation

public final class LoomContentsFade: LoomHostMotionPlayer {
    static let duration = 0.2
    private let start = LoomHostMotion.now()
    public private(set) var progress = 0.0

    package func advance(to time: TimeInterval) -> Bool {
        progress = min(1, max(progress, (time - start) / Self.duration))
        return progress < 1
    }
}
#endif
