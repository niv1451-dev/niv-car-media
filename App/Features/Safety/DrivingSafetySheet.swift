import NivCarMediaCore
import SwiftUI

/// What the driving-safety sheet is showing.
enum DrivingPrompt {
    case askIfDriver(MediaService)
    case confirmPassenger(MediaService)
    case blocked(UserNotice)
}

extension HomeViewModel {
    /// The current driving-safety step, or `nil` when the sheet is closed.
    /// Order matters: a question in progress wins over an older notice.
    var drivingPrompt: DrivingPrompt? {
        if let service = pendingDriverQuestion { return .askIfDriver(service) }
        if let service = pendingPassengerConfirmation { return .confirmPassenger(service) }
        if let notice, notice.blockedService != nil { return .blocked(notice) }
        return nil
    }

    var isShowingDrivingPrompt: Bool {
        get { drivingPrompt != nil }
        set { if !newValue { dismissDrivingPrompt() } }
    }

    /// Closing the sheet never opens anything.
    func dismissDrivingPrompt() {
        cancelDriverQuestion()
        if notice?.blockedService != nil { notice = nil }
    }

    /// Notices that are not about driving (open failed, save failed) stay alerts.
    var isShowingAlertNotice: Bool {
        get { notice != nil && notice?.blockedService == nil }
        set { if !newValue { notice = nil } }
    }

    /// Navigation services offered as the safe alternative, in the user's
    /// order. Services the user hid from the home screen are not offered.
    var navigationAlternatives: [MediaService] {
        allServicesInOrder.filter { $0.drivingUsage == .allowedWhileDriving && !isHidden($0.id) }
    }
}

/// The one safety screen, shared by all four designs and styled by each:
/// "are you the driver?", the passenger confirmation, and "video is blocked".
///
/// It only calls the view model. Whether anything opens is decided there, by
/// SafetyPolicy, the same way in every design.
struct DrivingSafetySheet: View {
    @Bindable var model: HomeViewModel

    var body: some View {
        let style = ThemeStyle(model.theme)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                switch model.drivingPrompt {
                case let .askIfDriver(service):
                    askIfDriver(service, style: style)
                case let .confirmPassenger(service):
                    confirmPassenger(service, style: style)
                case let .blocked(notice):
                    blocked(notice, style: style)
                case nil:
                    EmptyView()
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 30)
            .padding(.bottom, 24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .animation(.smooth(duration: 0.25), value: stepKey)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background { ThemeBackground(theme: model.theme, driving: true) }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(style.background)
        .presentationCornerRadius(style.theme == .corsa ? 10 : 30)
        // No identifier on this container: SwiftUI would push it down to the
        // buttons and overwrite theirs. Tests find the steps by their titles.
    }

    private var stepKey: Int {
        switch model.drivingPrompt {
        case .askIfDriver: 1
        case .confirmPassenger: 2
        case .blocked: 3
        case nil: 0
        }
    }

    // MARK: Steps

    @ViewBuilder
    private func askIfDriver(_ service: MediaService, style: ThemeStyle) -> some View {
        SheetIcon(systemName: "steeringwheel", tint: style.caution, style: style)
        SheetTitle(text: "האם אתה הנהג?", identifier: "driver.question", style: style)
        SheetBody(style: style) {
            Text("זוהתה נסיעה, ו-\(service.displayName) הוא שירות וידאו.")
            Text("התשובה תקפה רק לנסיעה הזו ולא נשמרת. האפליקציה לא יכולה לדעת מי מחזיק בטלפון, ולכן היא סומכת על התשובה שלך.")
        }
        VStack(spacing: 12) {
            SheetButton(title: "כן, אני הנהג", kind: .primary, identifier: "driver.yes", style: style) {
                Task { await model.answerDriverQuestion(service, isDriver: true) }
            }
            SheetButton(title: "לא, אני נוסע", kind: .secondary, identifier: "driver.no", style: style) {
                Task { await model.answerDriverQuestion(service, isDriver: false) }
            }
            SheetButton(title: "ביטול", kind: .plain, identifier: "driver.cancel", style: style) {
                model.dismissDrivingPrompt()
            }
        }
        .padding(.top, 28)
    }

    @ViewBuilder
    private func confirmPassenger(_ service: MediaService, style: ThemeStyle) -> some View {
        SheetIcon(systemName: "person.fill.checkmark", tint: style.accent, style: style)
        SheetTitle(text: "אישור נוסע", identifier: "passenger.title", style: style)
        SheetBody(style: style) {
            Text("אני לא הנהג, ומסך הטלפון לא נראה ממושב הנהג. צפייה של הנהג בזמן נסיעה מסוכנת ואסורה על פי חוק.")
                .fontWeight(.semibold)
                .foregroundStyle(style.text)
        }
        Label {
            Text("האישור פותח את \(service.displayName) ואת כל השירותים באייפון עד סוף הנסיעה, בלי שאלות נוספות. במסך הרכב (CarPlay) וידאו נשאר חסום בנסיעה. אם הטלפון עובר לנהג, הקש „אני הנהג” והווידאו יינעל מיד.")
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "info.circle")
        }
        .font(.footnote)
        .foregroundStyle(style.text2)
        .padding(14)
        .background(style.surface, in: .rect(cornerRadius: min(style.cornerRadius, 16), style: .continuous))
        .padding(.top, 18)
        .accessibilityIdentifier("passenger.note")
        VStack(spacing: 12) {
            SheetButton(title: "אישור, אני נוסע", kind: .primary, identifier: "passenger.confirm", style: style) {
                Task { await model.confirmPassenger(service) }
            }
            SheetButton(title: "ביטול", kind: .plain, identifier: "passenger.cancel", style: style) {
                model.dismissDrivingPrompt()
            }
        }
        .padding(.top, 24)
    }

