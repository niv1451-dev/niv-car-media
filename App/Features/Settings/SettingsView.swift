import NivCarMediaCore
import SwiftUI

struct SettingsView: View {
    @Bindable var model: HomeViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var isConfirmingReset = false
    /// Re-read when the app comes back from the iOS Settings app, where the user may have changed it.
    @State private var motionPermission = MotionDrivingMonitor.permissionSummary

    var body: some View {
        let style = ThemeStyle(model.theme)
        NavigationStack {
            Form {
                Group {
                Section {
                    NavigationLink {
                        ThemePickerView(model: model)
                    } label: {
                        LabeledContent {
                            Text(verbatim: "\(style.number) · \(style.name)")
                        } label: {
                            Label("בחירת עיצוב", systemImage: "paintpalette")
                        }
                    }
                    .accessibilityIdentifier("settings.theme")
                } header: {
                    Text("עיצוב")
                } footer: {
                    Text("ארבעה עיצובים לבחירה. העיצוב משנה רק את המראה, לא את הבטיחות.")
                }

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
                        .foregroundStyle(style.text)
                    LabeledContent("מצב זיהוי תנועה", value: model.isPassengerMode ? "זוהתה נסיעה – מצב נוסע, וידאו פתוח" : model.drivingState.settingsTitle)
                        .accessibilityIdentifier("settings.motionStatus")
                    LabeledContent("הרשאת תנועה וכושר", value: motionPermission)
                        .accessibilityIdentifier("settings.motionPermission")
                } header: {
                    Text("בטיחות")
                } footer: {
                    Text("""
                    כשמזוהה נסיעה, וידאו נחסם לנהג. החסימה נשארת עוד כדקה אחרי שהזיהוי נפסק, כדי שעצירה קצרה ברמזור לא תפתח וידאו.
                    כשלא מזוהה נסיעה, אין בכך הוכחה שהרכב חונה, ולכן כל פתיחת וידאו דורשת אישור.
                    הזיהוי מבוסס על חיישני הטלפון. הוא עוזר, אבל אינו מושלם ואינו תחליף לשיקול דעת. אם ההרשאה חסומה, אפשר להפעיל אותה בהגדרות iPhone > פרטיות ואבטחה > תנועה וכושר.
                    """)
                }

                Section {
                    Toggle("לשאול „האם אתה הנהג?” בזמן נסיעה", isOn: $model.asksIfDriver)
                        .accessibilityIdentifier("settings.asksIfDriver")
                } header: {
                    Text("נהג ונוסע")
                } footer: {
                    Text("""
                    כשמקישים על וידאו בזמן נסיעה, האפליקציה שואלת אם אתה הנהג. נהג: הווידאו נעול עד סוף הנסיעה. נוסע שמאשר: כל ששת השירותים נפתחים באייפון עד סוף הנסיעה, והכפתור „אני הנהג” נועל אותם שוב מיד. במסך הרכב (CarPlay) וידאו נשאר חסום בנסיעה.
                    התשובה לא נשמרת, והיא לא הוכחה: האפליקציה לא יכולה לדעת מי מחזיק בטלפון או אם המסך נראה לנהג. כשהשאלה כבויה, כל מי שמשתמש באפליקציה בנסיעה נחשב לנהג.
                    """)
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
                // Rows in the surface color of the chosen design.
                .listRowBackground(style.surface)
            }
            .scrollContentBackground(.hidden)
            .background { ThemeBackground(theme: model.theme) }
            .navigationTitle("הגדרות")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("סיום") { dismiss() }
                        .accessibilityIdentifier("settings.done")
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { motionPermission = MotionDrivingMonitor.permissionSummary }
            }
            .confirmationDialog("לאפס את כל ההגדרות?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
                Button("איפוס", role: .destructive) { model.resetAllSettings() }
                Button("ביטול", role: .cancel) {}
            } message: {
                Text("המועדפים, הסדר וההעדפות יחזרו לברירת המחדל, והעיצוב יחזור לעיצוב 1 (Noir).")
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
            "האתרים נפתחים ב-Safari. Netflix תמיד נפתחת באפליקציה (או בדף שלה ב-App Store), כי האתר שלה לא מנגן ב-iPhone."
        }
    }
}
