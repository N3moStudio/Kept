import SwiftUI
import KeptCore

/// Grid of curated SF Symbols. The selected icon renders on a fill in
/// the habit's hue, its glyph in the page colour; others sit in a
/// neutral fill with the glyph in the hue's ink — the base itself is
/// under 3:1 on the hairline for half the palette.
struct HabitIconPicker: View {
    @Environment(\.habitTheme) private var habitTheme
    @Binding var selection: String
    var tint: HabitColor
    var symbols: [String] = HabitIcon.curated

    @State private var expanded = false

    private var visible: [String] {
        if expanded { return symbols }
        var top = Array(symbols.prefix(10))
        if top.count == 10 && !top.contains(selection) { top[9] = selection }
        return top
    }

    private let columns = Array(
        repeating: GridItem(.flexible(minimum: 36), spacing: 10),
        count: 5
    )

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(visible, id: \.self) { icon in
                Button {
                    selection = icon
                } label: {
                    cell(for: icon)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(icon)
                .accessibilityLabel(Text(icon.replacingOccurrences(of: ".fill", with: "").replacingOccurrences(of: ".", with: " ")))
                .accessibilityAddTraits(selection == icon ? [.isSelected] : [])
            }
        }
        if symbols.count > 10 {
            Button(expanded ? "Show fewer icons" : "Show all icons") { expanded.toggle() }
                .buttonStyle(.borderless)
                .frame(minHeight: 44)
        }
    }

    private func cell(for icon: String) -> some View {
        Image(systemName: icon)
            .font(.title3)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .foregroundStyle(selection == icon ? tint.onFill(in: habitTheme) : tint.onTint(in: habitTheme))
            .background {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(selection == icon ? tint.color(in: habitTheme) : Color.keptHairline)
            }
    }
}

#Preview("Picker") {
    @Previewable @State var icon: String = "book.fill"
    return Form {
        Section("Icon") {
            HabitIconPicker(selection: $icon, tint: .mint)
        }
    }
}

#Preview("Dark") {
    @Previewable @State var icon: String = "book.fill"
    return Form {
        Section("Icon") {
            HabitIconPicker(selection: $icon, tint: .yellow)
        }
    }
    .preferredColorScheme(.dark)
}
