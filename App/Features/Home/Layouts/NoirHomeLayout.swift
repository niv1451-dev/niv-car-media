import NivCarMediaCore
import SwiftUI

/// Design 1, the default: deep black, one champagne accent, a large thin
/// clock, wide navigation buttons and round console keys for video.
struct NoirHomeLayout: View {
    let context: HomeLayoutContext
    let style = ThemeStyle(.noir)

    var body: some View {
        let model = context.model
        let status = context.status
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                topStrip
                driveArea(status: status)
                    .padding(.top, status.isDriverMode ? 8 : 18)
                HStack {
                    Spacer(minLength: 0)
                    FilterToggle(context: context, style: style, font: .footnote)
                }
                .padding(.top, 10)
                if let reason = model.emptyReason {
                    ThemedEmptyState(reason: reason, style: style, onShowAll: { model.showAllServices() }, onArrange: context.openArrange)
                        .padding(.top, 8)
                } else {
                    if !context.navigationServices.isEmpty {
                        sectionHeader("ניווט")
                            .padding(.top, 8)
                        navigation(moving: status.isDriverMode)
                    }
                    watchHeader(status: status)
                        .padding(.top, 24)
                    watchKeys
                }
                if model.showSafetyNotice {
                    SafetyHint(status: status, style: style)
                        .padding(.top, 26)
                }
                VersionFooter(style: style)
                    .padding(.top, 22)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 24)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background { ThemeBackground(theme: .noir, driving: status.isDriverMode) }
    }

    // MARK: Top

    private var topStrip: some View {
        HStack(spacing: 10) {
            BrandMark(theme: .noir, size: 30)
            Text(verbatim: "NIV CAR MEDIA")
                .font(.caption.weight(.semibold))
                .tracking(3)
                .foregroundStyle(style.text2)
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityIdentifier("home.layout.noir")
            Spacer(minLength: 8)
            HomeTopButtons(context: context, theme: .noir)
        }
        .frame(minHeight: 52)
    }

    // MARK: Drive area: the clock, the date and the vehicle state

    @ViewBuilder
    private func driveArea(status: DriveStatus) -> some View {
        let showClock = context.model.showClock
        if status.isDriverMode {
            HStack(alignment: .center, spacing: 12) {
                if showClock {
                    HomeClock(font: style.display(46), color: style.text)
                }
                Spacer(minLength: 8)
                NoirStatusChip(status: status, style: style)
            }
        } else {
            VStack(spacing: 10) {
                if showClock {
                    HomeClock(font: style.display(96), color: style.text, tracking: -2)
                }
                HomeDate(font: .subheadline, color: style.text2)
                NoirStatusChip(status: status, style: style)
                    .padding(.top, 6)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
            .background {
                // A soft teal and amber glow, like light on a black dashboard.
                ZStack {
                    RadialGradient(colors: [Color(red: 0.18, green: 0.55, blue: 0.59).opacity(0.30), .clear], center: UnitPoint(x: 0.78, y: 0.3), startRadius: 0, endRadius: 190)
                    RadialGradient(colors: [Color(red: 0.84, green: 0.47, blue: 0.24).opacity(0.14), .clear], center: UnitPoint(x: 0.25, y: 0.7), startRadius: 0, endRadius: 170)
                }
                .blur(radius: 10)
                .padding(.horizontal, -22)
                .accessibilityHidden(true)
            }
        }
    }

    // MARK: Navigation

    private func sectionHeader(_ title: LocalizedStringKey) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(style.text3)
                .accessibilityAddTraits(.isHeader)
            Rectangle().fill(style.hairline).frame(height: 1)
        }
        .padding(.bottom, 10)
    }

    @ViewBuilder
    private func navigation(moving: Bool) -> some View {
        let services = context.navigationServices
        if moving {
            VStack(spacing: 10) {
                ForEach(services) { service in
                    NoirNavButton(service: service, context: context, style: style, large: true)
                }
            }
        } else {
            HStack(spacing: 10) {
                ForEach(services) { service in
                    NoirNavButton(service: service, context: context, style: style, large: false)
                }
            }
        }
    }

    // MARK: Video

    private func watchHeader(status: DriveStatus) -> some View {
        HStack(spacing: 10) {
            Text(watchTitle(status))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(status.isDriverMode ? style.caution : style.text3)
                .accessibilityAddTraits(.isHeader)
            Rectangle().fill(style.hairline).frame(height: 1)
        }
        .padding(.bottom, 12)
    }

    private func watchTitle(_ status: DriveStatus) -> LocalizedStringKey {
        switch status {
        case .driving: "צפייה · נפתחת רק בחניה"
        case .passenger: "צפייה · פתוחה לנוסע"
        case .unknown, .parked: "צפייה"
        }
    }

    @ViewBuilder
    private var watchKeys: some View {
        let services = context.watchServices
        if services.isEmpty {
            Text("אין שירותי צפייה בתצוגה הזו.")
                .font(.footnote)
                .foregroundStyle(style.text3)
                .padding(.vertical, 8)
        } else {
            HStack(alignment: .top, spacing: 0) {
                ForEach(services) { service in
                    NoirKey(service: service, context: context, style: style)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }
}

// MARK: - Pieces

private struct NoirStatusChip: View {
    let status: DriveStatus
    let style: ThemeStyle

    var body: some View {
        let moving = status.isDriverMode
        Label(status.title, systemImage: status.symbol)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(moving ? style.caution : style.text2)
            .padding(.horizontal, 12)
            .frame(minHeight: 30)
            .background(moving ? style.caution.opacity(0.14) : Color.clear, in: .capsule)
            .overlay { Capsule().strokeBorder(moving ? style.caution.opacity(0.45) : Color.white.opacity(0.14), lineWidth: 1) }
            .fixedSize()
            .accessibilityIdentifier("home.status")
    }
}

private struct NoirNavButton: View {
    let service: MediaService
    let context: HomeLayoutContext
    let style: ThemeStyle
    let large: Bool

    var body: some View {
        let ring = Color(service.brand.glow)
        Button {
            context.select(service)
        } label: {
            HStack(spacing: large ? 14 : 10) {
                ServiceGlyph(service: service, size: large ? 22 : 18, color: style.text)
                    .frame(width: large ? 52 : 42, height: large ? 52 : 42)
                    .background(RadialGradient(colors: [Color(hex: "#23272F"), Color(hex: "#121419")], center: UnitPoint(x: 0.5, y: 0.3), startRadius: 0, endRadius: 30), in: .circle)
                    .overlay { Circle().strokeBorder(ring.opacity(0.85), lineWidth: 1.5).padding(-3) }
                    // The star rides on the ring's outer corner, not in the row:
                    // in the row it left "Google Maps" about 60 pt and cut it to
                    // "Google..." (0.2.0 tour, shot 16).
                    .overlay(alignment: .topLeading) {
                        if context.isFavorite(service) {
                            NavFavoriteBadge(style: style, background: Color(hex: "#0E1015"))
                        }
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: service.displayName)
                        .font(large ? .title3.weight(.semibold) : .callout.weight(.semibold))
                        .foregroundStyle(style.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    if !large {
                        Text("גם ב-CarPlay")
                            .font(.caption)
                            .foregroundStyle(style.text3)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: large ? 84 : 76)
            .background(LinearGradient(colors: [Color(hex: "#13161B"), Color(hex: "#0C0E12")], startPoint: .top, endPoint: .bottom), in: .rect(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [Color.white.opacity(0.10), Color.white.opacity(0.03)], startPoint: .top, endPoint: .bottom), lineWidth: 1)
            }
            .contentShape(.rect(cornerRadius: 22))
        }
        .buttonStyle(PressableStyle())
        .serviceTile(service, context: context)
    }
}

private struct NoirKey: View {
    let service: MediaService
    let context: HomeLayoutContext
    let style: ThemeStyle

    var body: some View {
        let locked = context.isLocked(service)
        Button {
            context.select(service)
        } label: {
            VStack(spacing: 8) {
                ThemedServiceIcon(service: service, theme: .noir, size: 64)
                    .shadow(color: .black.opacity(0.45), radius: 9, y: 8)
                    .opacity(locked ? 0.38 : 1)
                    .overlay(alignment: .bottomTrailing) {
                        if locked {
                            LockBadge(style: style, size: 24)
                                .offset(x: 4, y: 2)
                        }
                    }
                    .overlay(alignment: .topTrailing) {
                        if context.isFavorite(service) && !locked {
                            FavoriteMark(style: style, size: 12)
                                .offset(x: 4, y: -2)
                        }
                    }
                Text(verbatim: service.displayName)
                    .font(.footnote)
                    .foregroundStyle(locked ? style.text3 : style.text2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(minWidth: 64, minHeight: 92)
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
        .serviceTile(service, context: context)
    }
}
