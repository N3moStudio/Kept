import SwiftUI
import KeptCore

struct AppearanceView: View {
    @AppStorage("personal.appearance") private var appearance: AppAppearance = .dark
    @Environment(\.appearanceAnnouncement) private var announcement

    var body: some View {
        Form {
            Section {
                Picker("Appearance", selection: $appearance) {
                    Text("System").tag(AppAppearance.system)
                    Text("Light").tag(AppAppearance.light)
                    Text("Dark").tag(AppAppearance.dark)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("appearance.display")
            } header: { StudioHeading("Display") }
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
