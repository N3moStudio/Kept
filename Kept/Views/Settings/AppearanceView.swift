import SwiftUI
import KeptCore

struct AppearanceView: View {
    @AppStorage("personal.appearance") private var appearance: AppAppearance = .dark
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.appearanceAnnouncement) private var announcement

    private var display: some View {
        Picker("Display", selection: $appearance) {
            Text("System").tag(AppAppearance.system)
            Text("Light").tag(AppAppearance.light)
            Text("Dark").tag(AppAppearance.dark)
        }
        .accessibilityIdentifier("appearance.display")
    }

    var body: some View {
        Form {
            Section {
                if typeSize.isAccessibilitySize {
                    display.pickerStyle(.menu)
                } else {
                    display.pickerStyle(.segmented)
                }
            } header: {
                if !typeSize.isAccessibilitySize { StudioHeading("Display") }
            }
            .listRowBackground(Color.keptBackgroundSecondary)
            StudioSizeSection(surface: Color.keptBackgroundSecondary, symbolColor: Color.keptAccent)
            HabitThemeSection()
        }
        .keptSettingsPage()
        .keptSettingsAppearance()
        .navigationTitle("Appearance")
        .onAppear { announcement.retire() }
    }
}

#Preview {
    NavigationStack { AppearanceView() }
}
