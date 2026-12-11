import NivCarMediaCore
import SwiftUI
import UIKit

/// Rounded app-style icon for a service.
///
/// If the asset catalog contains an image named `brand.logoAssetName`
/// (for example `logo.waze`), it is used. Otherwise a neutral glyph is drawn.
/// Only add official logos after checking each brand's guidelines
/// (App Review 4.1(c) and 5.2.1).
struct ServiceIconView: View {
    let brand: BrandStyle
    var size: CGFloat = 54

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(Color(brand.background))
            if let logo = UIImage(named: brand.logoAssetName) {
                Image(uiImage: logo)
                    .resizable()
                    .scaledToFit()
                    .padding(size * 0.16)
            } else {
                glyph
            }
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.35), radius: 9, y: 6)
        // Icons must never mirror in RTL (a mirrored "play" or "N" looks wrong).
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var glyph: some View {
        switch brand.glyph {
        case let .symbol(name):
            Image(systemName: name)
                .font(.system(size: size * 0.42, weight: .bold))
                .foregroundStyle(Color(brand.foreground))
        case let .text(text):
            Text(verbatim: text)
                .font(.system(size: size * 0.46, weight: .black, design: .rounded))
                .foregroundStyle(Color(brand.foreground))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, size * 0.08)
        }
    }
}

/// The "N" brand mark in the header.
struct BrandMark: View {
    var body: some View {
        Text(verbatim: "N")
            .font(.system(size: 21, weight: .black, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .background(
                LinearGradient(colors: [Theme.markTop, Theme.markBottom], startPoint: .topLeading, endPoint: .bottomTrailing),
                in: .rect(cornerRadius: 15, style: .continuous)
            )
            .shadow(color: Theme.markBottom.opacity(0.35), radius: 13, y: 8)
            .accessibilityHidden(true)
    }
}
