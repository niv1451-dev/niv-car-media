import NivCarMediaCore
import SwiftUI

struct SettingsView: View {
    @Bindable var model: HomeViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var isConfirmingReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("אופן פתיחה", selection: $model.openMode) {
                        ForEach(OpenMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                } header: {
                    Text("פתיחת שירותים")
                } footer: {
                    Text(model.openMode.explanation)
                }

                Section("תצוגה") {
                    Toggle("הצג שעון", isOn: $model.showClock)
                    Toggle("הצג הודעת בטיחות", isOn: $model.showSafetyNotice)
                }

                Section {
                    Toggle("בקש אישור לפני פתיחת וידאו", isOn: $model.confirmBeforeParkedOnly)
                } header: {
                    Text("בטיחות")
                } footer: {
                    Text("אם האפליקציה מזהה נסיעה, וידאו לא ייפתח בכלל. האישור נדרש כשמצב הרכב לא ידוע.")
                }

                Section("משוב") {
                    Toggle("רטט במגע", isOn: $model.hapticsEnabled)
                }

                Section {
                    Button("איפוס כל ההגדרות", role: .destructive) {
                        isConfirmingReset = true
                    }
                    .accessibilityIdentifier("settings.reset")
                }

                Section("אודות") {
                    LabeledContent("גרסה", value: AppInfo.version)
                    LabeledContent("CarPlay") {
                        Text("Waze ו-Google Maps זמינות ב-CarPlay דרך האפליקציות שלהן.")
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background { AppBackground() }
            .navigationTitle("הגדרות")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("סיום") { dismiss() }
                        .accessibilityIdentifier("settings.done")
                }
            }
            .confirmationDialog("לאפס את כל ההגדרות?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
                Button("איפוס", role: .destructive) { model.resetAllSettings() }
                Button("ביטול", role: .cancel) {}
            } message: {
                Text("המועדפים, הסדר וההעדפות יחזרו לברירת המחדל.")
            }
        }
    }
}

extension OpenMode {
    var title: String {
        switch self {
        case .preferApp: "באפליקציה, אם מותקנת"
        case .inAppBrowser: "בדפדפן בתוך NIV CAR MEDIA"
        case .systemBrowser: "ב-Safari"
        }
    }

    var explanation: String {
        switch self {
        case .preferApp:
            "אם האפליקציה של השירות מותקנת היא תיפתח. אחרת האתר ייפתח בתוך NIV CAR MEDIA (ל-Netflix: דף האפליקציה ב-App Store)."
        case .inAppBrowser:
            "האתרים נפתחים בתוך NIV CAR MEDIA. Netflix תמיד נפתחת באפליקציה, כי האתר שלה לא מנגן ב-iPhone."
        case .systemBrowser:
            "האתרים נפתחים ב-Safari."
        }
    }
}
