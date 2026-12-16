import SwiftUI
import KeptCore

/// Settings' "Support Kept" section: the Supporter pack row, then the
/// row that pushes ``TipJarView``. Kept apart from the Feedback section
/// so supporting Kept carries its own visual weight.
struct TipJarSection: View {
    var body: some View {
        Section {
            SupporterPackRow()
            NavigationLink {
                TipJarView()
            } label: {
                Label("Leave a tip", systemImage: "heart")
                    // Match the accent tint the Link rows get; a plain
                    // NavigationLink label would render primary/black.
                    .foregroundStyle(Color.keptAccent)
            }
            .listRowBackground(Color.keptBackgroundSecondary)
        } header: {
            Text("Support Kept")
                .foregroundStyle(Color.keptForegroundSecondary)
        } footer: {
            Text("The Supporter pack is a one-time purchase for cosmetic extras. Tips unlock nothing. Everything else in Kept stays free.")
                .foregroundStyle(Color.keptForegroundSecondary)
        }
    }
}

#Preview {
    NavigationStack {
        Form {
            TipJarSection()
        }
        .environment(\.tipJarStore, MockTipJarStore())
    }
}

#Preview("Dark") {
    NavigationStack {
        Form {
            TipJarSection()
        }
        .environment(\.tipJarStore, MockTipJarStore())
    }
    .preferredColorScheme(.dark)
}
