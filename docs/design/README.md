# Kept design guide

Kept uses the [N3mo Studio conventions](STUDIO-STYLE.md) with Kept artwork, Fraunces headings, individual habit and tracker colors and native iOS navigation. The [visual guide](Theme-guide.pdf) contains illustrations. Use actual simulator captures to review changes.

## Choosing the right component

| Where | Implementation | Keep intact |
| --- | --- | --- |
| App window | Apply `StudioPresentation` in `KeptApp`. It keeps the original system category for sheets and nested pages. | Rounded system text, custom fonts and the same root identity during updates |
| Settings | `SettingsView` puts Appearance first. Use `SettingsRow`, `StudioHeading` and `keptSettingsPage()`. | Static search terms only. Add terms with new destinations. Never index habit names, dates or counts. |
| Appearance | Use the native Display picker and seven-step `StudioSizeSection`. Show a sample of the page, surface and accent for each theme. | Keep selection visible through the checkmark and selected trait. Reset to Standard is distinct from the Ultra compact first launch. |
| Buttons | Use `StudioAction` for filled and secondary actions. Use `StudioPress` where the control owns its shape, such as a vacation tile. | Preserve role, hit area and disabled behavior. Native alerts, pickers, switches, menus, toolbar actions and glass stay native. |
| Habit surfaces | Preserve the grid, charts, timer and history geometry. Adapt spacing around them. Stack comparison summaries at large sizes. | Keep both check-in paths, progress shading, individual colors, swipe actions, iPad split view and native popovers. |
| Widgets | Read the existing shared theme and keep family geometry. | The interface size belongs to the app only. |

Apply `.fontDesign(nil)` to Fraunces titles and explicitly monospaced labels. Otherwise the root’s rounded design can replace the specified face. Check the Today title and rounded weekly numerals on the same device after changing type.

During a slider drag the value label previews each step. Reflow the view tree only on release so the track stays under the finger. The step buttons, reset and accessibility adjustments apply directly. For accessibility text, use the native Display menu and put readable, labeled values beside each week’s bars. Fit symbols into fixed frames separately from text scaling.

## Palette compatibility

Display stays independent of Theme. Dark and Kept are the original defaults. Keep Kept, Tide, Iris and Ember first, with their original storage keys and color behavior. Keep all five retired values decodable. The nine additions use Kept’s eight original habit color slots. Never rewrite a habit or tracker on theme changes.

| Source | Kept choice |
| --- | --- |
| Porcelain, Sand, Glacier, Afterhours, Ion | Same names |
| Elsepin Ember | Copper, distinct from Kept’s existing Ember |
| Bloom, Blueprint, Titanium | Same names |

[Elsepin-Themes.json](Elsepin-Themes.json) records the source and derived sRGB colors. The app uses compiled values in KeptCore’s `Design/AppPalette.swift`, `Theme.swift` and `HabitTheme.swift`. Preserve the [interface credits](../../StudioNotices.md), [palette terms](../../StudioThemeNotices.md) and the notices in Settings → About Kept → Credits.

[Build 34 review and simulator evidence](REVIEW-34.md) · [Build 33](REVIEW-33.md) · [Build 32](REVIEW-32.md)

## Review a change

1. Run `python3 Scripts/check-studio.py`, `python3 Scripts/check-brand.py` and `git diff --check`. Verify the 14 roles and button foreground in each new variant. Contrast checks cover text, muted text and accent on both surfaces, plus the main button label on its fill.
2. Run the Kept scheme and the simulator regression workflow on a review branch. Use the same simulator model, OS, language and seeded records for comparisons. `ThemeScreensTests` and `VacationPlanStudyTests` capture matching screen states. Keep captures separate from the illustrative guide.
3. Run `SettingsPresentationTests`, `AppPaletteTests`, `HabitThemePickerTests` and `StudioInterfaceTests`. Check all seven positions, endpoints, reset, keyboard dismissal, empty search, cold launch, light and dark palettes, large accessibility sizes, compact phones and iPad. Look for clipping, weak contrast, unaligned dividers and controls covered by the tab bar.
4. Check a habit, edit a tracker, try both shared and per-habit vacation dates, inspect This Week and restore a test backup. Verify the widget, app upgrade and unsigned device package. Record failures, skipped checks and reruns against the exact build reviewed.
5. On a physical device verify VoiceOver order and slider speech, Reduce Motion, signing, live widget refresh and haptics. Keep these checks separate from automated results.

The starting point was Kept 1.0.16 build 30 at `c9c607652` and the Kept Elsepin style package. Future changes should start from the latest app work. Update this guide with any revised choices and keep the studio reference outside app targets.

### Trackers and Today · review 33

