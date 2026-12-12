import NivCarMediaCore
import SwiftUI

/// Colors and type for one of the four designs.
///
/// The screens every design styles the same way (settings, arrange, the
/// driving-safety sheet, the theme picker) read these tokens. Each home
/// layout in Features/Home/Layouts adds its own details on top.
/// Designs only draw: no token or layout decides what may open.
struct ThemeStyle {
    let theme: AppTheme

    init(_ theme: AppTheme) {
        self.theme = theme
    }

    // MARK: Names

    var number: Int {
        switch theme {
        case .noir: 1
        case .grandTouring: 2
        case .corsa: 3
        case .pure: 4
        }
    }

    var name: String {
        switch theme {
        case .noir: "Noir"
        case .grandTouring: "Grand Touring"
        case .corsa: "Corsa"
        case .pure: "Pure"
        }
    }

    var tagline: String {
        switch theme {
        case .noir: "לילה ושמפניה. שחור עמוק ושקט"
        case .grandTouring: "יוקרה גרמנית, זכוכית ותאורת אווירה"
        case .corsa: "ספורט: חד, מהיר ואגרסיבי"
        case .pure: "טכנולוגי: נקי, שטוח ומינימליסטי"
        }
    }

    // MARK: Colors

    var background: Color {
        switch theme {
        case .noir: Color(hex: "#040507")
        case .grandTouring: Color(hex: "#06080F")
        case .corsa: Color(hex: "#050505")
        case .pure: Color(hex: "#0E0F11")
        }
    }

    /// Cards, rows and modules.
    var surface: Color {
        switch theme {
        case .noir: Color(hex: "#111419")
        case .grandTouring: Color(hex: "#121522")
        case .corsa: Color(hex: "#141414")
        case .pure: Color(hex: "#18191C")
        }
    }

    var surfaceStrong: Color {
        switch theme {
        case .noir: Color(hex: "#1A1D23")
        case .grandTouring: Color(hex: "#1B1F2E")
        case .corsa: Color(hex: "#1E1E1E")
        case .pure: Color(hex: "#222428")
        }
    }

    var hairline: Color {
        switch theme {
        case .noir: Color.white.opacity(0.09)
        case .grandTouring: Color.white.opacity(0.12)
        case .corsa: Color(hex: "#2C2C2C")
        case .pure: Color(hex: "#2A2C31")
        }
    }

    var text: Color {
        switch theme {
        case .noir: Color(hex: "#F3F4F6")
        case .grandTouring: Color(hex: "#EEF1F8")
        case .corsa: Color(hex: "#F5F5F5")
        case .pure: Color(hex: "#F2F3F5")
        }
    }

    var text2: Color {
        switch theme {
        case .noir: Color(hex: "#A6ADB8")
        case .grandTouring: Color(hex: "#A3ACC0")
        case .corsa: Color(hex: "#A8A8A8")
        case .pure: Color(hex: "#9095A0")
        }
    }

    /// Tertiary text: labels and hints, still readable on the background.
    var text3: Color {
        switch theme {
        case .noir: Color(hex: "#79818D")
        case .grandTouring: Color(hex: "#737D98")
        case .corsa: Color(hex: "#767676")
        case .pure: Color(hex: "#6C717C")
        }
    }

    var accent: Color {
        switch theme {
        case .noir: Color(hex: "#D8B878")
        case .grandTouring: Color(hex: "#9C82FF")
        case .corsa: Color(hex: "#FFC400")
        case .pure: Color(hex: "#3E7BFA")
        }
    }

    /// The second accent of the Grand Touring ambient light.
    var accent2: Color {
        switch theme {
        case .grandTouring: Color(hex: "#3CC8FF")
        default: accent
        }
    }

    /// Text and icons drawn on an accent fill.
    var onAccent: Color {
        switch theme {
        case .noir, .corsa: Color(hex: "#0A0A0A")
        case .grandTouring, .pure: .white
        }
    }

    /// Driving, locked and warning states.
    var caution: Color {
        switch theme {
        case .noir: Color(hex: "#F2A43A")
        case .grandTouring: Color(hex: "#FFB547")
        case .corsa: Color(hex: "#FF5A1F")
        case .pure: Color(hex: "#F5A524")
        }
    }

    var favorite: Color {
        switch theme {
        case .noir: accent
        case .grandTouring: Color(hex: "#C9B8FF")
        case .corsa: accent
        case .pure: accent
        }
    }

    var cornerRadius: CGFloat {
        switch theme {
        case .noir: 22
        case .grandTouring: 26
        case .corsa: 4
        case .pure: 20
        }
    }

    // MARK: Type

    /// Large numbers: the clock.
    func display(_ size: CGFloat) -> Font {
        switch theme {
        case .noir: .system(size: size, weight: .thin)
        case .grandTouring: .system(size: size, weight: .regular, design: .serif)
        case .corsa: .system(size: size, weight: .semibold).width(.condensed).italic()
        case .pure: .system(size: size, weight: .ultraLight)
        }
    }

    /// Hebrew headings in the design's voice.
    func heading(_ style: Font.TextStyle) -> Font {
        switch theme {
        case .noir: .system(style, weight: .semibold)
        case .grandTouring: AppFonts.hebrewSerif(style)
        case .corsa: .system(style, weight: .heavy)
        case .pure: .system(style, weight: .medium)
        }
    }

    /// Body text and labels.
    func body(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, weight: weight)
    }
}

/// Bundled fonts. If a font fails to load, SwiftUI falls back to the system font.
enum AppFonts {
    /// Frank Ruhl Libre (SIL Open Font License 1.1), bundled for Hebrew serif
    /// headings in design 2. A variable font (weights 300-900), listed under
    /// UIAppFonts in project.yml. License: App/Resources/Fonts/OFL.txt.
    static let frankRuhlName = "FrankRuhlLibre-Regular"

    static func hebrewSerif(_ style: Font.TextStyle) -> Font {
        .custom(frankRuhlName, size: baseSize(style), relativeTo: style)
    }

    static func hebrewSerif(size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(frankRuhlName, size: size, relativeTo: style)
    }

    /// Point sizes of the iOS text styles at the default text size.
    private static func baseSize(_ style: Font.TextStyle) -> CGFloat {
        switch style {
        case .largeTitle: 34
        case .title: 28
        case .title2: 22
        case .title3: 20
        case .headline, .body: 17
        case .callout: 16
        case .subheadline: 15
        case .footnote: 13
        case .caption: 12
        case .caption2: 11
        default: 17
        }
    }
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
