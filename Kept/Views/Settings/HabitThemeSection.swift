import SwiftUI
import KeptCore

struct HabitThemeSection: View {
    @Environment(\.dynamicTypeSize) private var size
    @AppStorage(HabitThemeDefaults.key, store: HabitThemeDefaults.sharedDefaults)
    private var theme: HabitTheme = HabitThemeDefaults.defaultValue

    var body: some View {
        Section {
            if DesignStudy.current == .grid || DesignStudy.current == .days {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12),
                                        count: size.isAccessibilitySize ? 1 : 2), spacing: 12) {
                    ForEach(HabitTheme.selectable, id: \.self) { option in
                        tile(option)
                    }
                }
                .padding(.vertical, 8)
            } else {
                ForEach(HabitTheme.selectable, id: \.self) { option in
                    row(option)
                }
            }
        } header: {
            Text("Theme")
        } footer: {
            Text("Edit a habit or Time Since tracker to change its own color and icon.")
        }
        .listRowBackground(Color.keptBackgroundSecondary)
    }

    private func row(_ option: HabitTheme) -> some View {
        let selected = theme.current == option
        return Button { theme = option } label: {
            HStack(spacing: 14) {
                if DesignStudy.current == .rings {
                    ZStack {
                        ForEach(0..<3, id: \.self) { index in
                            let color: HabitColor = [HabitColor.purple, HabitColor.mint, HabitColor.blue][index]
                            Circle().trim(from: 0, to: 0.84 - Double(index) * 0.13)
                                .stroke(color.color(in: option), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                .rotationEffect(.degrees(-90)).padding(CGFloat(5 + index * 5))
                        }
                    }
                    .frame(width: 46, height: 46)
                    .background(Color.keptBackground.inPalette(option), in: RoundedRectangle(cornerRadius: 12))
                } else {
                    HStack(spacing: 0) {
                        ForEach([HabitColor.purple, .mint, .blue], id: \.self) { color in
                            Rectangle().fill(color.color(in: option))
                        }
                    }.frame(width: 48, height: 32)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                Text(option.name).font(.headline).foregroundStyle(Color.keptForeground.inPalette(option))
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(Color.keptAccent.inPalette(option)).font(.title3)
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(Color.keptBackground.inPalette(option), in: RoundedRectangle(cornerRadius: 15))
            .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(Color.keptAccent.inPalette(option).opacity(selected ? 1 : 0.12), lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowSeparator(.hidden)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(AccessibilityID.Settings.habitThemeRow(option.rawValue))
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
                if DesignStudy.current == .days {
                    HStack(alignment: .bottom, spacing: 5) {
                        ForEach(0..<7, id: \.self) { i in
                            let height: CGFloat = [27, 36, 19, 49, 34, 43, 25][i]
                            Capsule().fill([HabitColor.purple, HabitColor.mint, HabitColor.blue][i % 3].color(in: option)).frame(height: height)
                        }
                    }
                } else {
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
                }.frame(maxWidth: 180)
                }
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
        default: "Kept"
        }
    }
}
