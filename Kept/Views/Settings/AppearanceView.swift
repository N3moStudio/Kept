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
                    VStack(spacing: 14) {
                        HStack(spacing: 0) {
                            ForEach([AppAppearance.system, .light, .dark], id: \.self) { option in
                                Button { appearance = option } label: {
                                    DisplaySample(mode: option)
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 14)
                                                .stroke(appearance == option ? Color.keptAccent : Color.keptHairline,
                                                        lineWidth: appearance == option ? 2 : 1)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityHidden(true)
                            }
                        }
                        display.pickerStyle(.segmented)
                    }.padding(.vertical, 6)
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

/// The system option previews both appearances. The native segmented
/// control immediately below is the single accessible selection control.
private struct DisplaySample: View {
    let mode: AppAppearance
    @Environment(\.habitTheme) private var theme

    var body: some View {
        ZStack {
            miniature.environment(\.colorScheme, mode == .dark ? .dark : .light)
            if mode == .system {
                miniature.environment(\.colorScheme, .dark)
                    .mask(alignment: .trailing) { Rectangle().frame(width: 29) }
            }
        }
        .frame(width: 58, height: 87)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var miniature: some View {
        VStack(alignment: .leading, spacing: 6) {
            Capsule().fill(Color.keptForeground).frame(width: 23, height: 4)
            VStack(spacing: 5) {
                ForEach([HabitColor.purple, .mint, .blue], id: \.self) { color in
                    HStack(spacing: 4) {
                        Circle().fill(color.color(in: theme)).frame(width: 6, height: 6)
                        Capsule().fill(Color.keptForegroundSecondary).frame(height: 2)
                    }
                }
            }.padding(5).background(Color.keptBackgroundSecondary, in: RoundedRectangle(cornerRadius: 6))
            Capsule().fill(Color.keptAccent).frame(height: 5)
        }
        .padding(7)
        .frame(width: 58, height: 87)
        .background(Color.keptBackground)
    }
}

#Preview {
    NavigationStack { AppearanceView() }
}