    @ViewBuilder
    private func blocked(_ notice: UserNotice, style: ThemeStyle) -> some View {
        SheetIcon(systemName: "lock.fill", tint: style.caution, style: style)
        SheetTitle(text: notice.title, identifier: "safety.title", style: style)
        SheetBody(style: style) {
            Text(notice.message)
        }
        let alternatives = model.navigationAlternatives
        if !alternatives.isEmpty {
            Text("ניווט זמין עכשיו")
                .font(style.heading(.subheadline))
                .foregroundStyle(style.text2)
                .padding(.top, 26)
                .padding(.bottom, 10)
            VStack(spacing: 10) {
                ForEach(alternatives) { service in
                    NavigationAlternativeButton(service: service, style: style) {
                        model.dismissDrivingPrompt()
                        Task { await model.select(service) }
                    }
                }
            }
        }
        SheetButton(title: "סגירה", kind: .secondary, identifier: "safety.close", style: style) {
            model.dismissDrivingPrompt()
        }
        .padding(.top, 22)
    }
}

// MARK: - Pieces

private struct SheetIcon: View {
    let systemName: String
    let tint: Color
    let style: ThemeStyle

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 26, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: 60, height: 60)
            .background(tint.opacity(0.13), in: iconShape)
            .overlay { iconShape.stroke(tint.opacity(0.45), lineWidth: 1) }
            .padding(.bottom, 18)
            .accessibilityHidden(true)
    }

    private var iconShape: AnyShape {
        style.theme == .corsa ? AnyShape(ChamferedRectangle(cut: 12)) : AnyShape(Circle())
    }
}

private struct SheetTitle: View {
    let text: String
    let identifier: String
    let style: ThemeStyle

    var body: some View {
        Text(verbatim: text)
            .font(titleFont)
            .foregroundStyle(style.text)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(identifier)
    }

    private var titleFont: Font {
        switch style.theme {
        case .grandTouring: AppFonts.hebrewSerif(size: 30, relativeTo: .title)
        case .corsa: .system(.title, weight: .heavy)
        case .noir: .system(.title, weight: .semibold)
        case .pure: .system(.title, weight: .medium)
        }
    }
}

private struct SheetBody<Content: View>: View {
    let style: ThemeStyle
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            content
        }
        .font(.body)
        .foregroundStyle(style.text2)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, 12)
    }
}

