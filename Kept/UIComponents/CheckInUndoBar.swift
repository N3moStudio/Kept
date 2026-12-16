import SwiftUI
import SwiftData
import KeptCore

struct CheckInUndoBar: View {
    @Binding var action: CheckInUndo?
    @Binding var error: String?
    let resolve: (UUID) -> HabitRecord?
    @Environment(\.modelContext) private var context
    @Environment(\.today) private var today
    @Environment(\.calendar) private var calendar
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    var body: some View {
        if let current = action {
            HStack(spacing: 12) {
                Text(current.name)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(2)
                Spacer(minLength: 0)
                Button {
                    restore(current)
                } label: {
                    Label("Undo", systemImage: "arrow.uturn.backward")
                        .frame(minHeight: 44)
                }
                .accessibilityIdentifier("checkIn.undo")
                .accessibilityHint(Text(current.name))
            }
            .padding(.horizontal, 16)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal)
            .padding(.bottom, 4)
            .task(id: current.id) {
                do { try await Task.sleep(for: .seconds(voiceOver ? 15 : 6)) }
                catch { return }
                if action?.id == current.id { action = nil }
            }
            .onDisappear { if action?.id == current.id { action = nil } }
        }
    }

    private func restore(_ current: CheckInUndo) {
        guard current.id == action?.id else { return }
        action = nil
        do {
            guard let record = resolve(current.before.habitID),
                  try current.restore(record, today: today, calendar: calendar, in: context) else {
                error = String(localized: "This entry changed. Check its history before editing it.")
                return
            }
        } catch {
            self.error = String(localized: "Your change wasn’t saved. Try again.")
        }
    }
}
