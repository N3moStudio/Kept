import SwiftUI
import KeptCore

/// Display appearance and habit/trackers' color palette are separate choices.
struct AppearanceView: View {
    @AppStorage("personal.progressiveShading") private var progressiveShading = false
    @AppStorage("personal.appearance") private var appearance: AppAppearance = .system
    @Environment(\.appearanceAnnouncement) private var appearanceAnnouncement

    @AppStorage("personal.appPalette") private var appPalette = ""
    @AppStorage("personal.todayLayout") private var todayLayout = "list"
    @AppStorage(HabitThemeDefaults.key, store: HabitThemeDefaults.sharedDefaults)
    private var theme: HabitTheme = HabitThemeDefaults.defaultValue

    private var usesDarkCards: Bool {
        let palette = HabitTheme(rawValue: appPalette)?.current ?? theme.current
        return appearance == .dark && palette == .kept && theme.current == .kept
            && todayLayout == "cards" && !progressiveShading
    }

    private var darkCards: some View {
        Button {
            appPalette = HabitTheme.kept.rawValue
            theme = .kept
            todayLayout = "cards"
            progressiveShading = false
            appearance = .dark
        } label: {
            HStack(spacing: 12) {
                HStack(spacing: 3) {
                    ForEach([HabitColor.purple, .mint, .blue], id: \.self) { color in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(color.color(in: .kept))
                            .frame(width: 10, height: 10)
                    }
                }
                .padding(8)
                .background(Color.keptBackgroundSecondary.inPalette(.kept), in: RoundedRectangle(cornerRadius: 9))
                .environment(\.colorScheme, .dark)
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Dark Cards").font(.headline)
                    Text("Use Kept colors, dark mode and Today cards with standard shading.")
                        .font(.footnote)
                        .foregroundStyle(Color.keptForegroundSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: usesDarkCards ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(Color.keptAccent)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(usesDarkCards ? .isSelected : [])
        .accessibilityIdentifier("appearance.darkCards")
    }

    var body: some View {
        Form {
            Section("Display") {
                Picker("Appearance", selection: $appearance) {
                    Text("System").tag(AppAppearance.system)
                    Text("Light").tag(AppAppearance.light)
                    Text("Dark").tag(AppAppearance.dark)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("appearance.display")
                darkCards
            }
            .listRowBackground(Color.keptBackgroundSecondary)
            HabitThemeSection(isAppPalette: true)
            HabitThemeSection()
            Section {
                Toggle("Progressive shading", isOn: $progressiveShading)
                    .accessibilityIdentifier("appearance.progressiveShading")
            } footer: {
                Text("On Today cards, counter and timer squares get darker as you approach your goal. Empty days stay uncolored.")
            }.listRowBackground(Color.keptBackgroundSecondary)
        }
        .keptSettingsPage()
        .keptSettingsAppearance()
        .navigationTitle("Appearance")
        // Whichever way the user got here — Today's card or Settings —
        // they have found the screen, so Today stops announcing it.
        .onAppear { appearanceAnnouncement.retire() }
    }
}

#Preview("Appearance") {
    NavigationStack {
        AppearanceView()
    }
}

#Preview("Palettes") {
    NavigationStack {
        AppearanceView()
    }
    .environment(\.supporterPack, MockSupporterPackStore(isSupporter: true))
}

#Preview("Dark") {
    NavigationStack {
        AppearanceView()
    }
    .environment(\.supporterPack, MockSupporterPackStore(isSupporter: true))
    .preferredColorScheme(.dark)
}
