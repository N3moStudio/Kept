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

Apply `.fontDesign(nil)` to Fraunces titles, the This Week score and explicitly monospaced labels. Otherwise the root’s rounded design can replace the specified face. Check the Today title and numerals on the same device after changing type.

During a slider drag the value label previews each step. Reflow the view tree only on release so the track stays under the finger. The step buttons, reset and accessibility adjustments apply directly. For accessibility text, use the native Display menu and put readable, labeled values beside each week’s bars. Fit symbols into fixed frames separately from text scaling.

## Palette compatibility

Display stays independent of Theme. Dark and Kept are the original defaults. Keep Kept, Tide, Iris and Ember first, with their original storage keys and color behavior. Keep all five retired values decodable. The nine additions use Kept’s eight original habit color slots. Never rewrite a habit or tracker on theme changes.

| Source | Kept choice |
| --- | --- |
| Porcelain, Sand, Glacier, Afterhours, Ion | Same names |
| Elsepin Ember | Copper, distinct from Kept’s existing Ember |
| Bloom, Blueprint, Titanium | Same names |

[Elsepin-Themes.json](Elsepin-Themes.json) records the source and derived sRGB colors. The app uses compiled values in KeptCore’s `Design/AppPalette.swift`, `Theme.swift` and `HabitTheme.swift`. Preserve the [interface credits](../../StudioNotices.md), [palette terms](../../StudioThemeNotices.md) and the notices in Settings → About Kept → Credits.

[Build 32 review and simulator evidence](REVIEW-32.md)

## Review a change

1. Run `python3 Scripts/check-studio.py`, `python3 Scripts/check-brand.py` and `git diff --check`. Verify the 14 roles and button foreground in each new variant. Contrast checks cover text, muted text and accent on both surfaces, plus the main button label on its fill.
2. Run the Kept scheme and the simulator regression workflow on a review branch. Use the same simulator model, OS, language and seeded records for comparisons. `ThemeScreensTests` and `VacationPlanStudyTests` capture matching screen states. Keep captures separate from the illustrative guide.
3. Run `SettingsPresentationTests`, `AppPaletteTests`, `HabitThemePickerTests` and `StudioInterfaceTests`. Check all seven positions, endpoints, reset, keyboard dismissal, empty search, cold launch, light and dark palettes, large accessibility sizes, compact phones and iPad. Look for clipping, weak contrast, unaligned dividers and controls covered by the tab bar.
4. Check a habit, edit a tracker, try both shared and per-habit vacation dates, inspect This Week and restore a test backup. Verify the widget, app upgrade and unsigned device package. Record failures, skipped checks and reruns against the exact build reviewed.
5. On a physical device verify VoiceOver order and slider speech, Reduce Motion, signing, live widget refresh and haptics. Keep these checks separate from automated results.

The starting point was Kept 1.0.16 build 30 at `c9c607652` and the Kept Elsepin style package. Future changes should start from the latest app work. Update this guide with any revised choices and keep the studio reference outside app targets.
