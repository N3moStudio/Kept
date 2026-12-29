# Kept 1.0.16 · Review build 34

[App source](https://github.com/N3moStudio/Kept/tree/04edb12acbf24effa6a2c09e59dac0eed2af1fa2) · [GitHub Actions](https://github.com/N3moStudio/Kept/actions/runs/52454018434) · [Design guide](README.md) · [Previous review](REVIEW-33.md)

## Theme selection

The previous iPhone tests intermittently lost the selected state after returning from Overview. The old implementation passed an additional iOS 26 run, so the earlier failures do not establish that the stored preference was lost. Build 34 gives each palette its own native Form button with a full-width hit area. The button writes through HabitThemeDefaults. The checkmark and selected accessibility trait both read the rendered theme from the same environment that paints the page. Keep the existing shared key, legacy mappings, display setting and individual habit colors.

Repeat the light and dark checks in HabitThemePickerTests for each theme. Tap once, assert the selected trait, inspect page pixels, switch to Overview, return to Appearance and check selection again. Capture the actual screen if that assertion times out. Also confirm the selection survives a cold launch and changing the interface size.

## Evidence

| Simulator | Passed UI checks | Captures |
| --- | ---: | --- |
| iPhone 17 Pro, iOS 26.5 | 19 | [Screens](https://github.com/N3moStudio/Kept/actions/runs/52454018434/artifacts/18120094840) |
| iPhone 18 Pro Max, iOS 27.2 | 13 | [Screens](https://github.com/N3moStudio/Kept/actions/runs/52454018434/artifacts/18123067585) |
| iPad Air 13-inch (M4), iPadOS 26.5 | 8 | [Screens](https://github.com/N3moStudio/Kept/actions/runs/52454018434/artifacts/18119340537) |

These 40 executions include repeats. The 924-test unit suite completed with one known SwiftData observation issue. ObservationAfterFetchTests deliberately repeats an intermediate fetch that detaches an observer. The app already resolves records through its query. The tests for stepping a counter in day detail and through Today both passed.

Across the two iPhones, all 104 captures of Appearance and Overview had the expected page and surface colors for 13 choices in two appearances. Each phone rendered 26 distinct Overview backgrounds. The nine supplementary themes preserved the four most prominent individual habit shades in the sample grids. The static check matched 252 studio color values and verified 126 contrast pairs, with a minimum ratio of 5.09 to 1. The seven interface sizes, larger accessibility text, tracker comparison, layout persistence, reset recovery and separate vacation returns also passed targeted tests.

## Personal package

[Unsigned IPA](https://github.com/N3moStudio/Kept/actions/runs/52454018434/artifacts/18119967231) · 7,086,909 bytes · iOS 18 or later

SHA-256 before signing is `9682e1bbf469baadbddcb1463b630640f4ac5852dc3d2e543fa5ddad21bbd41c`. The app and bundled widget passed ZIP integrity, version and ARM64 device checks. GitHub artifacts have limited retention.

This review used selected simulator tests. Remaining device checks include personal signing, a physical install and upgrade, VoiceOver speech, haptics and widget refresh. The entire UI inventory and iOS 18 rendering were not rerun for this patch. No release or website change was made.
