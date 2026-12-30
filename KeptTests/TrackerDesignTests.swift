import Foundation
import Testing
import UIKit
import KeptCore
@testable import Kept

struct TrackerDesignTests {
    private let base = Date(timeIntervalSince1970: 1_700_000_000)
    private func time(_ hours: Int) -> Date { base.addingTimeInterval(Double(hours) * 3600) }
    private func tracker(_ hours: [Int]) -> TimeSinceTracker {
        TimeSinceTracker(name: "Late-night scrolling", startedAt: base,
                         resets: hours.map { TimeSinceReset(date: time($0)) })
    }

    @Test func countsOnlyCompletedGaps() {
        let result = ResetIntervals(tracker([99, 12, 14, 14, 9, 18]), asOf: time(22))
        #expect(result.gaps == [10800, 7200, 14400])
        #expect(result.shortest == 7200)
        #expect(result.longest == 14400)
        #expect(result.average == 10800)
        #expect(result.shorterCount(than: 10800) == 1)
        #expect(result.latest == time(18))
    }

    @Test func newAndScheduled() {
        #expect(ResetIntervals(tracker([]), asOf: base).average == nil)
        #expect(ResetIntervals(tracker([1]), asOf: time(40)).longest == nil)
        #expect(ResetIntervals(tracker([1, 2]), asOf: time(-1)).latest == nil)
        #expect(ResetIntervals(tracker([1, 2]), asOf: time(2)).average == 3600)
    }

    @Test func backfillAndUndo() throws {
        var value = tracker([1, 10])
        let event = try value.recordPreviousReset(at: time(4), now: time(12))
        #expect(ResetIntervals(value, asOf: time(12)).average == 16200)
        value.undoPreviousReset(event)
        #expect(ResetIntervals(value, asOf: time(12)).average == 32400)
        _ = value.deleteReset(id: value.resets[0].id)
        #expect(ResetIntervals(value, asOf: time(12)).average == nil)
    }

    @MainActor @Test func namesAndOverrides() {
        let draft = NewHabitFormModel()
        draft.name = "Read 20 pages"
        #expect(draft.icon == "book.fill")
        draft.name = "Drink WATER!"
        #expect(draft.icon == "drop.fill")
        draft.icon = "star.fill"
        draft.name = "Morning run"
        #expect(draft.icon == "star.fill")
        let saved = HabitRecord(name: "Read", icon: "star.fill")
        let edit = NewHabitFormModel(editing: saved)
        edit.name = "Workout"
        #expect(edit.icon == "star.fill")
        #expect(HabitIcon.suggestion(for: "Bread") == nil)
        #expect(HabitIcon.suggestion(for: "Late-night scrolling") == "moon.stars.fill")
        #expect(HabitIcon.suggestion(for: "late-night scrolling", excluding: ["moon.stars.fill"]) == "iphone.slash")
        #expect(HabitIcon.suggestion(for: "nail biting") == "hand.raised.fill")
        #expect(HabitIcon.suggestion(for: "No vaping") == "smoke.fill")
        #expect(HabitIcon.suggestion(for: "Walk the dog") == "dog.fill")
    }

    @Test func iconSearchUsesNamesAndAliases() {
        let icons = HabitIcon.curated
        #expect(HabitIcon.search("  ", in: icons) == icons)
        #expect(HabitIcon.search("  READING ", in: icons).contains("book.fill"))
        #expect(HabitIcon.search("gaming", in: TimeSinceTracker.symbols) == ["gamecontroller.fill"])
        #expect(HabitIcon.search("star", in: icons).contains("star.fill"))
        #expect(HabitIcon.search("water", in: ["star.fill"]).isEmpty)
        #expect(HabitIcon.search("no such symbol", in: icons).isEmpty)
    }

    @MainActor @Test func catalogRenders() {
        #expect(HabitIcon.curated.count >= 90)
        #expect(Set(HabitIcon.curated) == Set(TimeSinceTracker.symbols))
        for name in HabitIcon.curated {
            #expect(UIImage(systemName: name) != nil, "Unavailable icon \(name)")
        }
    }

    @MainActor @Test func percentageHasASafeBaseline() {
        #expect(WeeklyReview.change(current: 26, previous: 22).contains("18"))
        #expect(WeeklyReview.change(current: 0, previous: 4).contains("100"))
        #expect(WeeklyReview.change(current: 3, previous: 0) == "+3")
    }
}
