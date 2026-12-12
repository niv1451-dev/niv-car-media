import NivCarMediaCore
import SwiftUI

/// Design 3: sport. Carbon black, signal yellow, cut corners and condensed
/// italic numbers. The centerpiece is a rev-counter style gauge that shows
/// the time: the arc fills with the minutes of the hour. While driving an
/// orange DRIVE strip appears and the video tiles get warning stripes and a lock.
struct CorsaHomeLayout: View {
    let context: HomeLayoutContext
    let style = ThemeStyle(.corsa)

    var body: some View {
        let model = context.model
        let status = context.status
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                topRow
                if status.isDriverMode {
                    CorsaHazardStrip(status: status, style: style)
                        .padding(.top, 8)
                } else {
                    RacingStripes(style: style)
                        .padding(.top, 4)
                }
                CorsaGauge(status: status, showClock: model.showClock, style: style, diameter: status.isDriverMode ? 250 : 236)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                HomeDate(font: .system(.footnote, weight: .semibold).width(.condensed), color: style.text2)
                    .tracking(1.2)
                    .frame(maxWidth: .infinity)
                HStack {
                    Spacer(minLength: 0)
                    FilterToggle(context: context, style: style, font: .footnote)
                }
                .padding(.top, 6)
                if let reason = model.emptyReason {
                    ThemedEmptyState(reason: reason, style: style, onShowAll: { model.showAllServices() }, onArrange: context.openArrange)
                        .padding(.top, 6)
                } else {
                    if !context.navigationServices.isEmpty {
                        CorsaLabel(title: "ניווט", style: style)
                        HStack(spacing: 14) {
                            ForEach(context.navigationServices) { service in
                                CorsaNavButton(service: service, context: context, style: style, large: status.isDriverMode)
                            }
                        }
                        .padding(.horizontal, 8)
                    }
                    CorsaLabel(title: entertainmentTitle(status), style: style)
                        .padding(.top, 6)
                    tiles(moving: status.isDriverMode)
                }
                if model.showSafetyNotice {
                    SafetyHint(status: status, style: style)
                        .padding(.top, 22)
                }
                VersionFooter(style: style)
                    .padding(.top, 22)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background { ThemeBackground(theme: .corsa, driving: status.isDriverMode) }
    }

    private var topRow: some View {
        HStack(spacing: 10) {
            BrandMark(theme: .corsa, size: 30)
            Text(verbatim: "NIV CAR MEDIA")
                .font(.system(.subheadline, weight: .bold).width(.condensed).italic())
                .tracking(2)
                .foregroundStyle(style.text)
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityIdentifier("home.layout.corsa")
            Spacer(minLength: 8)
            HomeTopButtons(context: context, theme: .corsa, arrangeSymbol: "square.grid.2x2.fill", settingsSymbol: "gearshape.fill", spacing: 8)
        }
        .frame(minHeight: 56)
    }

    private func entertainmentTitle(_ status: DriveStatus) -> LocalizedStringKey {
        switch status {
        case .driving: "בידור · נפתח בחניה"
        case .passenger: "בידור · פתוח לנוסע"
        case .unknown, .parked: "בידור · באישור חניה"
        }
    }

