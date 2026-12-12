import NivCarMediaCore
import SwiftUI

/// Reorder, hide and favorite services. Uses a List in edit mode because it
/// gives reliable drag handles, VoiceOver support and works on every screen size.
struct ArrangeServicesView: View {
    @Bindable var model: HomeViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(model.allServicesInOrder) { service in
                        ArrangeRow(
                            service: service,
                            isVisible: !model.isHidden(service.id),
                            isFavorite: model.isFavorite(service.id),
                            onToggleVisible: { model.setHidden(service.id, !model.isHidden(service.id)) },
                            onToggleFavorite: { model.toggleFavorite(service.id) }
                        )
                        .accessibilityAction(named: "הזז למעלה") { model.moveService(service.id, by: -1) }
                        .accessibilityAction(named: "הזז למטה") { model.moveService(service.id, by: 1) }
                    }
                    .onMove { source, destination in
                        model.moveServices(fromOffsets: source, toOffset: destination)
                    }
                } footer: {
                    Text("גרור את הידית כדי לשנות את הסדר. אפליקציה מוסתרת לא תופיע במסך הבית.")
                }

                Section {
                    Button("החזר לסדר המקורי", systemImage: "arrow.counterclockwise") {
                        model.resetLayout()
                    }
                    // A List in edit mode ignores row taps; borderless buttons still fire.
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("arrange.reset")
                }
            }
            .environment(\.editMode, .constant(.active))
            .scrollContentBackground(.hidden)
            .background { AppBackground() }
            .navigationTitle("סידור האפליקציות")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("סיום") { dismiss() }
                        .accessibilityIdentifier("arrange.done")
                }
            }
        }
    }
}

private struct ArrangeRow: View {
    let service: MediaService
    let isVisible: Bool
    let isFavorite: Bool
    let onToggleVisible: () -> Void
    let onToggleFavorite: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ServiceIconView(brand: service.brand, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: service.displayName)
                    .font(.body.weight(.semibold))
                Text(verbatim: service.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .opacity(isVisible ? 1 : 0.45)

            Spacer(minLength: 8)

            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .foregroundStyle(isFavorite ? Theme.favorite : Color.secondary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(isFavorite ? Text("הסר את \(service.displayName) מהמועדפים") : Text("הוסף את \(service.displayName) למועדפים"))
            .accessibilityAddTraits(isFavorite ? .isSelected : [])
            .accessibilityIdentifier("arrange.favorite.\(service.id.rawValue)")

            Button(action: onToggleVisible) {
                Image(systemName: isVisible ? "eye" : "eye.slash")
                    .foregroundStyle(isVisible ? Theme.accent : Color.secondary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(isVisible ? Text("הסתר את \(service.displayName) ממסך הבית") : Text("הצג את \(service.displayName) במסך הבית"))
            .accessibilityIdentifier("arrange.visibility.\(service.id.rawValue)")
        }
        // No identifier on the HStack itself: SwiftUI would push it down to the
        // child buttons and overwrite their identifiers (breaks UI tests).
    }
}
