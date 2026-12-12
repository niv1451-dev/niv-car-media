import NivCarMediaCore
import SwiftUI

/// "בחירת עיצוב": the four designs, each with a live preview of the real home
/// screen. The choice applies at once to the whole app and is saved.
/// A design only changes how things look: safety and services stay the same.
struct ThemePickerView: View {
    @Bindable var model: HomeViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var columns: [GridItem] {
        let minimum: CGFloat = horizontalSizeClass == .regular ? 200 : 150
        return [GridItem(.adaptive(minimum: minimum), spacing: 14, alignment: .top)]
    }

    var body: some View {
        let style = ThemeStyle(model.theme)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("העיצוב משנה רק את המראה. השירותים, המועדפים ומנגנוני הבטיחות זהים בכל ארבעת העיצובים.")
                    .font(.footnote)
                    .foregroundStyle(style.text2)
                    .fixedSize(horizontal: false, vertical: true)

                LazyVGrid(columns: columns, spacing: 18) {
                    ForEach(AppTheme.allCases) { theme in
                        ThemeCard(theme: theme, isSelected: model.theme == theme, model: model) {
                            model.theme = theme
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background { ThemeBackground(theme: model.theme) }
        .navigationTitle("בחירת עיצוב")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.smooth(duration: 0.3), value: model.theme)
    }
}

private struct ThemeCard: View {
    let theme: AppTheme
    let isSelected: Bool
    let model: HomeViewModel
    let action: () -> Void

    var body: some View {
        let style = ThemeStyle(theme)
        let current = ThemeStyle(model.theme)
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                ThemePreview(theme: theme, model: model)
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(isSelected ? style.accent : Color.white.opacity(0.12), lineWidth: isSelected ? 2.5 : 1)
                    }
                    .overlay(alignment: .topTrailing) {
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(style.onAccent)
                                .frame(width: 28, height: 28)
                                .background(style.accent, in: .circle)
                                .padding(8)
                        }
                    }

                HStack(spacing: 6) {
                    Text(verbatim: "\(style.number)")
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(style.accent)
                    Text(verbatim: style.name)
                        .font(.headline)
                        .foregroundStyle(current.text)
                        .environment(\.layoutDirection, .leftToRight)
                    if theme == .default {
                        Text("ברירת מחדל")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(current.text3)
                    }
                }
                Text(verbatim: style.tagline)
                    .font(.caption)
                    .foregroundStyle(current.text2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "עיצוב \(style.number), \(style.name). \(style.tagline)"))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("theme.\(theme.rawValue)")
    }
}

/// The real home layout of a design, scaled down and not interactive.
private struct ThemePreview: View {
    let theme: AppTheme
    let model: HomeViewModel

    private let canvas = CGSize(width: 390, height: 700)

    var body: some View {
        Color.clear
            .aspectRatio(canvas.width / canvas.height, contentMode: .fit)
            .overlay {
                GeometryReader { geometry in
                    let scale = geometry.size.width / canvas.width
                    ThemeHomeLayout(
                        theme: theme,
                        context: HomeLayoutContext(model: model, openSettings: {}, openArrange: {})
                    )
                    .frame(width: canvas.width, height: canvas.height)
                    .scaleEffect(scale)
                    .frame(width: geometry.size.width, height: geometry.size.height)
                }
            }
            .clipShape(.rect(cornerRadius: 18, style: .continuous))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
