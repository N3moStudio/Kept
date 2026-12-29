import SwiftUI
import KeptCore

/// Reuse the weekly review's schedule, logical day and goal rules. Tapping
/// a date opens a read-only breakdown so an older day can't change quick logs.
struct TodayWeekStrip: View {
    let rows: [TodayRow]
    @Environment(\.today) private var today
    @Environment(\.calendar) private var calendar
    @Environment(\.frequencyEvaluator) private var evaluator
    @Environment(\.habitTheme) private var theme
    @State private var selection: Day?

    private struct Day: Identifiable {
        let id: Date
    }

    var body: some View {
        if let review = WeeklyReview(habits: rows.map(\.habit), completions: rows.flatMap(\.completions),
                                     logicalToday: today, calendar: calendar, frequencyEvaluator: evaluator) {
            VStack(alignment: .leading, spacing: 10) {
                Text(today, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.subheadline.weight(.medium)).foregroundStyle(Color.keptForegroundSecondary)
                    .padding(.horizontal, 12).padding(.top, 5)
                ViewThatFits(in: .horizontal) {
                    strip(review)
                    ScrollView(.horizontal) {
                        strip(review)
                    }.scrollIndicators(.hidden)
                }
            }
            .padding(.bottom, 6)
            .sheet(item: $selection) { day in
                NavigationStack {
                    List {
                        let items = review.marks(on: day.id)
                        if items.isEmpty { Text("No scheduled habits") }
                        ForEach(items) { mark in
                            HStack {
                                StudioIcon(symbol: mark.habit.icon, color: mark.habit.color.color(in: theme))
                                Text(mark.habit.name)
                                Spacer()
                                Image(systemName: mark.met ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(mark.met ? mark.habit.color.color(in: theme) : Color.keptForegroundSecondary)
                                    .accessibilityLabel(mark.met ? "Goal met" : "Goal not met")
                            }.accessibilityElement(children: .combine)
                                .listRowBackground(Color.keptBackgroundSecondary)
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .background(Color.keptBackground.ignoresSafeArea())
                    .navigationTitle(day.id.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        Button("Done") { selection = nil }.accessibilityIdentifier("today.closeDay")
                    }
                }
                .presentationDetents([.medium, .large])
            }
        }
    }

    private func strip(_ review: WeeklyReview) -> some View {
        HStack(spacing: 0) {
            ForEach(review.dates(calendar), id: \.self) { date in
                let marks = review.marks(on: date)
                let isToday = calendar.isDate(date, inSameDayAs: today)
                let future = date > review.today
                Button {
                    selection = Day(id: date)
                } label: {
                    VStack(spacing: 7) {
                        Text(date, format: .dateTime.weekday(.narrow))
                            .font(.caption.weight(.semibold)).foregroundStyle(Color.keptForegroundSecondary)
                        ZStack {
                            ring(marks)
                            if isToday { Circle().fill(Color.keptForeground).padding(5) }
                            Text(date, format: .dateTime.day())
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(isToday ? Color.keptBackground : Color.keptForeground)
                        }.frame(width: diameter, height: diameter)
                    }
                    .frame(minWidth: max(44, diameter + 3), maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(future).opacity(future ? 0.5 : 1)
                .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).month().day()))
                .accessibilityValue(future ? Text("Upcoming") : Text("\(marks.filter(\.met).count) of \(marks.count) goals met"))
                .accessibilityIdentifier(isToday ? "today.currentDay" : "today.weekday.\(calendar.component(.weekday, from: date))")
            }
        }
    }

    @ScaledMetric(relativeTo: .subheadline) private var scaledDiameter: CGFloat = 42
    private var diameter: CGFloat { min(92, max(40, scaledDiameter)) }

    @ViewBuilder private func ring(_ marks: [WeeklyReview.Mark]) -> some View {
        let base = Color.keptForegroundSecondary.opacity(0.32)
        if marks.isEmpty || marks.count > 10 {
            Circle().strokeBorder(base, lineWidth: 3)
            if !marks.isEmpty {
                Circle().inset(by: 1.5).trim(from: 0, to: CGFloat(marks.filter(\.met).count) / CGFloat(marks.count))
                    .stroke(Color.keptAccent, lineWidth: 3).rotationEffect(.degrees(-90))
            }
        } else {
            let n = CGFloat(marks.count)
            let space: CGFloat = marks.count == 1 ? 0 : 0.018
            ForEach(Array(marks.enumerated()), id: \.element.id) { index, mark in
                Circle().inset(by: 1.5).trim(from: CGFloat(index) / n + space, to: CGFloat(index + 1) / n - space)
                    .stroke(mark.met ? mark.habit.color.color(in: theme) : base,
                            style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
    }
}

extension WeeklyReview {
    struct Mark: Identifiable {
        let habit: Habit
        let met: Bool
        var id: UUID { habit.id }
    }

    func marks(on day: Date) -> [Mark] {
        habits.compactMap { row in
            guard let entry = row.current.entries.first(where: { $0.day == day }),
                  entry.isDue || entry.status == .met || entry.status == .partial || entry.status == .missed
            else { return nil }
            return Mark(habit: row.habit, met: entry.status == .met)
        }
    }
}
