import SwiftUI
import KeptCore

/// Introduces Appearance until it is opened or the card is dismissed.
struct AppearanceAnnouncementBanner: View {
    /// Opens Appearance — which retires the card on its own.
    let onOpen: () -> Void
    /// Dismisses the card for good.
    let onHide: () -> Void

    var body: some View {
        TodayNoticeCard(
            systemImage: "paintpalette",
            message: "Pick a theme in Settings › Appearance. You can change each habit’s color and icon when you edit it.",
            primaryTitle: "Open Appearance",
            primaryIdentifier: AccessibilityID.Today.appearanceAnnouncementOpenButton,
            onPrimary: onOpen,
            hideIdentifier: AccessibilityID.Today.appearanceAnnouncementHideButton,
            onHide: onHide
        )
    }
}

// MARK: - Previews

private struct AppearanceAnnouncementPreviewList: View {
    var body: some View {
        List {
            Section {
                Text(verbatim: "Meditate")
                    .padding(.vertical, KeptSpace.s2)
                    .listRowBackground(Color.keptBackgroundSecondary)
                Text(verbatim: "Read")
                    .padding(.vertical, KeptSpace.s2)
                    .listRowBackground(Color.keptBackgroundSecondary)
            }
            Section {
                AppearanceAnnouncementBanner(onOpen: {}, onHide: {})
                    .todayNoticeCardRow()
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.keptBackground.ignoresSafeArea())
    }
}

#Preview("In place") {
    AppearanceAnnouncementPreviewList()
}

#Preview("Dark") {
    AppearanceAnnouncementPreviewList()
        .preferredColorScheme(.dark)
}

#Preview("Dynamic Type XXXL") {
    AppearanceAnnouncementPreviewList()
        .environment(\.dynamicTypeSize, .accessibility3)
}
