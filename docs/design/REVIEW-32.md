# Kept 1.0.16 · Build 32 design review

[App source](https://github.com/N3moStudio/Kept/tree/0135ccd00049b4c315fea672f18fb60b329a6c5b) · [Original build and test run](https://github.com/N3moStudio/Kept/actions/runs/50891498006) · [Style guide](README.md)

## Decisions to keep

- The first appearance patch used the same habit sample for each new theme. Preview the actual page, surface and accent instead. Check selection visually and with the selected accessibility trait.
- The root rounded font design initially overrode Fraunces. Keep the explicit design reset on the Today title, weekly score, vacation headings, branded display type and monospaced labels.
- At accessibility sizes the segmented Display picker is difficult to read. Use the native menu, remove redundant artwork, adapt the title and show separate labeled comparisons in This Week. Keep icons within their frames while text scales.
- Use a temporary label preview while dragging the size slider. Applying the new size on release keeps the thumb and the track aligned. The saved positions still run from −2 to 4.
- On the 848-point iPad slider, a normalized XCTest adjustment to zero landed at Extra compact. The repeat dragged from the actual thumb to both edges and reached Ultra compact and Largest. Retain the full endpoint, disabled-state, navigation and relaunch assertions.
- Build 32 keeps the nine-tile app icon. Separate logo concepts are outside the app and the review branch.

## Evidence

The original workflow did not finish green. Some hosted Macs were unavailable, and the following checks have separate evidence. The iPad follow-up rebuilt only the harness for use with the archived build 32 simulator app and verified that the test plan was unchanged. The other repeats reused the original app and compiled tests.

| Check | Evidence |
| --- | --- |
| First two iterations | [Original Kept build 30 and the two unmodified patches](https://github.com/N3moStudio/Kept/actions/runs/50878364425) on iPhone 17 Pro, iOS 26.5 |
| Refined controls | [Six focused UI journeys and nine unit tests](https://github.com/N3moStudio/Kept/actions/runs/50891178759) |
| Settings | [All 13 on a fresh runner](https://github.com/N3moStudio/Kept/actions/runs/50904319025) after an accessibility startup timeout on iOS 27.2 |
| Theme and size comparisons | [Eight checks with the original compiled tests](https://github.com/N3moStudio/Kept/actions/runs/50925542104) |
| Dark mode | [Eight checks and Today’s color and tab bar check](https://github.com/N3moStudio/Kept/actions/runs/50924514831) |
| Time Since | [Three focused repeats](https://github.com/N3moStudio/Kept/actions/runs/50935479926) restored the exact reset on iOS 26.5 after the original test missed Undo. A supplemental iOS 27.2 repeat had no available runner. |
| iPad | [Direct drag and persistence](https://github.com/N3moStudio/Kept/actions/runs/50924392667) passed. The timer pause check passed on the first run and failed on that repeat. [All 18 iPad checks then passed together](https://github.com/N3moStudio/Kept/actions/runs/50933977881), including pause and resume, both slider endpoints and relaunch. |

Across the original run and repeats, all 136 planned UI executions covering 93 distinct methods have passing results. The original suite reported 917 passed unit tests and one expected SwiftData observation failure. All 82 sample records survived migration and restart. Each of the 26 rendered theme and display combinations had a distinct page color. For the supplied studio choices, 252 compiled values matched the guide and the minimum contrast for the 126 documented pairs was 5.09 to 1.

Artifacts have limited retention. Recreate the comparisons using the same seed data and simulator profile in the design guide. Personal signing, a physical upgrade, actual VoiceOver speech, motion and haptics, device widget refresh and iOS 18 rendering require separate checks.
