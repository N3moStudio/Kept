import SwiftUI
import KeptCore

/// Each row chooses one palette. The dots are previews, not extra settings.
struct HabitThemeSection: View {
    var isAppPalette = false
    @AppStorage("personal.appPalette") private var appPalette = ""
    private var selected: HabitTheme {
        isAppPalette ? (HabitTheme(rawValue: appPalette)?.current ?? theme.current) : theme.current
    }
    @Environment(\.dynamicTypeSize) private var size
    @AppStorage(HabitThemeDefaults.key, store: HabitThemeDefaults.sharedDefaults)
    private var theme: HabitTheme = HabitThemeDefaults.defaultValue

    var body: some View {
        Section {
            LazyVGrid(columns: size.isAccessibilitySize
                      ? [GridItem(.flexible())]
                      : [GridItem(.adaptive(minimum: 140), spacing: 12)], spacing: 12) {
                ForEach(HabitTheme.selectable, id: \.self) { option in
                    Button {
                        if isAppPalette {
                            appPalette = option.rawValue
                        } else {
                            // Freeze the inherited app palette before changing habit colors.
                            if appPalette.isEmpty { appPalette = theme.current.rawValue }
                            theme = option
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                            if isAppPalette {
                                VStack(alignment: .leading, spacing: 4) {
                                    RoundedRectangle(cornerRadius: 3).fill(Color.keptAccent.inPalette(option)).frame(width: 30, height: 5)
                                    RoundedRectangle(cornerRadius: 4).fill(Color.keptBackgroundSecondary.inPalette(option)).frame(height: 16)
                                    RoundedRectangle(cornerRadius: 3).fill(Color.keptForegroundSecondary.inPalette(option)).frame(width: 22, height: 3)
                                }.frame(width: 54).accessibilityHidden(true)
                            } else {
                            HStack(spacing: 4) {
                                ForEach([HabitColor.purple, .mint, .blue], id: \.self) { color in
                                    Circle().fill(color.color(in: option)).frame(width: 12, height: 12)
                                }
                            }
                            .accessibilityHidden(true)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: option == selected ? "checkmark.circle.fill" : "circle")
                                .fontWeight(.semibold).foregroundStyle(Color.keptAccent.inPalette(option))
                                .accessibilityHidden(true)
                            }
                            Text(option.name).font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.keptForeground.inPalette(option))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, minHeight: 88, alignment: .leading)
                        .background(Color.keptBackground.inPalette(option), in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(option == selected ? Color.keptAccent.inPalette(option) : Color.keptDivider.inPalette(option), lineWidth: option == selected ? 2 : 1))
                        .contentShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .environment(\.habitTheme, option)
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(option.name))
                    .accessibilityAddTraits(option == selected ? [.isButton, .isSelected] : .isButton)
                    .accessibilityIdentifier(isAppPalette ? "settings.appPalette.\(option.rawValue)" : AccessibilityID.Settings.habitThemeRow(option.rawValue))
                }
            }.padding(.vertical, 8)
        } header: {
            Text(isAppPalette ? "App theme" : "Habit colors").foregroundStyle(Color.keptForegroundSecondary)
        } footer: {
            Text(isAppPalette ? "Changes backgrounds, cards, text and accents throughout the app." : "Changes habit and tracker colors independently. Your individual color choices stay saved.")
                .foregroundStyle(Color.keptForegroundSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .listRowBackground(Color.keptBackgroundSecondary)
    }
}

extension HabitTheme {
    var name: LocalizedStringKey {
        switch self {
        case .kept: "Kept"
        case .classic: "Classic"
        case .muted: "Muted"
        case .vivid: "Vivid"
        case .autumn: "Autumn"
        case .monochromeSage: "Sage"
        }
    }
}

#Preview {
    Form { HabitThemeSection() }
        .scrollContentBackground(.hidden)
        .background(Color.keptBackground)
}
