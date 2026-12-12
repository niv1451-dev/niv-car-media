import NivCarMediaCore
import SwiftUI

private enum HomeSheet: String, Identifiable {
    case settings
    case arrange

    var id: String { rawValue }
}

/// The home screen. It picks the layout of the chosen design and wraps it in
/// the safety presentation that is the same in every design: the parked
/// confirmation, the driving-safety sheet (driver question, passenger
/// confirmation, video blocked) and the passenger-mode bar.
struct HomeView: View {
    @Bindable var model: HomeViewModel
    @State private var activeSheet: HomeSheet?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let context = HomeLayoutContext(
            model: model,
            openSettings: { activeSheet = .settings },
            openArrange: { activeSheet = .arrange }
        )
        ThemeHomeLayout(theme: model.theme, context: context)
            .animation(.smooth(duration: 0.35), value: model.drivingState)
            .animation(.snappy, value: model.visibleServices.map(\.id))
            .safeAreaInset(edge: .top, spacing: 0) {
                if model.isPassengerMode {
                    PassengerModeBar(model: model)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .animation(.smooth(duration: 0.25), value: model.isPassengerMode)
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
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .settings:
                    SettingsView(model: model)
                case .arrange:
                    ArrangeServicesView(model: model)
                }
            }
            .sheet(isPresented: $model.isShowingDrivingPrompt) {
                DrivingSafetySheet(model: model)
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
                isPresented: $model.isShowingAlertNotice,
                presenting: model.notice
            ) { _ in
                Button("הבנתי", role: .cancel) {}
            } message: { notice in
                Text(notice.message)
            }
    }

}

/// The home layout of one design. Also drawn, scaled down, as the live
/// preview in the design picker.
struct ThemeHomeLayout: View {
    let theme: AppTheme
    let context: HomeLayoutContext

    var body: some View {
        switch theme {
        case .noir:
            NoirHomeLayout(context: context)
        case .grandTouring:
            GrandTouringHomeLayout(context: context)
        case .corsa:
            CorsaHomeLayout(context: context)
        case .pure:
            PureHomeLayout(context: context)
        }
    }
}
