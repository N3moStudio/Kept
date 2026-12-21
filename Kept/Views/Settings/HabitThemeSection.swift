import SwiftUI
import KeptCore

struct HabitThemeSection: View {
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.horizontalSizeClass) private var width
    private var columnCount: Int {
        if size.isAccessibilitySize { return 1 }
        return width == .regular && size < .xxLarge ? 4 : 2
    }

    @AppStorage(HabitThemeDefaults.key, store: HabitThemeDefaults.sharedDefaults)
    private var theme: HabitTheme = HabitThemeDefaults.defaultValue

    var body: some View {
        Section {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12),
                                    count: columnCount), spacing: 12) {
                ForEach(HabitTheme.selectable, id: \.self) { option in
                    tile(option)
                }
            }
            .padding(.vertical, 8)
        } header: {
            Text("Theme")
        } footer: {
            Text("Edit a habit or Time Since tracker to change its own color and icon.")
        }
        .listRowBackground(Color.keptBackgroundSecondary)
    }

    private func tile(_ option: HabitTheme) -> some View {
        let selected = theme.current == option
        let accent = Color.keptAccent.inPalette(option)
        return Button { theme = option } label: {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(option.name).font(.headline)
                        .foregroundStyle(Color.keptForeground.inPalette(option))
                    Spacer(minLength: 2)
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(accent)
                }
                VStack(spacing: 5) {
                    ForEach([HabitColor.purple, .mint, .blue], id: \.self) { color in
                        HStack(spacing: 4) {
                            ForEach(0..<7, id: \.self) { index in
                                let offset = color == .purple ? 0 : (color == .mint ? 2 : 3)
                                let strength = [1.0, 0.6, 0.12, 1.0, 0.35, 1.0, 0.12][(index + offset) % 7]
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(color.color(in: option).opacity(strength))
                                    .aspectRatio(1, contentMode: .fit)
                            }
                        }
                    }
                }.frame(maxWidth: size.isAccessibilitySize ? 260 : .infinity)
            }
            .padding(12)
            .background(Color.keptBackground.inPalette(option), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16)
                .strokeBorder(selected ? accent : Color.keptDivider.inPalette(option), lineWidth: selected ? 2 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
