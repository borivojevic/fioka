import CoreGraphics
import Foundation

/// The drawer's measurements, in points.
public enum DrawerMetrics {
    public static let width: CGFloat = 352
    public static let maxHeight: CGFloat = 706
    /// The curves where the drawer meets the screen's edge.
    public static let innerCorner: CGFloat = 28
    public static let outerCorner: CGFloat = 30
    /// What's left on the edge when the drawer is closed.
    public static let handle = CGSize(width: 7, height: 130)
    /// Room for the spring to overshoot without being cut off.
    public static let overshoot: CGFloat = 40

    public static func height(on visible: CGRect) -> CGFloat {
        min(maxHeight, visible.height - 2 * innerCorner - 24)
    }

    /// The window that holds the drawer: at the left edge of the screen, centered in the space below the menu bar.
    public static func window(screen: CGRect, visible: CGRect) -> CGRect {
        let height = height(on: visible) + 2 * innerCorner
        return CGRect(x: screen.minX, y: (visible.midY - height / 2).rounded(), width: width + overshoot, height: height)
    }
}

public enum ScreenEdge {
    /// The screen whose left edge the pointer is pushed against, level with the drawer.
    /// An edge shared with another screen doesn't count: the pointer is only passing through.
    public static func screen(touchedBy pointer: CGPoint, screens: [(frame: CGRect, visible: CGRect)]) -> Int? {
        screens.firstIndex { screen in
            let window = DrawerMetrics.window(screen: screen.frame, visible: screen.visible)
            guard abs(pointer.x - screen.frame.minX) < 1.5,
                  (window.minY...window.maxY).contains(pointer.y) else { return false }
            let beyond = CGPoint(x: screen.frame.minX - 2, y: pointer.y)
            return !screens.contains { $0.frame.contains(beyond) }
        }
    }
}