    @ViewBuilder
    private func tiles(moving: Bool) -> some View {
        let services = context.watchServices
        if services.isEmpty {
            Text("אין שירותי צפייה בתצוגה הזו.")
                .font(.footnote)
                .foregroundStyle(style.text3)
                .padding(.vertical, 8)
        } else {
            // Two columns. Not lazy: there are at most four tiles, and every one
            // must exist for VoiceOver and UI tests even below the fold.
            let rows: [[MediaService]] = stride(from: 0, to: services.count, by: 2).map { start in
                Array(services[start..<min(start + 2, services.count)])
            }
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                ForEach(rows.indices, id: \.self) { index in
                    GridRow {
                        ForEach(rows[index]) { service in
                            CorsaTile(service: service, context: context, style: style, height: moving ? 60 : 56)
                        }
                        if rows[index].count == 1 {
                            Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Pieces

private struct RacingStripes: View {
    let style: ThemeStyle

    var body: some View {
        let opacities: [Double] = [1, 0.6, 0.3]
        HStack(spacing: 6) {
            ForEach(0..<3, id: \.self) { index in
                Parallelogram(lean: 1.2)
                    .fill(style.accent.opacity(opacities[index]))
                    .frame(width: 18, height: 5)
            }
            LinearGradient(colors: [style.accent, Color(hex: "#333333"), Color(hex: "#222222")], startPoint: .leading, endPoint: .trailing)
                .frame(height: 1)
        }
        .frame(height: 14)
        .accessibilityHidden(true)
    }
}

private struct CorsaHazardStrip: View {
    let status: DriveStatus
    let style: ThemeStyle

    var body: some View {
        HStack(spacing: 0) {
            ZStack {
                HazardStripes(color: Color(hex: "#E2410F"), spacing: 20)
                    .background(Color(hex: "#FF4D1A"))
                Text(verbatim: "DRIVE")
                    .font(.system(size: 22, weight: .heavy).width(.condensed))
                    .tracking(3)
                    .foregroundStyle(Color(hex: "#120500"))
                    .environment(\.layoutDirection, .leftToRight)
            }
            .frame(width: 104)
            // Only the driver sees this strip; passenger mode keeps the normal layout.
            Text("בנסיעה · בידור נעול")
                .font(.system(.subheadline, weight: .heavy))
                .foregroundStyle(style.text)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: 54)
        .background(Color(hex: "#1A0D08"))
        .clipShape(ChamferedRectangle(cut: 12))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("home.status")
    }
}

/// The time as a rev counter: a 270° arc that fills with the minutes of the
/// hour, tick marks every minute, and the clock and vehicle state in the hub.
private struct CorsaGauge: View {
    let status: DriveStatus
    let showClock: Bool
    let style: ThemeStyle
    let diameter: CGFloat

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            let minute = Calendar.current.component(.minute, from: timeline.date)
            let progress = showClock ? Double(minute) / 60 : 0
            ZStack {
                GaugeDial(progress: progress, moving: status.isDriverMode)
                Circle()
                    .fill(RadialGradient(colors: [Color(hex: "#1A1A1A"), Color(hex: "#0B0B0B")], center: UnitPoint(x: 0.5, y: 0.3), startRadius: 0, endRadius: diameter * 0.32))
                    .overlay { Circle().strokeBorder(Color(hex: "#333333"), lineWidth: 1) }
                    .shadow(color: .black.opacity(0.7), radius: 14, y: 10)
                    .frame(width: diameter * 0.6, height: diameter * 0.6)
                VStack(spacing: 4) {
                    if showClock {
                        HomeClock(font: style.display(diameter * 0.2), color: style.text)
                    }
                    Text(verbatim: status.code)
                        .font(.system(size: showClock ? diameter * 0.055 : diameter * 0.09, weight: .heavy).width(.condensed).italic())
                        .tracking(2.5)
                        .foregroundStyle(status.isDriverMode ? style.caution : style.accent)
                        .accessibilityLabel(Text(verbatim: status.title))
                        .accessibilityIdentifier(status.isDriverMode ? "home.gauge.state" : "home.status")
                }
                .frame(width: diameter * 0.56)
            }
            .frame(width: diameter, height: diameter)
        }
        // A gauge turns clockwise in every language.
        .environment(\.layoutDirection, .leftToRight)
    }
}

private struct GaugeDial: View {
    let progress: Double
    let moving: Bool

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) / 2 - 10
            func point(_ degrees: Double, _ r: CGFloat) -> CGPoint {
                let angle = degrees * .pi / 180
                return CGPoint(x: center.x + r * CGFloat(cos(angle)), y: center.y + r * CGFloat(sin(angle)))
            }
            func arc(from start: Double, to end: Double, radius r: CGFloat) -> Path {
                var path = Path()
                let steps = max(2, Int((end - start) / 2))
                for step in 0...steps {
                    let p = point(start + (end - start) * Double(step) / Double(steps), r)
                    if step == 0 { path.move(to: p) } else { path.addLine(to: p) }
                }
                return path
            }

            // Track and progress: 135° (bottom left) clockwise to 405° (bottom right).
            context.stroke(arc(from: 135, to: 405, radius: radius), with: .color(Color(hex: "#222222")), lineWidth: 7)
            let fillEnd = moving ? Color(hex: "#FF5A1F") : Color(hex: "#FFC400")
            if progress > 0 {
                context.stroke(
                    arc(from: 135, to: 135 + 270 * progress, radius: radius),
                    with: .linearGradient(Gradient(colors: [Color(hex: "#FF9F00"), fillEnd]), startPoint: CGPoint(x: 0, y: size.height), endPoint: CGPoint(x: size.width, y: 0)),
                    lineWidth: 7
                )
            }

            // A tick every minute, a longer one every five.
            for tick in 0...60 {
                let degrees = 135 + 270 * Double(tick) / 60
                let major = tick % 5 == 0
                let done = progress > 0 && Double(tick) / 60 <= progress
                var line = Path()
                line.move(to: point(degrees, radius - 12))
                line.addLine(to: point(degrees, radius - (major ? 24 : 17)))
                let color: Color = done
                    ? (major ? Color(hex: "#FFC400") : Color(hex: "#8A6A00"))
                    : (major ? Color(hex: "#5A5A5A") : Color(hex: "#2E2E2E"))
                context.stroke(line, with: .color(color), lineWidth: major ? 2.4 : 1.4)
            }

            if progress > 0 {
                let tip = point(135 + 270 * progress, radius)
                let dot = Path(ellipseIn: CGRect(x: tip.x - 6.5, y: tip.y - 6.5, width: 13, height: 13))
                context.fill(dot, with: .color(.white))
                context.stroke(dot, with: .color(fillEnd), lineWidth: 2.5)
            }
        }
        .accessibilityHidden(true)
    }
}

private struct CorsaLabel: View {
    let title: LocalizedStringKey
    let style: ThemeStyle

