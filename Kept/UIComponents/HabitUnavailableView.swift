import SwiftUI
import KeptCore

/// Shared first-use artwork. Keep the label readable with VoiceOver.
struct FirstUseTitle: View {
    let title: LocalizedStringKey
    let symbol: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: symbol)
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(Color.keptAccent)
                .frame(width: 76, height: 76)
                .background(Color.keptAccent.opacity(0.14), in: RoundedRectangle(cornerRadius: 24))
                .accessibilityHidden(true)
            Text(title).font(.title2.bold()).multilineTextAlignment(.center)
        }
    }
}

/// Placeholder for a screen whose habit id no longer resolves to a
/// record — the store was swapped underneath it (dev mode) or the
/// habit was deleted while the screen was still on the stack.
///
/// Screens address habits by id rather than by managed object so a
/// container swap can't trap them (issue #63); this is what they show
/// when the lookup comes back empty.
struct HabitUnavailableView: View {
    var body: some View {
        ContentUnavailableView {
            Label("Habit unavailable", systemImage: "questionmark.circle")
        } description: {
            Text("This habit is no longer available.")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.keptBackground.ignoresSafeArea())
    }
}

#Preview {
    HabitUnavailableView()
}

#Preview("Dark") {
    HabitUnavailableView()
        .preferredColorScheme(.dark)
}
