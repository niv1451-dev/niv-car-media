import NivCarMediaCore
import SwiftUI

/// Design 4: technology. Flat graphite modules without shadows, one blue
/// accent, thin-line symbols, a very large thin clock and the video services
/// in a dock fixed to the bottom of the screen. While driving, one amber dot
/// marks the state and the dock icons dim with a small lock.
struct PureHomeLayout: View {
    let context: HomeLayoutContext
    let style = ThemeStyle(.pure)

    var body: some View {
        let model = context.model
        let status = context.status
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                topBar
                clockBlock(status: status)
                HStack {
                    Spacer(minLength: 0)
                    FilterToggle(context: context, style: style, font: .footnote)
                }
                .padding(.top, 12)
                if let reason = model.emptyReason {
                    ThemedEmptyState(reason: reason, style: style, onShowAll: { model.showAllServices() }, onArrange: context.openArrange)
                        .padding(.top, 6)
                } else if !context.navigationServices.isEmpty {
                    HStack(spacing: 10) {
                        ForEach(context.navigationServices) { service in
                            PureNavModule(service: service, context: context, style: style, moving: status.isDriverMode)
                        }
                    }
                    .padding(.top, 6)
                }
                if model.showSafetyNotice {
                    SafetyHint(status: status, style: style)
                        .padding(.top, 22)
                }
                VersionFooter(style: style)
                    .padding(.top, 22)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if model.emptyReason == nil {
                PureDock(context: context, style: style, status: status)
                    .frame(maxWidth: 680)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 6)
            }
        }
        .background { ThemeBackground(theme: .pure, driving: status.isDriverMode) }
    }

    private var topBar: some View {
        HStack(spacing: 0) {
            Text(verbatim: "niv car media")
                .font(.footnote)
                .tracking(0.5)
                .foregroundStyle(style.text2)
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityIdentifier("home.layout.pure")
            Spacer(minLength: 8)
            HomeTopButtons(context: context, theme: .pure, arrangeSymbol: "square.grid.2x2", settingsSymbol: "gearshape", spacing: 0)
        }
        .frame(minHeight: 48)
        .padding(.horizontal, 4)
    }

    @ViewBuilder
    private func clockBlock(status: DriveStatus) -> some View {
        let showClock = context.model.showClock
        if status.isDriverMode {
            HStack(alignment: .lastTextBaseline, spacing: 12) {
                if showClock {
                    HomeClock(font: .system(size: 54, weight: .light), color: style.text, tracking: -1)
                }
                Spacer(minLength: 8)
                PureStateDot(status: status, style: style)
            }
            .padding(.horizontal, 6)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                if showClock {
                    HomeClock(font: style.display(96), color: style.text, tracking: -2)
                }
                HStack(spacing: 12) {
                    HomeDate(font: .subheadline, color: style.text2)
                    Spacer(minLength: 8)
                    PureStateDot(status: status, style: style)
                }
            }
            .padding(.top, 4)
            .padding(.horizontal, 4)
        }
    }
}

// MARK: - Pieces

private struct PureStateDot: View {
    let status: DriveStatus
    let style: ThemeStyle

    var body: some View {
        let moving = status.isDriverMode
        let title = status == .driving ? "בנסיעה · צפייה נעולה" : status.title
        HStack(spacing: 7) {
            Circle()
                .fill(moving ? style.caution : style.text3)
                .frame(width: 7, height: 7)
                .shadow(color: moving ? style.caution.opacity(0.8) : .clear, radius: 4)
            Text(verbatim: title)
                .font(.footnote)
                .foregroundStyle(moving ? style.caution : style.text3)
                .lineLimit(1)
        }
        .fixedSize()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("home.status")
    }
}

private struct PureNavModule: View {
    let service: MediaService
    let context: HomeLayoutContext
    let style: ThemeStyle
    let moving: Bool

