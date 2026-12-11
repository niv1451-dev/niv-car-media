import NivCarMediaCore
import SwiftUI

/// Design tokens. Values match the live web app (niv-car-media.vercel.app v2.1)
/// so both products feel like one brand.
enum Theme {
    static let background = Color(hex: "#080D18")
    static let backgroundMid = Color(hex: "#0A1220")
    static let backgroundGlow = Color(hex: "#20375B")
    static let panel = Color(hex: "#111D30")
    static let line = Color(hex: "#263750")
    static let tileTop = Color(hex: "#15243A")
    static let tileBottom = Color(hex: "#0E192A")
    static let tileStroke = Color(hex: "#293A54")
    static let textPrimary = Color(hex: "#F5F8FF")
    static let textMuted = Color(hex: "#91A3BD")
    static let textFaint = Color(hex: "#647894")
    static let accent = Color(hex: "#75A0FF")
    static let accentSoft = Color(hex: "#91B2FF")
    static let favorite = Color(hex: "#FFD36B")
    static let markTop = Color(hex: "#8BB4FF")
    static let markBottom = Color(hex: "#365ECB")

    static let tileCornerRadius: CGFloat = 22
}

extension Color {
    init(_ rgba: RGBAColor) {
        self.init(.sRGB, red: rgba.red, green: rgba.green, blue: rgba.blue, opacity: rgba.alpha)
    }

    /// For design-token constants only. An invalid value shows as magenta so it is obvious.
    init(hex: String) {
        self.init(RGBAColor(hex: hex) ?? RGBAColor(red: 1, green: 0, blue: 1))
    }
}

/// Full-screen dark gradient used behind every screen.
struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Theme.background, Theme.backgroundMid, Theme.background],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [Theme.backgroundGlow, .clear],
                center: .top,
                startRadius: 0,
                endRadius: 420
            )
        }
        .ignoresSafeArea()
    }
}
