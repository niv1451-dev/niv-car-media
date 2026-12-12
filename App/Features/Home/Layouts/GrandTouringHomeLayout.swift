import NivCarMediaCore
import SwiftUI

/// Design 2: German luxury. Dark glass, a violet-and-cyan ambient light along
/// the edge (amber while driving), a serif clock, one navigation capsule and
/// the video services as an elegant list. While driving the list collapses to
/// one locked row.
struct GrandTouringHomeLayout: View {
    let context: HomeLayoutContext
    let style = ThemeStyle(.grandTouring)

    var body: some View {
        let model = context.model
        let status = context.status
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                driveCard(status: status)
                    .padding(.top, 14)
                HStack {
                    Spacer(minLength: 0)
                    FilterToggle(context: context, style: style, font: .footnote)
                }
                .padding(.top, 8)
                if let reason = model.emptyReason {
                    ThemedEmptyState(reason: reason, style: style, onShowAll: { model.showAllServices() }, onArrange: context.openArrange)
                        .padding(.top, 6)
                } else {
                    if !context.navigationServices.isEmpty {
                        label("ניווט")
                        GTNavigationCapsule(services: context.navigationServices, context: context, style: style, large: status.isDriverMode)
                    }
                    label(entertainmentTitle(status))
                        .padding(.top, 8)
                    entertainment(moving: status.isDriverMode)
                }
                if model.showSafetyNotice {
                    SafetyHint(status: status, style: style)
                        .padding(.top, 22)
                }
                VersionFooter(style: style)
                    .padding(.top, 22)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background { ThemeBackground(theme: .grandTouring, driving: status.isDriverMode) }
    }

    private var header: some View {
        HStack(spacing: 10) {
            BrandMark(theme: .grandTouring, size: 30)
            Text(verbatim: "NIV CAR MEDIA")
                .font(.system(.caption2, design: .serif))
                .tracking(3.2)
                .foregroundStyle(style.text2)
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityIdentifier("home.layout.grandTouring")
            Spacer(minLength: 8)
            HomeTopButtons(context: context, theme: .grandTouring, arrangeSymbol: "line.3.horizontal", settingsSymbol: "gearshape", spacing: 8)
        }
        .frame(minHeight: 52)
    }

    // MARK: Drive card: the clock, the date and the vehicle state

    private func driveCard(status: DriveStatus) -> some View {
        let moving = status.isDriverMode
        let showClock = context.model.showClock
        return VStack(alignment: .leading, spacing: 8) {
            if moving {
                HStack(alignment: .center, spacing: 12) {
                    if showClock {
                        HomeClock(font: style.display(40), color: style.text)
                    }
                    Spacer(minLength: 8)
                    GTStatusPill(status: status, style: style)
                }
            } else {
                if showClock {
                    HomeClock(font: style.display(74), color: style.text, tracking: 0.5)
                }
                HomeDate(font: AppFonts.hebrewSerif(size: 18, relativeTo: .headline), color: style.text2)
                GTStatusPill(status: status, style: style)
                    .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.vertical, moving ? 16 : 22)
        .background {
            ZStack {
                LinearGradient(colors: [Color.white.opacity(0.075), Color.white.opacity(0.02)], startPoint: .top, endPoint: .bottom)
                // Soft light behind the glass.
                RadialGradient(colors: [Color(red: 0.12, green: 0.54, blue: 0.59).opacity(moving ? 0.18 : 0.40), .clear], center: UnitPoint(x: 0.82, y: 0.3), startRadius: 0, endRadius: 180)
                    .blur(radius: 14)
                RadialGradient(colors: [Color(red: 0.84, green: 0.47, blue: 0.24).opacity(moving ? 0.34 : 0.22), .clear], center: UnitPoint(x: 0.2, y: 0.75), startRadius: 0, endRadius: 160)
                    .blur(radius: 14)
            }
            .clipShape(.rect(cornerRadius: 30, style: .continuous))
            .accessibilityHidden(true)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .strokeBorder(style.hairline, lineWidth: 1)
        }
        .overlay(alignment: .top) {
            // The thin light along the top edge of the glass.
            LinearGradient(
                colors: moving
                    ? [.clear, Color(hex: "#FFC882").opacity(0.95), .clear]
                    : [.clear, Color(hex: "#C8BEFF").opacity(0.9), Color(hex: "#78DCFF").opacity(0.9), .clear],
                startPoint: .leading, endPoint: .trailing
            )
            .frame(height: 1)
            .padding(.horizontal, 30)
            .accessibilityHidden(true)
        }
    }

    private func entertainmentTitle(_ status: DriveStatus) -> LocalizedStringKey {
        switch status {
        case .driving: "בידור"
        case .passenger: "בידור · פתוח לנוסע"
        case .unknown, .parked: "בידור · באישור חניה"
        }
    }

    private func label(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .tracking(1.2)
            .foregroundStyle(style.text3)
            .padding(.horizontal, 4)
            .padding(.top, 14)
            .padding(.bottom, 10)
            .accessibilityAddTraits(.isHeader)
    }

    // MARK: Entertainment

    @ViewBuilder
    private func entertainment(moving: Bool) -> some View {
        let services = context.watchServices
        if services.isEmpty {
            Text("אין שירותי צפייה בתצוגה הזו.")
                .font(.footnote)
                .foregroundStyle(style.text3)
                .padding(.vertical, 8)
        } else if moving {
            GTCollapsedRow(services: services, context: context, style: style)
        } else {
            VStack(spacing: 0) {
                Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1)
                ForEach(services) { service in
                    GTRow(service: service, context: context, style: style)
                    Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1)
                }
            }
        }
    }
}