/// Large, full-width buttons (at least 56 pt tall) in each design's language.
struct SheetButton: View {
    enum Kind { case primary, secondary, plain }

    let title: LocalizedStringKey
    let kind: Kind
    let identifier: String
    let style: ThemeStyle
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(foreground)
                .frame(maxWidth: .infinity, minHeight: kind == .plain ? 48 : 56)
                .background { buttonBackground }
                .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
        .accessibilityIdentifier(identifier)
    }

    private var foreground: Color {
        switch kind {
        case .primary: style.onAccent
        case .secondary: style.text
        case .plain: style.text2
        }
    }

    @ViewBuilder
    private var buttonBackground: some View {
        switch (kind, style.theme) {
        case (.plain, _):
            Color.clear
        case (.primary, .corsa):
            ChamferedRectangle(cut: 12).fill(style.accent)
        case (.secondary, .corsa):
            ChamferedRectangle(cut: 12).fill(style.surfaceStrong)
                .overlay { ChamferedRectangle(cut: 12).strokeBorder(style.hairline, lineWidth: 1) }
        case (.primary, .grandTouring):
            Capsule().fill(LinearGradient(colors: [Color(hex: "#9C82FF"), Color(hex: "#5A8BFF")], startPoint: .leading, endPoint: .trailing))
        case (.primary, _):
            RoundedRectangle(cornerRadius: style.theme == .pure ? 16 : 28, style: .continuous).fill(style.accent)
        case (.secondary, .grandTouring):
            Capsule().fill(Color.white.opacity(0.07))
                .overlay { Capsule().strokeBorder(style.hairline, lineWidth: 1) }
        case (.secondary, _):
            RoundedRectangle(cornerRadius: style.theme == .pure ? 16 : 28, style: .continuous).fill(style.surfaceStrong)
                .overlay { RoundedRectangle(cornerRadius: style.theme == .pure ? 16 : 28, style: .continuous).strokeBorder(style.hairline, lineWidth: 1) }
        }
    }
}

private struct NavigationAlternativeButton: View {
    let service: MediaService
    let style: ThemeStyle
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ThemedServiceIcon(service: service, theme: style.theme, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: service.displayName)
                        .font(.headline)
                        .foregroundStyle(style.text)
                    Text("פתח ניווט")
                        .font(.caption)
                        .foregroundStyle(style.text3)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(style.text3)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(style.surface, in: shape)
            .overlay { shape.stroke(style.hairline, lineWidth: 1) }
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(Text("פתח את \(service.displayName)"))
        .accessibilityIdentifier("safety.navigate.\(service.id.rawValue)")
    }

    private var shape: AnyShape {
        style.theme == .corsa
            ? AnyShape(ChamferedRectangle(cut: 10))
            : AnyShape(RoundedRectangle(cornerRadius: min(style.cornerRadius, 18), style: .continuous))
    }
}

/// Shown at the top of the home screen in every design while passenger mode
/// is on, with a one-tap way back to the driver's rules.
struct PassengerModeBar: View {
    @Bindable var model: HomeViewModel

    var body: some View {
        let style = ThemeStyle(model.theme)
        HStack(spacing: 12) {
            Image(systemName: "person.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(style.caution)
                .frame(width: 32, height: 32)
                .background(style.caution.opacity(0.14), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text("מצב נוסע")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(style.text)
                Text("וידאו פתוח באייפון · לנוסע בלבד")
                    .font(.caption)
                    .foregroundStyle(style.text2)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("passenger.badge")
            Spacer(minLength: 8)
            Button {
                model.declareDriver()
            } label: {
                Text("אני הנהג")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(style.text)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(style.surfaceStrong, in: .capsule)
                    .overlay { Capsule().strokeBorder(style.hairline, lineWidth: 1) }
            }
            .buttonStyle(PressableStyle())
            .accessibilityHint(Text("מסיים את מצב הנוסע ונועל את הווידאו עד סוף הנסיעה."))
            .accessibilityIdentifier("passenger.end")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(style.surface.opacity(0.96))
        .overlay(alignment: .bottom) {
            Rectangle().fill(style.caution.opacity(0.5)).frame(height: 1)
        }
    }
}
