# Kept 1.0.16 · Review build 33

[App source](https://github.com/N3moStudio/Kept/tree/d599cb21dae048c8b64fd35334b52385351e0615) · [iPhone and iPad tests](https://github.com/N3moStudio/Kept/actions/runs/52430283309) · [Kept design guide](README.md)

## Reading the screens

- Today opens with the original habit grids on a new install. Use the toolbar button beside Add to switch to the compact list. Both views use the same records. The view menu and saved layout preference remain available. The calendar follows the configured start of the week. A date opens a separate read-only breakdown so logging stays on today.
- This Week compares completed days through yesterday against those same weekdays last week. The calendar also includes today. A day can therefore show a completed goal before that goal contributes to the weekly comparison.
- The third tab is Trackers. In This Week, the time beside each tracker is the running time since the latest reset, or since tracking began if there has been no reset. A scheduled tracker is labeled separately. Resets this week uses the displayed week. Between resets uses the entire history, through both entry points.
- A reset-to-reset interval is complete only when there are two distinct valid timestamps. Ignore the initial start, duplicate or future times and the running interval. Compare exact elapsed seconds before formatting. A day is 24 hours. “Longer than” excludes ties. With no complete intervals, show what is needed. With one, compare to that interval. With more, show mean, shortest, longest and a count.
- Use a synthetic history of 1, 2, 3, 5, 3 and 6 days between resets to check the screen. The six intervals total 20 days, so the mean is 3 days 8 hours. A current timer of 4 days 3 hours is 19 hours above the mean and longer than four of the six completed intervals. Keep comparison text neutral. The weekly screenshot fixture fixes the calendar date separately from the live simulator clock.
- English word and phrase rules suggest symbols locally in new drafts. An explicit choice takes priority. Existing symbols survive renaming and launch, including the fallback mapping for older backups. Suggested tracker icons prefer an unused related symbol. Keep all 104 symbols available from Show all icons.
- Keep the main Settings directory, app icon and theme identifiers. Display miniatures sit above the segmented picker. Use one menu for accessibility text. Vacation Mode starts with Same dates. The individual dates and active icons reflect the saved plan.

## Verification

| Area | Evidence |
| --- | --- |
| First iPhone iteration | [Initial run](https://github.com/N3moStudio/Kept/actions/runs/52424248210) revealed a clipped date, a premature count of visible history rows and stalled navigation after opening the comparison. The [next run](https://github.com/N3moStudio/Kept/actions/runs/52425110129) repeated the navigation stall on both devices. |
| Revised implementation | [Main run](https://github.com/N3moStudio/Kept/actions/runs/52430283309) passed 12 iPhone checks and 6 iPad checks. The 924-test unit suite passed with one known SwiftData observation issue in ObservationAfterFetchTests. The revised history check compares exact reset IDs after scrolling and relaunching. The new comparison uses one clock per screen and static bar geometry. |
| Additional iPhone coverage | [Display run](https://github.com/N3moStudio/Kept/actions/runs/52430424933) passed 12 of 14 checks, including all seven interface sizes, accessibility sizing, search, cold launch and both tracker routes. Two palette walks stopped at a selection assertion. The [first follow-up](https://github.com/N3moStudio/Kept/actions/runs/52440852053) reproduced both failures after returning to Appearance. |
| Colors | The static studio check verified 252 values and 126 contrast pairs. The lowest checked ratio was 5.09 to 1. |

## Package and limits

[Personal review IPA](https://github.com/N3moStudio/Kept/actions/runs/52430283309/artifacts/18111462412) · [iPhone originals](https://github.com/N3moStudio/Kept/actions/runs/52430283309/artifacts/18112535342) · [iPad originals](https://github.com/N3moStudio/Kept/actions/runs/52430283309/artifacts/18108541370)

The downloaded IPA passed ZIP integrity, version, ARM64 device and widget checks. Its unsigned SHA-256 is `ed875031021595049bd2369e821637ad0535c68c8a4f078b8a0f6b33a180fd90`. Personal signing is required. GitHub artifacts have limited retention. No official release or website update was made.

This is targeted UI coverage. The complete set of 96 UI methods, physical install and upgrade, live widget refresh, haptics, actual VoiceOver speech, motion and iOS 18 rendering were not all exercised for this revision. Use an isolated store and sample records when repeating recovery tests.
