import SwiftUI
import KeptCore

struct HabitThemeSection: View {
    var body: some View {
        Section {
            ForEach(HabitTheme.selectable, id: \.self) { option in
                ThemeChoiceRow(option: option)
            }
        } header: {
            StudioHeading("Theme")
        } footer: {
            Text("Edit a habit or tracker to change its own color and icon.")
        }
        .listRowBackground(Color.keptBackgroundSecondary)
    }
}

/// Keep the checkmark and VoiceOver selection tied to the palette used by
/// the page, including when Form reuses a row after switching tabs.
private struct ThemeChoiceRow: View {
    let option: HabitTheme
    @Environment(\.habitTheme) private var renderedTheme

    var body: some View {
        let selected = renderedTheme.current == option
        Button {
            HabitThemeDefaults.setTheme(option)
        } label: {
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
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.automatic)
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] + 56 }
        .accessibilityLabel(Text(option.name))
        .accessibilityAddTraits(selected ? .isSelected : [])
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
