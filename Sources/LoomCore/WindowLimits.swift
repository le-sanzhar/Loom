import Foundation
import LoomGeometry

public struct LoomWindowLimits: Equatable {
    public var minimum = CGSize.zero
    public var maximum = CGSize(width: CGFloat.infinity, height: CGFloat.infinity)
    public var aspectRatio = CGSize.zero

    public init() {}

    public func settled(_ frame: CGRect, from start: CGRect) -> CGRect {
        let size = allowed(frame.size, from: start.size)
        let holdsRight = frame.minX != start.minX && frame.maxX == start.maxX, holdsBottom = frame.minY != start.minY && frame.maxY == start.maxY
        return CGRect(x: holdsRight ? frame.maxX - size.width : frame.minX, y: holdsBottom ? frame.maxY - size.height : frame.minY, width: size.width, height: size.height)
    }

    private func allowed(_ size: CGSize, from start: CGSize) -> CGSize {
        func clamped(_ value: CGFloat, _ least: CGFloat, _ most: CGFloat) -> CGFloat { max(least, min(most, value)) }
        guard aspectRatio.width > 0, aspectRatio.height > 0 else {
            return CGSize(width: clamped(size.width, minimum.width, maximum.width), height: clamped(size.height, minimum.height, maximum.height))
        }
        let ratio = aspectRatio.width / aspectRatio.height
        let followsWidth = abs(size.width - start.width) >= abs(size.height - start.height) * ratio
        let width = clamped(followsWidth ? size.width : size.height * ratio, max(minimum.width, minimum.height * ratio), min(maximum.width, maximum.height * ratio))
        let settled = CGSize(width: width.rounded(), height: (width / ratio).rounded())
        return abs(settled.width - size.width) <= 1 && abs(settled.height - size.height) <= 1 ? size : settled
    }
}
