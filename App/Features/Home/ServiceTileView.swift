import NivCarMediaCore
import SwiftUI

/// A large, touch-friendly tile (minimum 132pt tall, whole surface tappable).
struct ServiceTileView: View {
    let service: MediaService
    let isFavorite: Bool
    let onOpen: () -> Void
    let onToggleFavorite: () -> Void

    private var hint: LocalizedStringKey {
        service.drivingUsage == .parkedOnly
            ? "פותח את השירות. לשימוש כשהרכב חונה בלבד."
            : "פותח את השירות."
    }

    private var favoriteActionTitle: LocalizedStringKey {
        isFavorite ? "הסר מהמועדפים" : "הוסף למועדפים"
    }

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 0) {
                ServiceIconView(brand: service.brand, size: 54)
                Spacer(minLength: 16)
                Text(verbatim: service.displayName)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(verbatim: service.subtitle)
                    .font(.caption)
                    .foregroundStyle(Theme.textMuted)
                    .lineLimit(1)
                    .padding(.top, 3)
            }
            .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
            .padding(16)
            .background { TileBackground(glow: Color(service.brand.glow)) }
            .contentShape(.rect(cornerRadius: Theme.tileCornerRadius))
        }
        .buttonStyle(PressableTileStyle())
        .accessibilityLabel(Text(verbatim: "\(service.displayName), \(service.subtitle)"))
        .accessibilityHint(hint)
        .accessibilityIdentifier("tile.\(service.id.rawValue)")
        .overlay(alignment: .topTrailing) {
            FavoriteButton(isFavorite: isFavorite, serviceName: service.displayName, action: onToggleFavorite)
                .accessibilityIdentifier("favorite.\(service.id.rawValue)")
                .padding(8)
        }
        .contextMenu {
            Button(favoriteActionTitle, systemImage: isFavorite ? "star.slash" : "star", action: onToggleFavorite)
        }
    }
}

struct FavoriteButton: View {
    let isFavorite: Bool
    let serviceName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isFavorite ? "star.fill" : "star")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(isFavorite ? Theme.favorite : Theme.textMuted)
                .frame(width: 34, height: 34)
                .background(
                    isFavorite ? Theme.favorite.opacity(0.12) : Color.white.opacity(0.05),
                    in: .rect(cornerRadius: 11, style: .continuous)
                )
                .frame(width: 44, height: 44) // Apple's minimum touch target
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isFavorite ? Text("הסר את \(serviceName) מהמועדפים") : Text("הוסף את \(serviceName) למועדפים"))
        .accessibilityAddTraits(isFavorite ? .isSelected : [])
    }
}

struct TileBackground: View {
    let glow: Color

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.tileCornerRadius, style: .continuous)
        shape
            .fill(LinearGradient(colors: [Theme.tileTop, Theme.tileBottom], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(alignment: .topLeading) {
                Circle()
                    .fill(glow)
                    .frame(width: 130, height: 130)
                    .blur(radius: 34)
                    .opacity(0.16)
                    .offset(x: -40, y: -55)
            }
            .clipShape(shape)
            .overlay { shape.strokeBorder(Theme.tileStroke, lineWidth: 1) }
    }
}

struct PressableTileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .brightness(configuration.isPressed ? 0.04 : 0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
