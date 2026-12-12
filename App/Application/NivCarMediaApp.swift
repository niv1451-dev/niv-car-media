import NivCarMediaCore
import SwiftUI

@main
struct NivCarMediaApp: App {
    @State private var model = AppEnvironment.makeHomeViewModel()

    var body: some Scene {
        WindowGroup {
            HomeView(model: model)
                .overlay(alignment: .bottomLeading) {
                    if AppEnvironment.isUITesting {
                        UITestLaunchProbe()
                    }
                }
                .preferredColorScheme(.dark)
                // The product is Hebrew-first; force RTL even if the device language is English.
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he_IL"))
                // Switches, pickers and links follow the chosen design.
                .tint(ThemeStyle(model.theme).accent)
        }
    }
}