- Keep the four tab positions and all stored IDs. The third tab is Trackers. Each elapsed time identifies the most recent reset or, for a new tracker, the start. Timers can span weeks. Only the reset list on the weekly detail is limited to that week.
- Both tracker detail routes share Between resets. Compare the running timer with positive, finished reset-to-reset intervals. Never include the initial tracking date, open timer, duplicate timestamps or future events in the sample. One gap gets a direct comparison. Two or more show the mean, shortest, longest and a strict count of shorter gaps. Avoid ratings or shaming language.
- The Today toolbar switches between the existing Cards and List preferences. Cards retain their history grids. The compact List shows the configured week with a color per habit and an accessible count. A date opens its breakdown separately from logging. Keep partial days and unfinished avoidance goals open. Use one fill fraction above ten marks so the ring stays legible.
- This Week compares the same finished weekdays. Show the actual cutoff, raw totals and percentage change. Use a count when last week was zero. Preserve the opening-day state and labeled stacked bars at large sizes.
- Suggest icons locally as English names are typed, preserve a manual selection through edits and retain existing legacy fallbacks. Never rotate existing choices. Check both icon previews, the expanded catalog, saved selection after relaunch and the active icons in Vacation Mode. Keep the Settings root unchanged.
- Run TrackerDesignTests, TrackerDesignUITests, TrackerInterfaceTests and ReviewReportUITests alongside the visual review. Use synthetic history for the comparison screenshots.
- The three Appearance miniatures use the selected app palette. The segmented control is the accessible selector. At accessibility sizes use the native menu without miniatures. Vacation Mode groups return dates and shows unpaused habits as round icons. Keep the existing shared dates default.
- Use one clock per comparison. The weekly detail shares its timestamp with the elapsed label. Keep the compact date inside the inset list’s rounded corners and check every saved reset ID after scrolling the history into view.

### Theme selection · review 34

Use a native full-width Form button for each palette. All rows observe the rendered theme that drives the page, including the selected trait and checkmark. Store the choice through HabitThemeDefaults so the app and widget continue using the same key. Verify every palette with one tap in Light and Dark. Check the painted surface, switch to Overview, return to Appearance and verify that the same row remains selected before trying the next one.

### Habit and tracker editors · review 35

Use a centered live icon above a single borderless name field. Keep the same type, alignment and height while editing. Match the cursor and thin focus line to the chosen color. Return dismisses the keyboard and only the confirmation button saves. Keep Color, Icon and the tracker’s two start controls directly visible. Keep native date limits for existing resets. Keep the current symbol in the quick choices even when it comes from the full library.

All icons opens a searchable sheet. Search symbol names and the local English aliases used for suggestions. A choice in the sheet stays provisional until Done. Cancel or a swipe discards that choice. Manual picks take priority over automatic suggestions. Check focus, keyboard dismissal, search, draft cancellation, persistence, large text and both device widths with sample data.

Present the icon library from the editor’s navigation stack so Form row reuse cannot close it. At standard widths use two rows of six quick choices. Use four or three columns when the available width or accessibility category calls for it. Keep the checkmark inside its 30-point swatch at every text size.

#### Build 35 verification

The first simulator pass exposed a picker that dismissed during editing. After moving presentation to the navigation stack, [the revised run](https://github.com/N3moStudio/Kept/actions/runs/52683153598) at `def81c21fdd21463fbd8b91b44655a76b4772cc5` passed 11 targeted UI checks on iPhone 17 Pro (26.5) and 9 on iPhone 18 Pro Max (27.2). The 925 unit tests passed with one known SwiftData observation issue. The queued iPad job was canceled. An [iPad Air 13-inch retry](https://github.com/N3moStudio/Kept/actions/runs/52691652194) on 27.2 with unchanged app and test sources passed all 7 checks.

Reviewed simulator captures for in-place editing, quick choices, library search and accessibility text. The device archive passed integrity and arm64 app and widget checks. Personal signing and physical-device review remain outstanding.

### First use and selection feedback · review 36

Keep the first-use screens in Today, Overview and Trackers consistent with FirstUseTitle, a theme-tinted symbol and one creation action. VoiceOver reads the title once. Keep the Today welcome line and all existing app artwork. Use StudioPress on color swatches and icon buttons, with one selection tick only for a different manual choice. A suggested icon, an unchanged selection and a restored preference should stay quiet. Verify the three empty screens on iPhone and iPad and check the picker at accessibility text sizes.

Backup import must validate habit and daily entry identities before preview and merge. Check that restoring a large file twice preserves IDs and counts, and that rejecting a duplicate leaves existing records untouched. Device appearance choices remain local.

### Archives · review 37

Long-press a Today habit, an Overview habit label or a tracker to archive it. Keep Archive before Delete and retain the detail menus. Settings lists Archived habits and Archived trackers separately, with counts and an Unarchive action. Tracker archiving hides the item from active lists and weekly comparisons while preserving the original start, reset identities, order and appearance. Time continues to run. Both JSON and CSV backups include the archives. Verify migration from v10 and repeat imports into a fresh store.

Recently Deleted supports Archive on each row and Move to Archive for a selection. Validate the entire selection and save once. Archived records leave the expiry queue and return to backups.

[Review 37](https://github.com/N3moStudio/Kept/actions/runs/52926015556) passed 41 focused unit tests and 3 iPhone UI checks, including v10 migration, repeated JSON and CSV import, mixed archive recovery past expiry, long presses and unarchiving. Personal signing and a physical device upgrade remain unverified.
