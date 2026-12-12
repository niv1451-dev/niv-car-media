import NivCarMediaCore
import SwiftUI
import UIKit

/// The symbol of a service, drawn with SF Symbols or short text ("N", "13").
///
/// These are neutral glyphs, not official logos. If the asset catalog ever
/// contains an image named `brand.logoAssetName` (for example `logo.waze`),
/// `ThemedServiceIcon` shows it instead. Only add official logos after
/// checking each brand's guidelines (App Review 4.1(c) and 5.2.1).
struct ServiceGlyph: View {
    enum Variant {
        /// Solid symbols (designs 1-3).
        case filled
        /// Thin outline symbols (design 4).
        case outline
    }

    let service: MediaService
    var size: CGFloat
    var variant: Variant = .filled
    var weight: Font.Weight = .semibold
    var condensedText = false
    var color: Color

    var body: some View {
        content
            .foregroundStyle(color)
            .frame(width: size * 1.3, height: size * 1.3)
            // Icons must never mirror in RTL (a mirrored "play" or "N" looks wrong).
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var content: some View {
        switch service.brand.glyph {
        case let .symbol(name):
            Image(systemName: symbolName(for: name))
                .font(.system(size: size, weight: weight))
        case let .text(text):
            Text(verbatim: text)
                .font(textFont)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .fixedSize()
        }
    }

    private var textFont: Font {
        let textWeight: Font.Weight = variant == .outline ? .light : (weight == .semibold ? .bold : weight)
        let base = Font.system(size: size * 1.05, weight: textWeight, design: condensedText ? .default : .rounded)
        return condensedText ? base.width(.condensed) : base
    }

    /// Maps the catalog's symbol to the variant each design uses.
    private func symbolName(for name: String) -> String {
        switch (name, variant) {
        case ("play.fill", .filled): "play.rectangle.fill"
        case ("play.fill", .outline): "play.rectangle"
        case ("location.north.fill", .outline): "location.north"
        case ("mappin.and.ellipse", .filled): "mappin"
        default: name
        }
    }
}

/// A service icon in the shape language of a design. Used where services are
/// listed outside the home screen (arrange, safety sheet) and by layouts.
struct ThemedServiceIcon: View {
    let service: MediaService
    let theme: AppTheme
    var size: CGFloat = 40

    private var brand: Color { Color(service.brand.glow) }

    var body: some View {
        Group {
            if let logo = UIImage(named: service.brand.logoAssetName) {
                Image(uiImage: logo)
                    .resizable()
                    .scaledToFit()
                    .padding(size * 0.16)
                    .frame(width: size, height: size)
                    .background(Color(service.brand.background), in: .rect(cornerRadius: size * 0.28, style: .continuous))
            } else {
                switch theme {
                case .noir: noir
                case .grandTouring: jewel
                case .corsa: chamfer
                case .pure: outline
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var noir: some View {
        ZStack(alignment: .bottom) {
            Circle()
                .fill(RadialGradient(
                    colors: [Color(hex: "#262A32"), Color(hex: "#14161B"), Color(hex: "#0E1014")],
                    center: UnitPoint(x: 0.5, y: 0.28), startRadius: 0, endRadius: size * 0.62
                ))
                .overlay { Circle().strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75) }
            ServiceGlyph(service: service, size: size * 0.4, color: ThemeStyle(.noir).text)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Capsule()
                .fill(brand)
                .frame(width: size * 0.19, height: max(1.5, size * 0.032))
                .padding(.bottom, size * 0.11)
        }
        .frame(width: size, height: size)
    }

    private var jewel: some View {
        RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
            .fill(LinearGradient(colors: [Color(hex: "#2B303C"), Color(hex: "#12151C")], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay {
                RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [Color.white.opacity(0.22), Color.white.opacity(0.05)], startPoint: .top, endPoint: .bottom), lineWidth: 0.8)
            }
            .overlay { ServiceGlyph(service: service, size: size * 0.46, color: brand) }
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(0.4), radius: 7, y: 5)
    }

    private var chamfer: some View {
        ChamferedRectangle(cut: size * 0.22)
            .fill(Color(hex: "#1A1A1A"))
            .overlay { ChamferedRectangle(cut: size * 0.22).strokeBorder(Color(hex: "#2E2E2E"), lineWidth: 1) }
            .overlay(alignment: .trailing) {
                Rectangle().fill(brand).frame(width: max(2, size * 0.08))
            }
            .overlay { ServiceGlyph(service: service, size: size * 0.44, weight: .bold, condensedText: true, color: brand) }
            .clipShape(ChamferedRectangle(cut: size * 0.22))
            .frame(width: size, height: size)
    }

    private var outline: some View {
        ServiceGlyph(service: service, size: size * 0.6, variant: .outline, weight: .light, color: ThemeStyle(.pure).text)
            .frame(width: size, height: size)
    }
}

/// The "N" brand mark, drawn in the voice of each design.
struct BrandMark: View {
    let theme: AppTheme
    var size: CGFloat = 30

    var body: some View {
        let style = ThemeStyle(theme)
        Group {
            switch theme {
            case .noir:
                Text(verbatim: "N")
                    .font(.system(size: size * 0.47, weight: .semibold))
                    .foregroundStyle(style.accent)
                    .frame(width: size, height: size)
                    .overlay { Circle().strokeBorder(style.accent.opacity(0.7), lineWidth: 1) }
            case .grandTouring:
                Text(verbatim: "N")
                    .font(.system(size: size * 0.55, weight: .regular, design: .serif))
                    .foregroundStyle(style.text)
                    .frame(width: size, height: size)
            case .corsa:
                Text(verbatim: "N")
                    .font(.system(size: size * 0.6, weight: .heavy).width(.condensed).italic())
                    .foregroundStyle(style.onAccent)
                    .frame(width: size, height: size)
                    .background(style.accent, in: ChamferedRectangle(cut: size * 0.25))
            case .pure:
                Text(verbatim: "N")
                    .font(.system(size: size * 0.5, weight: .light))
                    .foregroundStyle(style.text)
                    .frame(width: size, height: size)
                    .overlay { RoundedRectangle(cornerRadius: size * 0.28, style: .continuous).strokeBorder(style.hairline, lineWidth: 1) }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}
