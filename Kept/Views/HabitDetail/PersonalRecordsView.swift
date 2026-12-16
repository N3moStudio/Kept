import SwiftUI
import KeptCore

struct PersonalRecordsView: View {
    let habit: Habit
    let completions: [Completion]

    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today
    @Environment(\.locale) private var locale
    @Environment(\.habitTheme) private var habitTheme

    private var streakUsesWeeks: Bool {
        if case .daysPerWeek = habit.frequency { return true }
        return false
    }

    var body: some View {
        let records = PersonalRecords(
            habit: habit, completions: completions, logicalToday: today, calendar: calendar
        )
        List {
            Section {
                record("Longest streak", count: records.longestStreak, weeks: streakUsesWeeks)
                    .accessibilityIdentifier("records.streak")
                record("Strongest week", count: records.strongestWeek?.days,
                       period: records.strongestWeek.map(weekLabel))
                    .accessibilityIdentifier("records.week")
                record("Best month", count: records.bestMonth?.days,
                       period: records.bestMonth.map(monthLabel))
                    .accessibilityIdentifier("records.month")
            } header: {
                Label {
                    Text(habit.name).font(.headline).foregroundStyle(Color.keptForeground)
                } icon: {
                    Image(systemName: habit.icon)
                        .foregroundStyle(habit.color.color(in: habitTheme))
                        .accessibilityHidden(true)
                }
                .textCase(nil)
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    if habit.type == .negative {
                        Text("Weeks and months count scheduled days with no slip recorded, including today so far.")
                    } else {
                        Text("Weeks and months count each day you met your goal, including extra days.")
                    }
                    Text("Vacation days are skipped. Ties go to the most recent period.")
                }
            }
            .listRowBackground(Color.keptBackgroundSecondary)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.keptBackground.ignoresSafeArea())
        .navigationTitle("Personal records")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func record(
        _ title: LocalizedStringKey, count: Int?, weeks: Bool = false, period: String? = nil
    ) -> some View {
        LabeledContent {
            if let count, count > 0 {
                amount(count, weeks: weeks)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(Color.keptAccent)
            } else {
                Text("No record yet").foregroundStyle(Color.keptForegroundSecondary)
            }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).foregroundStyle(Color.keptForeground)
                if let period {
                    Text(period).font(.subheadline).foregroundStyle(Color.keptForegroundSecondary)
                }
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }

    private func amount(_ count: Int, weeks: Bool) -> Text {
        if weeks { return count == 1 ? Text("1 week") : Text("\(count) weeks") }
        return count == 1 ? Text("1 day") : Text("\(count) days")
    }

    private func weekLabel(_ period: PersonalRecords.Period) -> String {
        let formatter = DateIntervalFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateTemplate = "yMMMd"
        return formatter.string(from: period.firstDay, to: period.lastDay)
    }

    private func monthLabel(_ period: PersonalRecords.Period) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.setLocalizedDateFormatFromTemplate("yMMMM")
        return formatter.string(from: period.firstDay)
    }
}
