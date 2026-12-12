import NivCarMediaCore
import SwiftUI

/// The full-screen background of each design. Driving tints it toward amber
/// (orange in Corsa), so the state is visible at a glance.
struct ThemeBackground: View {
    let theme: AppTheme
    var driving = false

    var body: some View {
        ZStack {
            switch theme {
            case .noir: noir
            case .grandTouring: grandTouring
            case .corsa: corsa
            case .pure: ThemeStyle(.pure).background
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.6), value: driving)
        .accessibilityHidden(true)
    }

    private var noir: some View {
        ZStack {
            Color(hex: "#040507")
            RadialGradient(
                colors: [Color(hex: "#1A1D24"), Color(hex: "#0B0D10").opacity(0.6), .clear],
                center: UnitPoint(x: 0.3, y: 0.0), startRadius: 0, endRadius: 620
            )
            RadialGradient(
                colors: [Color(hex: "#F2A43A").opacity(driving ? 0.10 : 0), .clear],
                center: .top, startRadius: 0, endRadius: 420
            )
        }
    }

    private var grandTouring: some View {
        let first = driving ? Color(hex: "#FF963C").opacity(0.26) : Color(hex: "#8C6BFF").opacity(0.30)
        let second = driving ? Color(hex: "#FFB547").opacity(0.08) : Color(hex: "#3CC8FF").opacity(0.13)
        return ZStack {
            Color(hex: "#06080F")
            RadialGradient(colors: [first, .clear], center: UnitPoint(x: -0.05, y: 0.06), startRadius: 0, endRadius: 440)
            RadialGradient(colors: [second, .clear], center: UnitPoint(x: 1.05, y: 0.45), startRadius: 0, endRadius: 400)
            AmbientStrip(driving: driving)
        }
    }

    private var corsa: some View {
        let streak = driving ? Color(hex: "#FF5A1F") : Color(hex: "#FFC400")
        return ZStack {
            Color(hex: "#050505")
            CarbonWeave()
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0.36),
                    .init(color: streak.opacity(0.06), location: 0.47),
                    .init(color: .clear, location: 0.58),
                ],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
    }
}

/// The Grand Touring ambient light: a thin glowing line along the left edge,
/// violet to cyan, amber while driving.
private struct AmbientStrip: View {
    let driving: Bool

    var body: some View {
        let colors = driving
            ? [Color.clear, Color(hex: "#FF7A30"), Color(hex: "#FFB547"), Color.clear]
            : [Color.clear, Color(hex: "#8C6BFF"), Color(hex: "#3CC8FF"), Color.clear]
        let glow = driving ? Color(hex: "#FF8C3C") : Color(hex: "#8C6BFF")
        GeometryReader { geometry in
            Capsule()
                .fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
                .frame(width: 3, height: geometry.size.height * 0.62)
                .shadow(color: glow.opacity(0.55), radius: 12)
                .shadow(color: glow.opacity(0.35), radius: 24)
                .position(x: 1.5, y: geometry.size.height * 0.42)
        }
        // The light sits on the physical left edge in both languages.
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// A fine diagonal weave, like carbon fiber, drawn once.
struct CarbonWeave: View {
    var body: some View {
        Canvas { context, size in
            let step: CGFloat = 6
            var forward = Path()
            var backward = Path()
            var x = -size.height
            while x < size.width + size.height {
                forward.move(to: CGPoint(x: x, y: 0))
                forward.addLine(to: CGPoint(x: x + size.height, y: size.height))
                backward.move(to: CGPoint(x: x, y: size.height))
                backward.addLine(to: CGPoint(x: x + size.height, y: 0))
                x += step
            }
            context.stroke(forward, with: .color(.white.opacity(0.022)), lineWidth: 1.6)
            context.stroke(backward, with: .color(.white.opacity(0.012)), lineWidth: 1.6)
        }
        .drawingGroup()
    }
}

// MARK: - Shapes used by the designs

/// A rectangle with two cut corners (top-left and bottom-right), the Corsa shape.
struct ChamferedRectangle: InsettableShape {
    var cut: CGFloat = 12
    var insetAmount: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let c = max(0, min(cut - insetAmount * 0.4, r.width / 2, r.height / 2))
        var path = Path()
        path.move(to: CGPoint(x: r.minX + c, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX, y: r.maxY - c))
        path.addLine(to: CGPoint(x: r.maxX - c, y: r.maxY))
        path.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        path.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> ChamferedRectangle {
        var copy = self
        copy.insetAmount += amount
        return copy
    }
}

/// A forward-leaning parallelogram, the Corsa navigation button.
struct Parallelogram: InsettableShape {
    /// Horizontal shift of the top edge, as a fraction of the height.
    var lean: CGFloat = 0.25
    var insetAmount: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let shift = r.height * lean
        var path = Path()
        path.move(to: CGPoint(x: r.minX + shift, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX - shift, y: r.maxY))
        path.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> Parallelogram {
        var copy = self
        copy.insetAmount += amount
        return copy
    }
}

/// A flat-topped hexagon outline, the Corsa icon button.
struct Hexagon: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.25))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.75))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.75))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.25))
        path.closeSubpath()
        return path
    }
}

/// Diagonal warning stripes, used on locked Corsa tiles and the DRIVE strip.
struct HazardStripes: View {
    var color: Color
    var spacing: CGFloat = 16

    var body: some View {
        Canvas { context, size in
            var path = Path()
            var x = -size.height
            while x < size.width {
                path.move(to: CGPoint(x: x, y: size.height))
                path.addLine(to: CGPoint(x: x + size.height, y: 0))
                path.addLine(to: CGPoint(x: x + size.height + spacing / 2, y: 0))
                path.addLine(to: CGPoint(x: x + spacing / 2, y: size.height))
                path.closeSubpath()
                x += spacing
            }
            context.fill(path, with: .color(color))
        }
        .accessibilityHidden(true)
    }
}
