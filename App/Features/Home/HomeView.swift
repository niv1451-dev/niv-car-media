import NivCarMediaCore
import SwiftUI

private enum HomeSheet: String, Identifiable {
    case settings
    case arrange

    var id: String { rawValue }
}

struct HomeView: View {
    @Bindable var model: HomeViewModel
    @State private var activeSheet: HomeSheet?
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase

    /// Adaptive columns: 2 on small phones, 3 on large phones in landscape, more on iPad.
    private var columns: [GridItem] {
        let base: CGFloat = horizontalSizeClass == .regular ? 210 : 150
        let minimum = dynamicTypeSize.isAccessibilitySize ? base * 1.6 : base
        return [GridItem(.adaptive(minimum: minimum), spacing: 14)]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HomeHeaderView(showClock: model.showClock)
                    .padding(.bottom, 28)
                hero
                    .padding(.bottom, 26)
                toolbar
                    .padding(.bottom, 14)
                content
                if model.showSafetyNotice {
                    SafetyNoticeView()
                        .padding(.top, 20)
                }
                footer
                    .padding(.top, 20)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .frame(maxWidth: 980)
            .frame(maxWidth: .infinity)
        }
        // Motion monitoring runs only while the app is in the foreground. The
        // monitor itself is owned by the composition root (AppEnvironment).
        .onAppear {
            model.setDrivingMonitoringActive(scenePhase == .active)
        }
        .onChange(of: scenePhase) { _, phase in
            model.setDrivingMonitoringActive(phase == .active)
        }
        .onDisappear {
            model.setDrivingMonitoringActive(false)
        }
        .scrollIndicators(.hidden)
        .background { AppBackground() }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .settings:
                SettingsView(model: model)
            case .arrange:
                ArrangeServicesView(model: model)
            }
        }
        .confirmationDialog(
            "השירות מיועד לשימוש כשהרכב חונה",
            isPresented: $model.isConfirmingParked,
            titleVisibility: .visible,
            presenting: model.pendingParkedConfirmation
        ) { service in
            Button("אני מאשר שהרכב חונה – פתח את \(service.displayName)") {
                Task { await model.confirmParked(service) }
            }
            Button("ביטול", role: .cancel) {
                model.cancelPendingLaunch()
            }
        } message: { _ in
            Text("אין לצפות בתוכן וידאו בזמן נהיגה. אם הרכב אינו חונה בבטחה, בחר בביטול.")
        }
        .alert(
            model.notice?.title ?? "",
            isPresented: $model.isShowingNotice,
            presenting: model.notice
        ) { _ in
            Button("הבנתי", role: .cancel) {}
        } message: { notice in
            Text(notice.message)
        }
    }

    // MARK: Sections

    private var hero: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: "מרכז המולטימדיה שלך")
                .font(.caption2.weight(.heavy))
                .tracking(2)
                .foregroundStyle(Theme.accentSoft)
            Text("הדרך שלך.\nהמדיה שלך.")
                .font(.system(.largeTitle, design: .default, weight: .heavy))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text("כל השירותים החשובים לך במסך אחד, בעיצוב נקי ומהיר.")
                .font(.subheadline)
                .foregroundStyle(Theme.textMuted)
        }
    }

    private var toolbar: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("האפליקציות שלך")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Spacer(minLength: 8)
                ToolbarIconButton(systemName: "arrow.up.arrow.down", label: "סידור האפליקציות", identifier: "home.arrange") {
                    activeSheet = .arrange
                }
                ToolbarIconButton(systemName: "gearshape.fill", label: "הגדרות", identifier: "home.settings") {
                    activeSheet = .settings
                }
            }
            Picker("סינון", selection: $model.filter) {
                Text("הכול").tag(HomeFilter.all)
                Text("מועדפים ★").tag(HomeFilter.favorites)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("home.filter")
        }
    }

    @ViewBuilder
    private var content: some View {
        if let reason = model.emptyReason {
            EmptyStateView(
                reason: reason,
                onShowAll: { model.showAllServices() },
                onArrange: { activeSheet = .arrange }
            )
        } else {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(model.visibleServices) { service in
                    ServiceTileView(
                        service: service,
                        isFavorite: model.isFavorite(service.id),
                        onOpen: { Task { await model.select(service) } },
                        onToggleFavorite: { model.toggleFavorite(service.id) }
                    )
                }
            }
            .animation(.snappy, value: model.visibleServices.map(\.id))
        }
    }

    private var footer: some View {
        HStack {
            Text(verbatim: "NIV CAR MEDIA · \(AppInfo.version)")
            Spacer()
            Text("ממשק אישי לרכב")
        }
        .font(.caption2)
        .foregroundStyle(Theme.textFaint)
        .padding(.top, 13)
        .overlay(alignment: .top) {
            Rectangle().fill(Color.white.opacity(0.07)).frame(height: 1)
        }
    }
}

// MARK: - Small components

struct ToolbarIconButton: View {
    let systemName: String
    let label: LocalizedStringKey
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.textPrimary.opacity(0.85))
                .frame(width: 44, height: 44)
                .background(Theme.panel, in: .rect(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.line)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
        .accessibilityIdentifier(identifier)
    }
}

/// Explains an empty home screen and offers the one action that fixes it.
struct EmptyStateView: View {
    let reason: HomeState.EmptyReason
    let onShowAll: () -> Void
    let onArrange: () -> Void

    private var message: LocalizedStringKey {
        switch reason {
        case .noFavorites: "עדיין לא הוספת מועדפים.\nלחץ על ☆ בכרטיס של אפליקציה כדי להוסיף."
        case .favoritesHidden: "כל המועדפים שלך מוסתרים.\nאפשר להחזיר אותם במסך הסידור."
        case .allHidden: "כל האפליקציות מוסתרות.\nאפשר להחזיר אותן במסך הסידור."
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            Text(message)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("home.empty")

            switch reason {
            case .noFavorites:
                EmptyStateButton(title: "הצג את כל האפליקציות", identifier: "empty.showAll", action: onShowAll)
            case .favoritesHidden, .allHidden:
                EmptyStateButton(title: "פתח את מסך הסידור", identifier: "empty.arrange", action: onArrange)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 12)
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Theme.line, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
        }
        // No identifier on the container: SwiftUI would push it down to the
        // button and overwrite its own identifier.
    }
}

private struct EmptyStateButton: View {
    let title: LocalizedStringKey
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, 18)
                .frame(minHeight: 44)
                .background(Theme.panel, in: .rect(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.line)
                }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}

struct SafetyNoticeView: View {
    var body: some View {
        Label {
            Text("שירותי וידאו מיועדים לשימוש כשהרכב חונה בלבד. בזמן נסיעה, Waze ו-Google Maps זמינות ב-CarPlay דרך האפליקציות שלהן.")
        } icon: {
            Image(systemName: "exclamationmark.shield")
        }
        .font(.footnote)
        .foregroundStyle(Theme.textMuted)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.03), in: .rect(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.line)
        }
    }
}
