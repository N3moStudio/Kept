import SwiftUI
import KeptCore

/// A glanceable history, not 182 tiny tap targets. The card opens the existing
/// accessible calendar editor. The header already describes the habit, so
/// the decorative grid must not override its navigation label or action.
struct HabitHistoryCardGrid: View {
    @AppStorage("personal.progressiveShading") private var progressiveShading = false
    let habit: Habit
    let completions: [Completion]
    var compact = false
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today
    @Environment(\.habitTheme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let weeks = typeSize.isAccessibilitySize ? 13 : 26
        let grid = HabitHistoryGrid(habit: habit, completions: completions, today: today, calendar: calendar, weekCount: weeks)
        VStack(alignment: .leading, spacing: 6) {
            HistoryGridFrame(weeks: weeks) {
            GeometryReader { geometry in
                let gap: CGFloat = 2
                let labelWidth: CGFloat = 22
                let cell = min(14, max(4, (geometry.size.width - labelWidth - CGFloat(weeks - 1) * gap) / CGFloat(weeks)))
                HStack(alignment: .bottom, spacing: 5) {
                    VStack(spacing: gap) {
                        ForEach(0..<7, id: \.self) { day in
                            Text(day == 1 || day == 3 || day == 5 ? weekday(day) : "")
                                .font(.caption2)
                                .foregroundStyle(Color.keptForegroundSecondary)
                                .frame(width: labelWidth - 5, height: cell)
                        }
                    }
                    HStack(alignment: .bottom, spacing: gap) {
                        ForEach(0..<weeks, id: \.self) { week in
                            VStack(alignment: .leading, spacing: 5) {
                                Text(monthLabel(week, days: grid.days))
                                    .font(.caption2)
                                    .foregroundStyle(Color.keptForegroundSecondary)
                                    .fixedSize()
                                    .frame(width: cell, height: 16, alignment: .leading)
                                VStack(spacing: gap) {
                                    ForEach(Array(grid.days[(week * 7)..<(week * 7 + 7)])) { day in
                                        RoundedRectangle(cornerRadius: 1.5)
                                            .fill(fill(for: day.state))
                                            .overlay {
                                                if day.isToday {
                                                    RoundedRectangle(cornerRadius: 1.5)
                                                        .stroke(Color.keptForegroundSecondary, lineWidth: 1)
                                                } else if case .offSchedule = day.state {
                                                    RoundedRectangle(cornerRadius: 1.5)
                                                        .stroke(habit.color.color(in: theme), lineWidth: 0.7)
                                                } else if case .scored(0) = day.state {
                                                    RoundedRectangle(cornerRadius: 1.5)
                                                        .stroke(Color.keptForegroundSecondary.opacity(0.55), lineWidth: 0.7)
                                                }
                                            }
                                            .frame(width: cell, height: cell)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            }
            .dynamicTypeSize(.medium)
            if !compact {
                Text(habit.type == .negative ? "Darker = slip recorded" : "Darker = more activity recorded")
                    .font(.caption2).foregroundStyle(Color.keptForegroundSecondary)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func weekday(_ index: Int) -> String {
        calendar.veryShortStandaloneWeekdaySymbols[(calendar.firstWeekday - 1 + index) % 7]
    }

    private func monthLabel(_ week: Int, days: [HabitHistoryDay]) -> String {
        let date = days[week * 7].date
        guard week < days.count / 7 - 2 else { return "" }
        // Avoid two adjacent labels when the grid starts near the end of a month.
        if week == 0 && calendar.component(.month, from: days[14].date) != calendar.component(.month, from: date) {
            return ""
        }
        if week == 0 || calendar.component(.month, from: days[(week - 1) * 7].date) != calendar.component(.month, from: date) {
            return date.formatted(.dateTime.month(.abbreviated))
        }
        return ""
    }

    private func fill(for state: DayCell) -> Color {
        switch state {
        case .future: return .clear
        case .beforeStart, .notDue: return Color.keptHairline.opacity(0.4)
        case .scored(let value), .offSchedule(let value):
            let amount = HabitHistoryGrid.tintAmount(progress: value, progressive: progressiveShading)
            guard amount > 0 else { return .clear }
            return amount == 1 ? habit.color.color(in: theme) : habit.color.tint(amount, in: theme)
        }
    }
}

/// Size directly from the parent proposal. A context-menu preview can propose a
/// different width; feeding both widths back into shared @State causes relayout.
private struct HistoryGridFrame: Layout {
    let weeks: Int

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 300
        let cell = min(14, max(4, (width - 22 - CGFloat(weeks - 1) * 2) / CGFloat(weeks)))
        return CGSize(width: width, height: cell * 7 + 33)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for subview in subviews {
            subview.place(at: bounds.origin, anchor: .topLeading,
                          proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
        }
    }
}

#Preview("Dark") {
    HabitHistoryCardGrid(habit: Habit(name: "Read", frequency: .daily, type: .binary, createdAt: .now), completions: [])
        .padding().background(Color.keptBackgroundSecondary).preferredColorScheme(.dark)
}
