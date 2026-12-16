import SwiftUI
import KeptCore

// Presentation patterns adapted from Native Settings Kit 0.1.0.
// See UI/NativeSettingsKit/PROVENANCE.md and retained LICENSES.
// Host colors, preference ownership and navigation stay with Kept.
enum SettingsTypography {
    static func compact(_ size: DynamicTypeSize) -> DynamicTypeSize {
        guard !size.isAccessibilitySize else { return size }
        let sizes: [DynamicTypeSize] = [.xSmall, .small, .medium, .large, .xLarge, .xxLarge, .xxxLarge]
        guard let index = sizes.firstIndex(of: size) else { return size }
        return sizes[max(0, index - 1)]
    }
}

private struct SettingsTypographyAppliedKey: EnvironmentKey {
    static let defaultValue = false
}

private extension EnvironmentValues {
    var settingsTypographyApplied: Bool {
        get { self[SettingsTypographyAppliedKey.self] }
        set { self[SettingsTypographyAppliedKey.self] = newValue }
    }
}

private struct SettingsAppearanceModifier: ViewModifier {
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.settingsTypographyApplied) private var alreadyApplied

    func body(content: Content) -> some View {
        content
            .fontDesign(.rounded)
            .dynamicTypeSize(alreadyApplied ? size : SettingsTypography.compact(size))
            .environment(\.settingsTypographyApplied, true)
    }
}

private struct SettingsPageModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content
            .listStyle(.insetGrouped)
            .listRowSpacing(0)
            .listSectionSpacing(24)
            .environment(\.defaultMinListRowHeight, 52)
            .scrollContentBackground(.hidden)
            .background(Color.keptBackground.ignoresSafeArea())
            // Leave control foregrounds semantic so destructive and disabled
            // actions retain their native warning/dimmed appearance.
            .tint(Color.keptAccent)
            // iOS owns its navigation material (glass on supported systems,
            // native material on older ones). Content rows remain opaque.
            .toolbarColorScheme(scheme, for: .navigationBar)
            .navigationBarTitleDisplayMode(.inline)
    }
}

extension View {
    func keptSettingsAppearance() -> some View { modifier(SettingsAppearanceModifier()) }
    func keptSettingsPage() -> some View { modifier(SettingsPageModifier()) }
}

struct SettingsIdentityLabel: View {
    @Environment(\.habitTheme) private var theme
    @AppStorage("personal.appPalette") private var palette = ""
    @AppStorage("personal.appearance") private var mode: AppAppearance = .system

    private var activePalette: HabitTheme {
        HabitTheme(rawValue: palette)?.current ?? theme.current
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
        let layout = size.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 18))
        layout {
            Image("AppIconPreviewKept")
                .resizable().scaledToFit().frame(width: 70, height: 70)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text("MAKE IT YOURS").font(.caption.weight(.semibold)).tracking(1.2)
                    .foregroundStyle(Color.keptAccent)
                Text("Appearance").font(.title2.weight(.bold))
                    .foregroundStyle(Color.keptForeground)
                (Text(displayName) + Text(verbatim: " · ") + Text(activePalette.name))
                    .font(.subheadline).foregroundStyle(Color.keptForegroundSecondary)
            }.fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 16)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Appearance")
        .accessibilityValue(Text(displayName) + Text(verbatim: ", ") + Text(activePalette.name))
    }
}
