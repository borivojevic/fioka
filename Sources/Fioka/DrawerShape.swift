import FiokaCore
import SwiftUI

/// The black silhouette. It grows out of the screen's edge instead of sliding in: a small handle when closed,
/// the whole drawer when open, with curves that keep it looking like part of the bezel all the way.
struct DrawerShape: Shape {
    /// 0 is closed, 1 is open. The spring takes it slightly past 1.
    var openness: CGFloat
    var handleWidth: CGFloat

    var animatableData: CGFloat {
        get { openness }
        set { openness = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let open = max(0, openness)
        let width = handleWidth + (DrawerMetrics.width - handleWidth) * open
        guard width > 0.5 else { return Path() }

        // The height runs ahead of the width, so it reads as something opening and not as a box growing.
        let full = rect.height - 2 * DrawerMetrics.innerCorner
        let lead = 1 - pow(1 - min(open, 1), 2)
        let height = DrawerMetrics.handle.height + (full - DrawerMetrics.handle.height) * lead
        let outer = min(DrawerMetrics.outerCorner, width / 2)
        let inner = min(DrawerMetrics.innerCorner, width - outer) // never into the outer corner while it's narrow
        let (left, right) = (rect.minX, rect.minX + width)
        let (top, bottom) = (rect.midY - height / 2, rect.midY + height / 2)

        var path = Path()
        path.move(to: CGPoint(x: left, y: top - inner))
        path.addQuadCurve(to: CGPoint(x: left + inner, y: top), control: CGPoint(x: left, y: top))
        path.addArc(tangent1End: CGPoint(x: right, y: top), tangent2End: CGPoint(x: right, y: bottom), radius: outer)
        path.addArc(tangent1End: CGPoint(x: right, y: bottom), tangent2End: CGPoint(x: left, y: bottom), radius: outer)
        path.addLine(to: CGPoint(x: left + inner, y: bottom))
        path.addQuadCurve(to: CGPoint(x: left, y: bottom + inner), control: CGPoint(x: left, y: bottom))
        path.closeSubpath()
        return path
    }
}
