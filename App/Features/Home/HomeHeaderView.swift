import NivCarMediaCore
import SwiftUI

/// The clock, in the font of the current design. Updates every minute.
/// Hidden when "הצג שעון" is off in settings.
struct HomeClock: View {
    let font: Font
    var color: Color = .primary
    var tracking: CGFloat = 0

    var body: some View {
        TimelineView(.everyMinute) { context in
            Text(context.date, format: .dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
                .font(font)
                .monospacedDigit()
                .tracking(tracking)
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                // Digits read left to right, also in Hebrew.
                .environment(\.layoutDirection, .leftToRight)
        }
        .accessibilityIdentifier("home.clock")
    }
}

/// "יום שבת, 12 בדצמבר", in Hebrew.
struct HomeDate: View {
    let font: Font
    var color: Color = .secondary

    var body: some View {
        TimelineView(.everyMinute) { context in
            Text(context.date, format: .dateTime.weekday(.wide).day().month(.wide))
                .font(font)
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
}

/// A 44 x 44 icon button for the top of the home screen (arrange, settings).
struct ThemeIconButton: View {
    let theme: AppTheme
    let systemName: String
    let label: LocalizedStringKey
    let identifier: String
    let action: () -> Void

    var body: some View {
        let style = ThemeStyle(theme)
        Button(action: action) {
            ZStack {
                switch theme {
                case .noir:
                    Color.clear
                case .grandTouring:
                    Circle().fill(Color.white.opacity(0.06))
                    Circle().strokeBorder(style.hairline, lineWidth: 1)
                case .corsa:
                    Hexagon().fill(Color(hex: "#2C2C2C"))
                    Hexagon().fill(Color(hex: "#121212")).padding(1.5)
                case .pure:
                    Color.clear
                }
                Image(systemName: systemName)
                    .font(.system(size: theme == .pure ? 20 : 18, weight: iconWeight))
                    .foregroundStyle(style.text2)
            }
            .frame(width: 44, height: theme == .corsa ? 48 : 44)
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(Text(label))
        .accessibilityIdentifier(identifier)
    }

    private var iconWeight: Font.Weight {
        switch theme {
        case .noir: .regular
        case .grandTouring: .light
        case .corsa: .bold
        case .pure: .light
        }
    }
}

/// The two buttons every design shows at the top: arrange and favorites, settings.
struct HomeTopButtons: View {
    let context: HomeLayoutContext
    let theme: AppTheme
    var arrangeSymbol = "square.grid.2x2"
    var settingsSymbol = "slider.horizontal.3"
    var spacing: CGFloat = 4

    var body: some View {
        HStack(spacing: spacing) {
            ThemeIconButton(theme: theme, systemName: arrangeSymbol, label: "סידור ומועדפים", identifier: "home.arrange", action: context.openArrange)
            ThemeIconButton(theme: theme, systemName: settingsSymbol, label: "הגדרות", identifier: "home.settings", action: context.openSettings)
        }
    }
}

/// Light press feedback for any tappable surface.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .brightness(configuration.isPressed ? 0.05 : 0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
