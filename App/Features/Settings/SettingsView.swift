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
                    .accessibilityIdentifier("settings.openMode")
                } header: {
                    Text("פתיחת שירותים")
                } footer: {
                    Text(model.openMode.explanation)
                }

                Section("תצוגה") {
                    Toggle("הצג שעון", isOn: $model.showClock)
                        .accessibilityIdentifier("settings.showClock")
                    Toggle("הצג הודעת בטיחות", isOn: $model.showSafetyNotice)
                        .accessibilityIdentifier("settings.showSafetyNotice")
                }

                Section {
                    Label("וידאו נפתח רק לאחר אישור שהרכב חונה", systemImage: "lock.shield")
                        .foregroundStyle(Theme.textPrimary)
                    LabeledContent("מצב זיהוי תנועה", value: model.drivingState.settingsTitle)
                        .accessibilityIdentifier("settings.motionStatus")
                } header: {
                    Text("בטיחות")
                } footer: {
                    Text("האפליקציה משתמשת ב-Core Motion כדי לזהות סימנים חיוביים של פעילות רכב. אם מזוהה נסיעה, פתיחת וידאו נחסמת. אם לא מזוהה נסיעה, אין בכך הוכחה שהרכב חונה: במצב לא ידוע עדיין נדרש אישור מפורש בכל ניסיון לפתוח וידאו. זיהוי התנועה הוא אמצעי עזר בלבד ואינו מנגנון בטיחות מוסמך.")
                }

                Section("משוב") {
                    Toggle("רטט במגע", isOn: $model.hapticsEnabled)
                        .accessibilityIdentifier("settings.hapticsEnabled")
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

private extension DrivingState {
    var settingsTitle: String {
        switch self {
        case .unknown: "לא ידוע – נדרש אישור חניה"
        case .parked: "חונה"
        case .driving: "זוהתה נסיעה – וידאו חסום"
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
