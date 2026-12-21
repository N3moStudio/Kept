import Foundation
import SwiftUI
import Testing
@testable import Kept

@MainActor
struct SettingsPresentationTests {
    @Test func everyPositionKeepsAccessibilityAndRespectsTheSystemFloor() {
        for scale in StudioSize.allCases {
            #expect(scale.relative(to: .accessibility1) == .accessibility1)
            #expect(scale.relative(to: .accessibility5) == .accessibility5)
        }
        #expect(StudioSize.ultraCompact.relative(to: .large) == .xSmall)
        #expect(StudioSize.largest.relative(to: .large) == .xLarge)
    }

    @Test func compactOrdinaryTypeLeavesAccessibilityUnchanged() {
        #expect(StudioSize.standard.relative(to: .xSmall) == .xSmall)
        #expect(StudioSize.standard.relative(to: .large) == .medium)
        #expect(StudioSize.standard.relative(to: .xxxLarge) == .xxLarge)
        for size in [DynamicTypeSize.accessibility1, .accessibility2, .accessibility3, .accessibility4, .accessibility5] {
            #expect(StudioSize.standard.relative(to: size) == size)
        }
    }

}
