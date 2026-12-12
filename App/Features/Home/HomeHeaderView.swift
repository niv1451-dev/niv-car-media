import SwiftUI

struct HomeHeaderView: View {
    let showClock: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            HStack(spacing: 11) {
                BrandMark()
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: "NIV CAR MEDIA")
                        .font(.subheadline.weight(.bold))
                        .tracking(1.6)
                        .foregroundStyle(Theme.textPrimary)
                    // The hero below already says "הדרך שלך. המדיה שלך.", so the header
                    // carries a short descriptor instead of repeating the slogan.
                    Text(verbatim: "מולטימדיה לרכב")
                        .font(.caption2)
                        .tracking(2)
                        .foregroundStyle(Theme.textMuted)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 8)

            if showClock {
                TimelineView(.everyMinute) { context in
                    Text(context.date, format: .dateTime.hour().minute())
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(Theme.textPrimary.opacity(0.8))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(Color.white.opacity(0.03), in: .rect(cornerRadius: 12, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.line)
                        }
                }
                .accessibilityIdentifier("home.clock")
            }
        }
    }
}