    var body: some View {
        HStack(spacing: 8) {
            Parallelogram(lean: 0.36)
                .fill(style.accent)
                .frame(width: 12, height: 10)
            Text(title)
                .font(.system(.callout, weight: .heavy))
                .foregroundStyle(style.text2)
        }
        .padding(.horizontal, 2)
        .padding(.top, 16)
        .padding(.bottom, 9)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

private struct CorsaNavButton: View {
    let service: MediaService
    let context: HomeLayoutContext
    let style: ThemeStyle
    let large: Bool

    var body: some View {
        let shape = Parallelogram(lean: 0.25)
        Button {
            context.select(service)
        } label: {
            HStack(spacing: 10) {
                ServiceGlyph(service: service, size: large ? 22 : 19, weight: .bold, condensedText: true, color: Color(service.brand.glow))
                Text(verbatim: service.id == .googleMaps ? "MAPS" : service.displayName.uppercased())
                    .font(.system(size: large ? 24 : 21, weight: .bold).width(.condensed).italic())
                    .tracking(1.5)
                    .foregroundStyle(style.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if context.isFavorite(service) {
                    FavoriteMark(style: style, size: 10)
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity, minHeight: large ? 66 : 58)
            .background(LinearGradient(colors: [Color(hex: "#1B1B1B"), Color(hex: "#111111")], startPoint: .top, endPoint: .bottom), in: shape)
            .overlay(alignment: .leading) {
                // The yellow edge on the start side (the right in Hebrew).
                Rectangle().fill(style.accent).frame(width: 4)
            }
            .clipShape(shape)
            .overlay { shape.stroke(Color(hex: "#2C2C2C"), lineWidth: 1) }
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .serviceTile(service, context: context)
    }
}

private struct CorsaTile: View {
    let service: MediaService
    let context: HomeLayoutContext
    let style: ThemeStyle
    let height: CGFloat

    var body: some View {
        let locked = context.isLocked(service)
        let brand = Color(service.brand.glow)
        let shape = ChamferedRectangle(cut: 12)
        Button {
            context.select(service)
        } label: {
            HStack(spacing: 12) {
                ServiceGlyph(service: service, size: 20, weight: .bold, condensedText: true, color: brand)
                    .frame(width: 30)
                    .opacity(locked ? 0.35 : 1)
                Text(verbatim: service.displayName.uppercased())
                    .font(.system(size: 18, weight: .heavy).width(.condensed))
                    .tracking(service.id == .channel13 ? 0 : 1.2)
                    .foregroundStyle(style.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .opacity(locked ? 0.35 : 1)
                Spacer(minLength: 4)
                if locked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(style.caution)
                } else if context.isFavorite(service) {
                    FavoriteMark(style: style, size: 12)
                }
            }
            .padding(.leading, 16)
            .padding(.trailing, 12)
            .frame(maxWidth: .infinity, minHeight: height)
            .background {
                ZStack {
                    LinearGradient(colors: [Color(hex: "#171717"), Color(hex: "#0E0E0E")], startPoint: .top, endPoint: .bottom)
                    CarbonWeave()
                    if locked {
                        HazardStripes(color: style.caution.opacity(0.16), spacing: 16)
                    }
                }
            }
            .overlay(alignment: .leading) {
                // Brand stripe on the start side (the right in Hebrew).
                Rectangle().fill(brand).frame(width: 4)
            }
            .clipShape(shape)
            .overlay { shape.strokeBorder(Color(hex: "#262626"), lineWidth: 1) }
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .serviceTile(service, context: context)
    }
}
