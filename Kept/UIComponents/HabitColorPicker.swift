import SwiftUI
import KeptCore

/// Horizontal row of color swatches. The selected swatch shows a
/// check; others are plain circles in their own color.
struct HabitColorPicker: View {
    @Environment(\.habitTheme) private var habitTheme
    @State private var selectionTick = 0
    @Binding var selection: HabitColor

    var body: some View {
        ViewThatFits(in: .horizontal) {
            swatches(8)
            swatches(4)
        }
    }

    private func swatches(_ count: Int) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 38), spacing: 0), count: count), spacing: 4) {
            ForEach(HabitColor.allCases, id: \.self) { color in
                Button {
                    if selection != color { selectionTick += 1 }
                    selection = color
                } label: {
                    swatch(for: color).frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(StudioPress())
                .accessibilityLabel(color.rawValue.capitalized)
                .accessibilityAddTraits(selection == color ? [.isSelected] : [])
            }
        }
        .sensoryFeedback(.selection, trigger: selectionTick)
        .frame(minWidth: CGFloat(count * 38), maxWidth: .infinity)
    }

    private func swatch(for color: HabitColor) -> some View {
        Circle()
            .fill(color.color(in: habitTheme))
            .frame(width: 30, height: 30)
            .overlay {
                if selection == color {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(color.onFill(in: habitTheme))
                }
            }
            .overlay {
                Circle()
                    .inset(by: -3)
                    .strokeBorder(
                        selection == color ? color.color(in: habitTheme) : Color.clear,
                        lineWidth: 2
                    )
            }
    }
}

#Preview("Picker") {
    @Previewable @State var color: HabitColor = .mint
    return Form {
        Section("Color") {
            HabitColorPicker(selection: $color)
        }
    }
}

#Preview("Dark") {
    @Previewable @State var color: HabitColor = .yellow
    return Form {
        Section("Color") {
            HabitColorPicker(selection: $color)
        }
    }
    .preferredColorScheme(.dark)
}
