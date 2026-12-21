import Foundation
import SwiftUI
import Testing
@testable import Kept

@MainActor
struct SettingsPresentationTests {
    @Test func everyPositionKeepsAccessibilityAndRespectsTheSystemFloor() {
        let ordinary: [DynamicTypeSize] = [.xSmall, .small, .medium, .large, .xLarge, .xxLarge, .xxxLarge]
        let accessibility: [DynamicTypeSize] = [.accessibility1, .accessibility2, .accessibility3,
                                                .accessibility4, .accessibility5]
        let shifts = [-5, -4, -3, -2, -1, 0, 1]
        for (index, scale) in StudioSize.allCases.enumerated() {
            for (system, size) in ordinary.enumerated() {
                let expected = ordinary[min(6, max(0, system + shifts[index]))]
                #expect(scale.relative(to: size) == expected)
            }
            for size in accessibility { #expect(scale.relative(to: size) == size) }
        }
    }

    @Test func stepsPaddingAndStoredPositionsStayCompatible() {
        let steps = StudioSize.allCases
        let insets: [CGFloat] = [12, 13, 14, 16, 16, 16, 16]
        let gaps: [CGFloat] = [0, 2, 4, 2, 0, 0, 0]
        #expect(steps.map(\.rawValue) == Array(-2...4))
        #expect(StudioSize.read(-99) == .ultraCompact)
        #expect(StudioSize.read(99) == .ultraCompact)
        #expect(StudioSize.standard.rawValue == 2)
        for (i, scale) in steps.enumerated() {
            #expect(StudioSize.read(scale.rawValue) == scale)
            #expect(scale.adjusted(by: -1) == (i == 0 ? nil : steps[i - 1]))
            #expect(scale.adjusted(by: 1) == (i == 6 ? nil : steps[i + 1]))
            #expect(scale.adjusted(by: 0) == nil)
            #expect(scale.adjusted(by: 2) == nil)
            #expect(scale.extraTextSpacing == gaps[i])
            #expect(scale.metric(regular: 16, compact: 14, accessibility: false) == insets[i])
            #expect(scale.metric(regular: 16, compact: 14, accessibility: true) == 16)
        }
    }

    @Test func reduceMotionLeavesThePressCueWithoutMovingTheButton() {
        let normal = StudioFeedback(pressed: true, enabled: true, reduceMotion: false)
        let reduced = StudioFeedback(pressed: true, enabled: true, reduceMotion: true)
        let disabled = StudioFeedback(pressed: true, enabled: false, reduceMotion: false)
        #expect(normal.scale == 0.975)
        #expect(reduced.scale == 1)
        #expect(reduced.animation == nil)
        #expect(reduced.opacity == normal.opacity)
        #expect(disabled.scale == 1)
        #expect(disabled.opacity < reduced.opacity)
    }

    @Test func settingsMatchesAllWordsInAnyOrder() {
        #expect(StudioQuery("  ").isEmpty)
        #expect(StudioQuery("  ").matches("All settings"))
        #expect(StudioQuery("  TeXt   size  ").matches("Interface size and text"))
        #expect(!StudioQuery("text animals").matches("Interface size and text"))
    }
}
