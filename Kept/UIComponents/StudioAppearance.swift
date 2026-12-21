// N3mo Studio • Shared interface sizing and Settings presentation
// Sizing logic adapted from Elsepin's MIT-licensed AppearancePolicy and AppearancePresentation.
// Copyright (c) 2026 N3mo Studio. See StudioNotices.md for credits and scope.
import Foundation

enum StudioSize: Int, CaseIterable, Sendable {
    case ultraCompact = -2, extraCompact = -1, compact = 0, small, standard, large, largest
    // Separate standard app domains. Kept's "Erase all data" clears personal.*.
    static let preference = "personal.studio.interfaceSize.v1"
    static func read(_ raw: Int) -> Self { Self(rawValue: raw) ?? .ultraCompact }

    var title: String {
        switch self {
        case .ultraCompact: return "Ultra compact"
        case .extraCompact: return "Extra compact"
        case .compact: return "Compact"
        case .small: return "Small"
        case .standard: return "Standard"
        case .large: return "Large"
        case .largest: return "Largest"
        }
    }

    // Elsepin Standard is one category below the system. Never reduce accessibility sizes.
    func category(_ index: Int, accessibility: Bool) -> Int {
        guard !accessibility, (0...6).contains(index) else { return index }
        return min(6, max(0, index + rawValue - 3))
    }
    var compactSteps: Int { max(0, -rawValue) }
    var extraTextSpacing: CGFloat {
        CGFloat(max(0, Self.standard.rawValue - max(0, rawValue) - compactSteps)) * 2
    }
    func metric(regular: CGFloat, compact: CGFloat, step: CGFloat = 1, accessibility: Bool) -> CGFloat {
        guard rawValue <= 0, !accessibility else { return regular }
        return max(0, compact - CGFloat(compactSteps) * step)
    }
    func adjusted(by step: Int) -> Self? {
        guard step == -1 || step == 1 else { return nil }
        return Self(rawValue: rawValue + step)
    }
}

// Each app supplies only fixed directory titles and synonyms. No personal contents are indexed.
struct StudioQuery {
    private let words: [String]
    init(_ text: String) { words = text.split(whereSeparator: { $0.isWhitespace }).map(String.init) }
    var isEmpty: Bool { words.isEmpty }
    func matches(_ terms: String) -> Bool {
        words.allSatisfy { terms.localizedStandardContains($0) }
    }
}

#if os(iOS)
import SwiftUI
import KeptCore

extension StudioSize {
    func relative(to original: DynamicTypeSize) -> DynamicTypeSize {
        let types: [DynamicTypeSize] = [.xSmall, .small, .medium, .large, .xLarge, .xxLarge, .xxxLarge]
        guard !original.isAccessibilitySize, let index = types.firstIndex(of: original) else { return original }
        return types[category(index, accessibility: false)]
    }
}

private struct StudioScaleKey: EnvironmentKey { static let defaultValue = StudioSize.ultraCompact }
private struct StudioOriginalKey: EnvironmentKey { static let defaultValue: DynamicTypeSize? = nil }

extension EnvironmentValues {
    var studioSize: StudioSize {
        get { self[StudioScaleKey.self] }
        set { self[StudioScaleKey.self] = newValue }
    }
    fileprivate var studioOriginal: DynamicTypeSize? {
        get { self[StudioOriginalKey.self] }
        set { self[StudioOriginalKey.self] = newValue }
    }
}

struct StudioPresentation: ViewModifier {
    @AppStorage(StudioSize.preference, store: .standard) private var raw = StudioSize.ultraCompact.rawValue
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.studioOriginal) private var original
    func body(content: Content) -> some View {
        let base = original ?? size
        let scale = StudioSize.read(raw)
        content.fontDesign(.rounded)
            .dynamicTypeSize(scale.relative(to: base))
            .environment(\.studioOriginal, base)
            .environment(\.studioSize, scale)
    }
}

struct StudioHeading: View {
    let title: LocalizedStringKey
    init(_ title: LocalizedStringKey) { self.title = title }
    var body: some View {
        Text(title).font(.headline.weight(.semibold))
            .foregroundStyle(Color.keptForeground).textCase(nil)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

struct StudioIcon: View {
    let symbol: String
    let color: Color
    var body: some View {
        Image(systemName: symbol)
            .resizable().scaledToFit().font(.body.weight(.medium))
            .foregroundStyle(color)
            .frame(width: 20, height: 20)
            .frame(width: 28, height: 28)
            .accessibilityHidden(true)
    }
}

extension View {
    // Apply on the row itself. Artwork cards have their own insets.
    func studioIconRow() -> some View {
        frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
            .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] + 42 }
    }
    func studioDirectory(title: LocalizedStringKey, search: Binding<String>, largeTitle: Bool) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(largeTitle ? .large : .inline)
            .searchable(text: search, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Find a setting")
            .scrollDismissesKeyboard(.interactively)
            .contentMargins(.top, 8, for: .scrollContent)
    }
}

struct StudioFeedback {
    let pressed: Bool
    let enabled: Bool
    let reduceMotion: Bool

