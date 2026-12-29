import SwiftData
import SwiftUI
import KeptCore

/// Root view of the app. Hosts the primary TabView shell.
///
/// The TabView shape is intentionally minimal at bootstrap: two tabs
/// (Today, Settings) with empty placeholder contents. Real content
/// lands in v0.1 (Today list) and v1.0 (Settings screens).
struct ContentView: View {
    @State private var selectedTab = 0

    var body: some View {
        // Deliberately no `.accessibilityIdentifier` on these tabs: one
        // on a tab's content would stamp every element in the screen
        // beneath it, and one on its label never reaches the tab bar
        // button. The UI suite addresses tabs by position instead — see
        // `AccessibilityID.Tab`, and keep the order here in step with it.
        TabView(selection: $selectedTab) {
            Tab("Today", systemImage: "list.bullet.clipboard", value: 0) {
                TodayView()
            }
            Tab("Overview", systemImage: "square.grid.2x2", value: 1) {
                OverviewView()
            }
            Tab("Trackers", systemImage: "clock.arrow.circlepath", value: 2) {
                TimeSinceView()
            }
            Tab("Settings", systemImage: "gearshape", value: 3) {
                SettingsView()
            }
        }
        .onOpenURL { url in
            guard let scheme = url.scheme?.lowercased(), ["kept", "kado"].contains(scheme) else { return }
            switch url.host?.lowercased() {
            case "today": selectedTab = 0
            case "overview": selectedTab = 1
            default: break
            }
        }
        .keptTheme()
        .dayCompletionCelebration()
    }
}

#Preview {
    ContentView()
        .modelContainer(PreviewContainer.shared)
}

#Preview("Dark") {
    ContentView()
        .modelContainer(PreviewContainer.shared)
        .preferredColorScheme(.dark)
}
