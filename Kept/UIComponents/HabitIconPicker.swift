import SwiftUI
import KeptCore

/// The only name field stays in the same place while focus changes.
struct EditorIdentity: View {
    @Binding var name: String
    @Binding var color: HabitColor
    @Binding var icon: String
    let focus: FocusState<Bool>.Binding
    let tracker: Bool
    @Environment(\.habitTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var browsing: Bool

    private var accent: Color { color.color(in: theme) }
    private var shortcuts: [String] {
        var items = ["star.fill", "heart.fill", "moon.stars.fill", "bolt.fill", "figure.mind.and.body",
                     "sun.max.fill", "drop.fill", "leaf.fill", "book.fill", "dumbbell.fill", "music.note", "sparkles"]
        if !items.contains(icon) { items[items.count - 1] = icon }
        return items
    }

    var body: some View {
        Section {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .resizable().scaledToFit().frame(width: 42, height: 42)
                    .foregroundStyle(accent).frame(width: 84, height: 84)
                    .background(accent.opacity(0.17), in: RoundedRectangle(cornerRadius: 28))
                    .accessibilityHidden(true)
                    .accessibilityIdentifier(tracker ? "tracker.iconPreview" : "habit.iconPreview")
                TextField(tracker ? "Tracker name" : "Habit name", text: $name)
                    .textFieldStyle(.plain)
                    .font(.title2.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .tint(accent)
                    .focused(focus)
                    .submitLabel(.done)
                    .onSubmit { focus.wrappedValue = false }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .overlay(alignment: .bottom) {
                        Capsule().fill(accent.opacity(0.65)).frame(width: 116, height: 1)
                            .opacity(focus.wrappedValue ? 1 : 0)
                            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: focus.wrappedValue)
                            .allowsHitTesting(false)
                    }
                    .background { GeometryReader { proxy in
                        Color.clear.preference(key: NameBounds.self, value: proxy.frame(in: .global))
                    } }
                    .accessibilityIdentifier(tracker ? "timeSince.name" : AccessibilityID.NewHabit.nameField)
            }
            .listRowInsets(EdgeInsets(top: 6, leading: 10, bottom: 3, trailing: 10))
            .listRowBackground(Color.clear)
        }
        Section {
            HabitColorPicker(selection: $color)
                .listRowInsets(EdgeInsets(top: 8, leading: 6, bottom: 8, trailing: 6))
        } header: { StudioHeading("Color") }
        .listRowBackground(Color.keptBackgroundSecondary)
        Section {
            EditorIconGrid(symbols: shortcuts, selection: $icon, tint: color, prefix: "")
                .listRowInsets(EdgeInsets(top: 12, leading: 10, bottom: 12, trailing: 10))
        } header: {
            HStack {
                StudioHeading("Icon")
                Spacer()
                Button {
                    focus.wrappedValue = false
                    browsing = true
                } label: {
                    HStack(spacing: 4) {
                        Text("All icons")
                        Image(systemName: "chevron.right").font(.caption.bold())
                    }.frame(minHeight: 44)
                }
                .textCase(nil).font(.subheadline.weight(.medium)).foregroundStyle(Color.keptAccent)
                .accessibilityIdentifier(tracker ? "timeSince.icon" : "habit.allIcons")
            }
        }
        .listRowBackground(Color.keptBackgroundSecondary)
    }
}

private struct EditorIconGrid: View {
    let symbols: [String]
    @State private var selectionTick = 0
    @Binding var selection: String
    let tint: HabitColor
    let prefix: String
    @Environment(\.habitTheme) private var theme
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        if prefix.isEmpty {
            ViewThatFits(in: .horizontal) {
                if !size.isAccessibilitySize { quickGrid(6) }
                quickGrid(4)
                quickGrid(3)
            }
        } else {
            grid([GridItem(.adaptive(minimum: size.isAccessibilitySize ? 60 : 44), spacing: 6)])
        }
    }

    private func quickGrid(_ count: Int) -> some View {
        grid(Array(repeating: GridItem(.flexible(minimum: 44), spacing: 6), count: count))
            .frame(minWidth: CGFloat(50 * count - 6), maxWidth: .infinity)
    }

    private func grid(_ columns: [GridItem]) -> some View {
        LazyVGrid(columns: columns, spacing: 9) {
            ForEach(symbols, id: \.self) { symbol in
                let selected = selection == symbol
                Button {
                    if selection != symbol { selectionTick += 1 }
                    selection = symbol
                } label: {
                    Image(systemName: symbol)
                        .resizable().scaledToFit().frame(width: 22, height: 22)
                        .foregroundStyle(selected ? tint.onFill(in: theme) : Color.keptForeground)
                        .frame(width: 44, height: 44)
                        .background(selected ? tint.color(in: theme) : Color.keptForeground.opacity(0.09), in: Circle())
                        .overlay { if selected { Circle().strokeBorder(Color.keptForeground.opacity(0.6), lineWidth: 2) } }
                        .frame(maxWidth: .infinity).contentShape(Rectangle())
                }
                .buttonStyle(StudioPress())
                .accessibilityLabel(Text(HabitIcon.displayName(symbol)))
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier(prefix + symbol)
            }
        }
        .sensoryFeedback(.selection, trigger: selectionTick)
    }
}

struct IconLibrary: View {
    let symbols: [String]
    let tint: HabitColor
    let original: String
    let apply: (String) -> Void
    @State private var draft: String?
    @State private var query = ""
    @FocusState private var searching: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                let matches = HabitIcon.search(query, in: symbols)
                if matches.isEmpty {
                    ContentUnavailableView.search(text: query)
                } else {
                    EditorIconGrid(symbols: matches, selection: Binding(
                        get: { draft ?? original }, set: { draft = $0; searching = false }
                    ), tint: tint, prefix: "library.")
                    .padding(16)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.keptBackground.ignoresSafeArea())
            .navigationTitle("All icons")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search icons")
            .searchFocused($searching)
            .searchPresentationToolbarBehavior(.avoidHidingContent)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.accessibilityIdentifier("library.cancel") }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        if let draft { apply(draft) }
                        dismiss()
                    }.accessibilityIdentifier("library.done")
                }
            }
        }
        .presentationDetents([.large])
    }
}

private struct NameBounds: PreferenceKey {
    static let defaultValue = CGRect.zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) { value = nextValue() }
}

private struct EditorKeyboard: ViewModifier {
    let focus: FocusState<Bool>.Binding
    @State private var field = CGRect.zero

    func body(content: Content) -> some View {
        content
            .scrollDismissesKeyboard(.interactively)
            .onPreferenceChange(NameBounds.self) { field = $0 }
            .simultaneousGesture(SpatialTapGesture(coordinateSpace: .global).onEnded { event in
                if focus.wrappedValue && !field.isEmpty && !field.contains(event.location) {
                    focus.wrappedValue = false
                }
            })
    }
}

extension View {
    func editorKeyboard(_ focus: FocusState<Bool>.Binding) -> some View {
        modifier(EditorKeyboard(focus: focus))
    }
}
