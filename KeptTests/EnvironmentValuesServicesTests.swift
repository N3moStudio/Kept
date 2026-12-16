import Testing
import SwiftUI
@testable import Kept
import KeptCore

@Suite("EnvironmentValues service registration")
struct EnvironmentValuesServicesTests {
    @Test("Default habitScoreCalculator is a DefaultHabitScoreCalculator")
    func defaultCalculatorRegistered() {
        let env = EnvironmentValues()
        #expect(env.habitScoreCalculator is DefaultHabitScoreCalculator)
    }
}
