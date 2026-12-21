import SwiftUI
import KeptCore

// Presentation patterns adapted from Native Settings Kit 0.1.0.
// See UI/NativeSettingsKit/PROVENANCE.md and retained LICENSES.
// Host colors, preference ownership and navigation stay with Kept.
private struct SettingsPageModifier: ViewModifier {
    @Environment(\.studioSize) private var scale
    @Environment(\.dynamicTypeSize) private var typeSize
    let largeTitle: Bool
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content
            .listStyle(.insetGrouped)
            .listRowSpacing(0)
            .listSectionSpacing(scale.metric(regular: 24, compact: 22, accessibility: typeSize.isAccessibilitySize))
            .listRowSeparatorTint(Color.keptForeground.opacity(0.10))
            .environment(\.defaultMinListRowHeight, 56)
            .scrollContentBackground(.hidden)
            .background(Color.keptBackground.ignoresSafeArea())
            // Leave control foregrounds semantic so destructive and disabled
            // actions retain their native warning/dimmed appearance.
            .tint(Color.keptAccent)
            // iOS owns its navigation material (glass on supported systems,
            // native material on older ones). Content rows remain opaque.
            .toolbarColorScheme(scheme, for: .navigationBar)
            .navigationBarTitleDisplayMode(largeTitle ? .large : .inline)
    }
}

extension View {
    func keptSettingsAppearance() -> some View { modifier(StudioPresentation()) }
    func keptSettingsPage(largeTitle: Bool = false) -> some View { modifier(SettingsPageModifier(largeTitle: largeTitle)) }
}

struct SettingsIdentityLabel: View {
    @Environment(\.habitTheme) private var theme
    @Environment(\.studioSize) private var scale
    @AppStorage("personal.appearance") private var mode: AppAppearance = .dark

    private var activePalette: HabitTheme {
        theme.current
    }

    private var displayName: LocalizedStringKey {
        switch mode {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        HStack(spacing: 15) {
            if !size.isAccessibilitySize {
                KeptMark()
                    .frame(width: 62, height: 62)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 5 + scale.extraTextSpacing) {
                ViewThatFits(in: .horizontal) {
                    Text("Appearance").font(.title2.bold()).fixedSize()
                    Text("Appearance").font(.headline).fixedSize()
                    Text("Appearance").font(.subheadline.bold())
                }
                .foregroundStyle(Color.keptForeground)
                (Text(displayName) + Text(verbatim: " · ") + Text(activePalette.name))
                    .font(.subheadline).foregroundStyle(Color.keptForegroundSecondary)
            }.fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .padding(.vertical, scale.metric(regular: 16, compact: 14, accessibility: size.isAccessibilitySize))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Appearance")
        .accessibilityValue(Text(displayName) + Text(verbatim: ", ") + Text(activePalette.name))
    }
}
