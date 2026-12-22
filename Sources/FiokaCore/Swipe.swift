import CoreGraphics
import Foundation

/// Turns two-finger scroll events into moves between Spaces, and leaves up-and-down scrolling alone.
public struct SwipeTracker: Sendable {
    public enum Phase: Sendable { case began, changed, ended, cancelled, momentum, other }

    public enum Action: Equatable, Sendable {
        /// Not a sideways swipe: let the list scroll.
        case pass
        /// The fingers have moved the Spaces this far.
        case drag(CGFloat)
        /// The fingers lifted: move by -1, 0 or 1 Spaces.
        case settle(Int)
        /// Sideways momentum after a swipe has been settled: ignore it.
        case swallow
    }

    private enum Axis { case sideways, vertical }

    private var axis: Axis?
    private var x: CGFloat = 0
    private var y: CGFloat = 0
    private var lastStep: CGFloat = 0

    public init() {}

    public mutating func handle(dx: CGFloat, dy: CGFloat, phase: Phase, width: CGFloat) -> Action {
        switch phase {
        case .began:
            (axis, x, y, lastStep) = (nil, 0, 0, 0)
            return track(dx: dx, dy: dy)
        case .changed:
            return track(dx: dx, dy: dy)
        case .ended, .cancelled:
            guard axis == .sideways else { return .pass }
            let farEnough = abs(x) > width * 0.25
            let flicked = abs(lastStep) > 12 && lastStep * x > 0
            guard phase == .ended, farEnough || flicked else { return .settle(0) }
            return .settle(x < 0 ? 1 : -1)
        case .momentum:
            return axis == .sideways ? .swallow : .pass
        case .other:
            return .pass
        }
    }

    private mutating func track(dx: CGFloat, dy: CGFloat) -> Action {
        x += dx
        y += dy
        if axis == nil, abs(x) + abs(y) > 3 { axis = abs(x) > abs(y) ? .sideways : .vertical }
        guard axis == .sideways else { return .pass }
        if dx != 0 { lastStep = dx }
        return .drag(x)
    }

    /// Pulling past the first or last Space gives way a little, then resists.
    public static func resisted(_ offset: CGFloat, index: Int, count: Int) -> CGFloat {
        let pastStart = index == 0 && offset > 0
        let pastEnd = index == count - 1 && offset < 0
        return pastStart || pastEnd ? offset * 0.22 : offset
    }
}