    var body: some View {
        Button {
            context.select(service)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    ServiceGlyph(service: service, size: moving ? 30 : 26, variant: .outline, weight: .light, color: style.text)
                    Spacer(minLength: 4)
                    if context.isFavorite(service) {
                        FavoriteMark(style: style, size: 11)
                    }
                    if !moving {
                        Image(systemName: "arrow.up.forward")
                            .font(.system(size: 15, weight: .light))
                            .foregroundStyle(style.text3)
                    }
                }
                Spacer(minLength: 12)
                Text(verbatim: service.displayName)
                    .font(.system(moving ? Font.TextStyle.title3 : Font.TextStyle.headline, weight: .semibold))
                    .foregroundStyle(style.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if !moving {
                    Text("ניווט · גם ב-CarPlay")
                        .font(.caption)
                        .foregroundStyle(style.text3)
                        .lineLimit(1)
                        .padding(.top, 2)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: moving ? 148 : 158, alignment: .leading)
            .background(style.surface, in: .rect(cornerRadius: 22, style: .continuous))
            .contentShape(.rect(cornerRadius: 22))
        }
        .buttonStyle(PressableStyle())
        .serviceTile(service, context: context)
    }
}

/// The video services in a dock fixed to the bottom of the screen.
private struct PureDock: View {
    let context: HomeLayoutContext
    let style: ThemeStyle
    let status: DriveStatus

    private var title: LocalizedStringKey {
        switch status {
        case .driving: "צפייה נפתחת רק בחניה"
        case .passenger: "צפייה · פתוחה לנוסע"
        case .unknown, .parked: "צפייה · באישור חניה"
        }
    }

    var body: some View {
        let services = context.watchServices
        let moving = status.isDriverMode
        VStack(spacing: 8) {
            Label {
                Text(title)
            } icon: {
                if moving {
                    Image(systemName: "lock")
                }
            }
            .font(.caption)
            .foregroundStyle(moving ? style.caution : style.text3)
            .accessibilityAddTraits(.isHeader)

            HStack(spacing: 0) {
                if services.isEmpty {
                    Text("אין שירותי צפייה בתצוגה הזו.")
                        .font(.footnote)
                        .foregroundStyle(style.text3)
                        .frame(maxWidth: .infinity)
                } else {
                    ForEach(services) { service in
                        PureDockItem(service: service, context: context, style: style)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, 6)
            .frame(minHeight: 88)
            .background(style.surface, in: .rect(cornerRadius: 28, style: .continuous))
        }
        .padding(.top, 8)
        .background {
            // Content scrolling under the dock fades out instead of showing through.
            LinearGradient(colors: [style.background.opacity(0), style.background.opacity(0.92), style.background], startPoint: .top, endPoint: .bottom)
                .padding(.top, -24)
                .ignoresSafeArea(edges: .bottom)
                .accessibilityHidden(true)
        }
    }
}

private struct PureDockItem: View {
    let service: MediaService
    let context: HomeLayoutContext
    let style: ThemeStyle

    var body: some View {
        let locked = context.isLocked(service)
        Button {
            context.select(service)
        } label: {
            VStack(spacing: 7) {
                ServiceGlyph(service: service, size: 22, variant: .outline, weight: .light, color: style.text)
                    .opacity(locked ? 0.35 : 1)
                    .overlay(alignment: .top) {
                        if context.isFavorite(service) && !locked {
                            Circle().fill(style.accent).frame(width: 5, height: 5).offset(y: -8)
                        }
                    }
                // The lock sits beside the name, never on the glyph: a badge on
                // the glyph hid half of the wide "13" mark (0.2.0 tour, shot 08).
                HStack(spacing: 3) {
                    if locked {
                        Image(systemName: "lock")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(style.caution)
                    }
                    Text(verbatim: service.displayName)
                        .font(.caption2)
                        .foregroundStyle(locked ? style.text3 : style.text2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(minWidth: 56, minHeight: 64)
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
        .serviceTile(service, context: context)
    }
}
