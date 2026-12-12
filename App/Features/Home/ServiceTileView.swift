import NivCarMediaCore
import SwiftUI

// Building blocks that every home design shares, so that accessibility,
// identifiers and favorites behave the same in all four.

extension View {
    /// Makes a drawn service element a proper, testable service button:
    /// one VoiceOver element, the `tile.<id>` identifier, a hint that says when
    /// it opens, and "add to favorites" on long press and as a VoiceOver action.
    func serviceTile(_ service: MediaService, context: HomeLayoutContext) -> some View {
        modifier(ServiceTileModifier(service: service, context: context))
    }
}

private struct ServiceTileModifier: ViewModifier {
    let service: MediaService
    let context: HomeLayoutContext

    func body(content: Content) -> some View {
        let favorite = context.isFavorite(service)
        let favoriteTitle: LocalizedStringKey = favorite ? "הסר מהמועדפים" : "הוסף למועדפים"
        content
            .accessibilityLabel(Text(verbatim: "\(service.displayName), \(service.subtitle)"))
            .accessibilityValue(value(favorite: favorite))
            .accessibilityHint(hint)
            .accessibilityIdentifier("tile.\(service.id.rawValue)")
            .contextMenu {
                Button(favoriteTitle, systemImage: favorite ? "star.slash" : "star") {
                    context.model.toggleFavorite(service.id)
                }
            }
            .accessibilityAction(named: Text(favoriteTitle)) {
                context.model.toggleFavorite(service.id)
            }
    }

    private func value(favorite: Bool) -> Text {
        switch (context.isLocked(service), favorite) {
        case (true, true): Text("נעול בנסיעה, מועדף")
        case (true, false): Text("נעול בנסיעה")
        case (false, true): Text("מועדף")
        case (false, false): Text(verbatim: "")
        }
    }

    private var hint: Text {
        if context.isLocked(service) {
            return Text("וידאו לא נפתח בזמן נסיעה. הקשה מציגה הסבר וחלופות.")
        }
        if context.status == .passenger {
            return Text("פותח את השירות. מצב נוסע פעיל עד סוף הנסיעה.")
        }
        return service.drivingUsage == .parkedOnly
            ? Text("פותח את השירות. לשימוש כשהרכב חונה בלבד.")
            : Text("פותח את השירות.")
    }
}

/// "הכול · מועדפים": which services the home screen shows.
struct FilterToggle: View {
    let context: HomeLayoutContext
    let style: ThemeStyle
    var font: Font = .subheadline

    var body: some View {
        HStack(spacing: 2) {
            option("הכול", filter: .all, identifier: "home.filter.all")
            Text(verbatim: "·").foregroundStyle(style.text3).accessibilityHidden(true)
            option("מועדפים", filter: .favorites, identifier: "home.filter.favorites")
        }
    }

    private func option(_ title: LocalizedStringKey, filter: HomeFilter, identifier: String) -> some View {
        let selected = context.model.filter == filter
        return Button {
            context.setFilter(filter)
        } label: {
            Text(title)
                .font(font.weight(selected ? .semibold : .regular))
                .foregroundStyle(selected ? style.text : style.text3)
                .padding(.bottom, 3)
                .overlay(alignment: .bottom) {
                    if selected {
                        Rectangle().fill(style.accent).frame(height: 1.5)
                    }
                }
                .padding(.horizontal, 8)
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}

/// Explains an empty home screen and offers the one action that fixes it.
struct ThemedEmptyState: View {
    let reason: HomeState.EmptyReason
    let style: ThemeStyle
    let onShowAll: () -> Void
    let onArrange: () -> Void

    private var message: LocalizedStringKey {
        switch reason {
        case .noFavorites: "עדיין לא סימנת מועדפים.\nאפשר לסמן במסך הסידור, או בלחיצה ארוכה על שירות."
        case .favoritesHidden: "כל המועדפים שלך מוסתרים.\nאפשר להחזיר אותם במסך הסידור."
        case .allHidden: "כל השירותים מוסתרים.\nאפשר להחזיר אותם במסך הסידור."
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            Text(message)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(style.text2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("home.empty")

            switch reason {
            case .noFavorites:
                emptyButton("הצג את כל השירותים", identifier: "empty.showAll", action: onShowAll)
            case .favoritesHidden, .allHidden:
                emptyButton("פתח את מסך הסידור", identifier: "empty.arrange", action: onArrange)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 12)
        .overlay {
            RoundedRectangle(cornerRadius: max(style.cornerRadius, 8), style: .continuous)
                .strokeBorder(style.hairline, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
        }
        // No identifier on the container: SwiftUI would push it down to the
        // button and overwrite its own identifier.
    }

    private func emptyButton(_ title: LocalizedStringKey, identifier: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(style.text)
                .padding(.horizontal, 18)
                .frame(minHeight: 44)
                .background(style.surfaceStrong, in: .rect(cornerRadius: min(style.cornerRadius, 12), style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}

/// The safety reminder at the bottom of the home screen ("הצג הודעת בטיחות").
struct SafetyHint: View {
    let status: DriveStatus
    let style: ThemeStyle

    private var message: LocalizedStringKey {
        switch status {
        case .driving:
            "לנהג: השליטה הבטוחה היא במסך הרכב (CarPlay) ובכפתורי ההגה. וידאו נפתח רק בחניה."
        case .passenger:
            "מצב נוסע: וידאו פתוח באייפון בלבד, לנוסע שהמסך שלו לא נראה ממושב הנהג. במסך הרכב (CarPlay) וידאו נשאר חסום בנסיעה."
        case .unknown, .parked:
            "שירותי וידאו מיועדים לשימוש כשהרכב חונה בלבד. בזמן נסיעה, Waze ו-Google Maps זמינות ב-CarPlay דרך האפליקציות שלהן."
        }
    }

    var body: some View {
        Label {
            Text(message)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "checkmark.shield")
        }
        .font(.footnote)
        .foregroundStyle(style.text3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityIdentifier("home.safetyNotice")
    }
}

/// Brand and version, at the very bottom of the home screen.
struct VersionFooter: View {
    let style: ThemeStyle

    var body: some View {
        Text(verbatim: "NIV CAR MEDIA · \(AppInfo.version)")
            .font(.caption2)
            .tracking(1)
            .foregroundStyle(style.text3)
            .frame(maxWidth: .infinity)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityIdentifier("home.version")
    }
}

/// The small lock drawn on video while driving.
struct LockBadge: View {
    let style: ThemeStyle
    var size: CGFloat = 22

    var body: some View {
        Image(systemName: "lock.fill")
            .font(.system(size: size * 0.5, weight: .bold))
            .foregroundStyle(style.caution)
            .frame(width: size, height: size)
            .background(style.surfaceStrong, in: .circle)
            .overlay { Circle().strokeBorder(style.caution.opacity(0.6), lineWidth: 1) }
            .accessibilityHidden(true)
    }
}

/// A non-interactive star that marks a favorite.
struct FavoriteMark: View {
    let style: ThemeStyle
    var size: CGFloat = 12

    var body: some View {
        Image(systemName: "star.fill")
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(style.favorite)
            .accessibilityHidden(true)
    }
}

/// The favorite star as a small round badge on the corner of a navigation
/// icon, for buttons whose text row has no room for it.
struct NavFavoriteBadge: View {
    let style: ThemeStyle
    let background: Color

    var body: some View {
        FavoriteMark(style: style, size: 9)
            .frame(width: 17, height: 17)
            .background(background, in: .circle)
            .overlay { Circle().strokeBorder(style.favorite.opacity(0.35), lineWidth: 1) }
    }
}