// MARK: - Pieces

private struct GTStatusPill: View {
    let status: DriveStatus
    let style: ThemeStyle

    var body: some View {
        let moving = status.isDriverMode
        let title = status == .driving ? "מצב נסיעה · בידור נעול" : status.title
        Label(title, systemImage: moving ? "lock.fill" : status.symbol)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(moving ? Color(hex: "#FFCF8A") : style.text2)
            .padding(.horizontal, 14)
            .frame(minHeight: 34)
            .background(moving ? Color(hex: "#FF963C").opacity(0.12) : Color.white.opacity(0.05), in: .capsule)
            .overlay { Capsule().strokeBorder(moving ? style.caution.opacity(0.42) : style.hairline, lineWidth: 1) }
            .fixedSize()
            .accessibilityIdentifier("home.status")
    }
}

/// One glass capsule split into halves, one per navigation service.
private struct GTNavigationCapsule: View {
    let services: [MediaService]
    let context: HomeLayoutContext
    let style: ThemeStyle
    let large: Bool

    var body: some View {
        let height: CGFloat = large ? 80 : 68
        HStack(spacing: 0) {
            ForEach(Array(services.enumerated()), id: \.element.id) { index, service in
                if index > 0 {
                    Rectangle().fill(Color.white.opacity(0.09)).frame(width: 1).padding(.vertical, 12)
                }
                Button {
                    context.select(service)
                } label: {
                    HStack(spacing: 12) {
                        GTChrome(service: service, size: large ? 50 : 42)
                            // On the chrome ring, not in the row, so the name keeps its width.
                            .overlay(alignment: .topLeading) {
                                if context.isFavorite(service) {
                                    NavFavoriteBadge(style: style, background: Color(hex: "#161A24"))
                                }
                            }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(verbatim: large ? shortName(service) : service.displayName)
                                .font(large ? Font.title3.weight(.semibold) : Font.callout.weight(.semibold))
                                .foregroundStyle(style.text)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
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
                    .frame(maxWidth: .infinity, minHeight: height)
                    .contentShape(.rect)
                }
                .buttonStyle(PressableStyle())
                .serviceTile(service, context: context)
            }
        }
        .background(Color.white.opacity(0.045), in: .capsule)
        .overlay { Capsule().strokeBorder(style.hairline, lineWidth: 1) }
    }

    /// "Google Maps" is long for the large driving capsule.
    private func shortName(_ service: MediaService) -> String {
        service.id == .googleMaps ? "Maps" : service.displayName
    }
}

/// The round chrome button with the navigation symbol in the brand's color.
private struct GTChrome: View {
    let service: MediaService
    let size: CGFloat

    var body: some View {
        ServiceGlyph(service: service, size: size * 0.42, color: Color(service.brand.glow).opacity(0.95))
            .frame(width: size, height: size)
            .background(
                RadialGradient(colors: [Color(hex: "#3A4050"), Color(hex: "#161A24")], center: UnitPoint(x: 0.5, y: 0.25), startRadius: 0, endRadius: size * 0.7),
                in: .circle
            )
            .overlay { Circle().strokeBorder(Color.white.opacity(0.12), lineWidth: 1) }
            .overlay(alignment: .top) {
                Capsule().fill(Color.white.opacity(0.22)).frame(width: size * 0.5, height: 1).padding(.top, 1)
            }
    }
}

private struct GTRow: View {
    let service: MediaService
    let context: HomeLayoutContext
    let style: ThemeStyle

    var body: some View {
        Button {
            context.select(service)
        } label: {
            HStack(spacing: 14) {
                ThemedServiceIcon(service: service, theme: .grandTouring, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: service.displayName)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(style.text)
                    Text(verbatim: service.subtitle)
                        .font(.footnote)
                        .foregroundStyle(style.text3)
                }
                Spacer(minLength: 8)
                if context.isFavorite(service) {
                    FavoriteMark(style: style, size: 12)
                }
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(style.text3)
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: 62)
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
        .serviceTile(service, context: context)
    }
}

/// While driving: video collapses to one locked row. Each small icon is still
/// a button, so a tap explains why it does not open.
private struct GTCollapsedRow: View {
    let services: [MediaService]
    let context: HomeLayoutContext
    let style: ThemeStyle

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                caption
                Spacer(minLength: 4)
                minis
            }
            VStack(alignment: .leading, spacing: 10) {
                caption
                minis
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
        .background(Color.white.opacity(0.045), in: .rect(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(style.caution.opacity(0.25), lineWidth: 1)
        }
    }

    private var caption: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("נעול בנסיעה", systemImage: "lock.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color(hex: "#FFCF8A"))
            Text("נפתח בחניה")
                .font(.caption)
                .foregroundStyle(style.text3)
        }
        .fixedSize()
    }

    private var minis: some View {
        HStack(spacing: 6) {
            ForEach(services) { service in
                Button {
                    context.select(service)
                } label: {
                    ThemedServiceIcon(service: service, theme: .grandTouring, size: 44)
                        .opacity(0.4)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(PressableStyle())
                .serviceTile(service, context: context)
            }
        }
    }
}