    var scale: CGFloat { enabled && pressed && !reduceMotion ? 0.975 : 1 }
    var opacity: Double { enabled ? (pressed ? 0.78 : 1) : 0.40 }
    var animation: Animation? { reduceMotion ? nil : .smooth(duration: 0.16) }
}

struct StudioAction: ButtonStyle {
    enum Kind { case primary, secondary, destructive, row }
    var kind: Kind = .primary
    var accent: Color = .keptAccent
    var radius: CGFloat = 13
    var compact = false
    var leading = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    private var danger: Color {
        scheme == .dark ? Color(red: 1, green: 0.604, blue: 0.678) : Color(red: 0.71, green: 0.133, blue: 0.263)
    }
    private var foreground: Color {
        switch kind {
        case .primary: return .studioOnAccent
        case .destructive: return danger
        case .secondary, .row: return .keptForeground
        }
    }
    private var fill: Color {
        switch kind {
        case .primary: return accent
        case .destructive: return danger.opacity(0.09)
        case .secondary: return .keptForeground.opacity(0.08)
        case .row: return .clear
        }
    }
    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let pressed = enabled && configuration.isPressed
        let effect = StudioFeedback(pressed: pressed, enabled: enabled, reduceMotion: reduceMotion)
        if kind == .row {
            configuration.label
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
                .opacity(enabled ? (pressed ? 0.62 : 1) : 0.40)
                .animation(effect.animation, value: pressed)
        } else {
            configuration.label
                .font(.body.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, compact ? 6 : 10)
                .frame(maxWidth: .infinity, alignment: leading ? .leading : .center)
                .padding(.horizontal, 13)
                .frame(minHeight: compact ? 44 : 48)
                .foregroundStyle(foreground)
                .background(fill, in: shape)
                .contentShape(shape)
                .opacity(effect.opacity)
                .scaleEffect(effect.scale)
                .animation(effect.animation, value: pressed)
        }
    }
}

/// Preserve each control’s own shape and coloring, including selection.
struct StudioPress: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let down = enabled && configuration.isPressed
        let effect = StudioFeedback(pressed: down, enabled: enabled, reduceMotion: reduceMotion)
        configuration.label
            .opacity(enabled ? (down ? 0.78 : 1) : 0.4)
            .scaleEffect(effect.scale)
            .animation(effect.animation, value: down)
    }
}

struct StudioSizeSection: View {
    @AppStorage(StudioSize.preference, store: .standard) private var raw = StudioSize.ultraCompact.rawValue
    @Environment(\.dynamicTypeSize) private var type
    var surface: Color
    var symbolColor: Color
    // Resizing the Form under the finger can move the track during a drag.
    // Preview the label immediately and reflow the window on release.
    @State private var drag: StudioSize?
    private var scale: StudioSize { drag ?? .read(raw) }
    private var selection: Binding<Double> {
        Binding(get: { Double(scale.rawValue - StudioSize.ultraCompact.rawValue) }, set: { position in
            guard let choice = StudioSize(rawValue: Int(position.rounded()) + StudioSize.ultraCompact.rawValue)
            else { return }
            if drag != nil { drag = choice } else { raw = choice.rawValue }
        })
    }
    private func editingChanged(_ editing: Bool) {
        if editing {
            drag = scale
        } else if let choice = drag {
            drag = nil
            raw = choice.rawValue
        }
    }
    private func change(_ step: Int, icon: String, title: LocalizedStringKey) -> some View {
        let next = scale.adjusted(by: step)
        return Button {
            if let next { raw = next.rawValue }
        } label: {
            Image(systemName: icon).font(.system(size: step < 0 ? 16 : 22, weight: .medium))
                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(Text(title))
        .accessibilityIdentifier(step < 0 ? "appearance.decrease" : "appearance.increase")
        .disabled(next == nil)
    }
    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                let header = type.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                    : AnyLayout(HStackLayout(spacing: 8))
                header {
                    Text("Interface size")
                    if !type.isAccessibilitySize { Spacer(minLength: 0) }
                    Text(scale.title).foregroundStyle(Color.keptForegroundSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("appearance.scaleTitle")
                }
                HStack(spacing: 4) {
                    change(-1, icon: "textformat.size.smaller", title: "Decrease interface size")
                    Slider(value: selection, in: 0...6, step: 1, onEditingChanged: editingChanged)
                        .frame(minHeight: 44)
                        .accessibilityLabel("Interface size")
                        .accessibilityValue(Text(scale.title))
                        .accessibilityIdentifier("appearance.interfaceScale")
                    change(1, icon: "textformat.size.larger", title: "Increase interface size")
                }
            }.padding(.vertical, 4)
            Button { raw = StudioSize.standard.rawValue } label: {
                HStack(spacing: 14) {
                    StudioIcon(symbol: "arrow.counterclockwise", color: symbolColor)
                    Text("Reset to Standard").foregroundStyle(Color.keptAccent).multilineTextAlignment(.leading)
                }.studioIconRow()
            }
            .buttonStyle(StudioAction(kind: .row))
            .disabled(scale == .standard)
            .accessibilityIdentifier("appearance.resetScale")
        } header: { StudioHeading("Text & spacing") }
        .listRowBackground(surface)
        .listRowSeparatorTint(Color.primary.opacity(0.10))
    }
}
#endif
