import SwiftUI
import KeptCore

struct HabitThemeSection: View {
    @AppStorage(HabitThemeDefaults.key, store: HabitThemeDefaults.sharedDefaults)
    private var theme: HabitTheme = HabitThemeDefaults.defaultValue

    var body: some View {
        Section {
            ForEach(HabitTheme.selectable, id: \.self) { option in
                themeRow(option)
            }
        } header: {
            StudioHeading("Theme")
        } footer: {
            Text("Edit a habit or Time Since tracker to change its own color and icon.")
        }
        .listRowBackground(Color.keptBackgroundSecondary)
    }

    // The nine studio palettes keep the same habit colors. Sample the
    // surrounding interface instead, in the current light or dark mode.
    private func themeRow(_ option: HabitTheme) -> some View {
        let selected = theme.current == option
        return Button { theme = option } label: {
            HStack(spacing: 14) {
                HStack(spacing: -6) {
                    let samples: [Color] = [.keptBackground, .keptBackgroundSecondary, .keptAccent]
                    ForEach(samples.indices, id: \.self) { index in
                        let color = samples[index]
                        Circle()
                            .fill(color.inPalette(option))
                            .overlay(Circle().strokeBorder(Color.keptForeground.opacity(0.18), lineWidth: 0.8))
                            .frame(width: 18, height: 18)
                    }
                }
                .accessibilityHidden(true)
                Text(option.name)
                    .font(.body.weight(selected ? .semibold : .regular))
                    .foregroundStyle(Color.keptForeground)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(selected ? Color.keptAccent : Color.keptForegroundSecondary)
                    .accessibilityHidden(true)
            }
        }
        .buttonStyle(StudioAction(kind: .row))
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] + 56 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(option.name))
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier(AccessibilityID.Settings.habitThemeRow(option.rawValue))
    }
}

extension HabitTheme {
    var name: LocalizedStringKey {
        switch current {
        case .tide: "Tide"
        case .iris: "Iris"
        case .ember: "Ember"
        case .porcelain: "Porcelain"
        case .sand: "Sand"
        case .glacier: "Glacier"
        case .afterhours: "Afterhours"
        case .ion: "Ion"
        case .copper: "Copper"
        case .bloom: "Bloom"
        case .blueprint: "Blueprint"
        case .titanium: "Titanium"
        default: "Kept"
        }
    }
}
