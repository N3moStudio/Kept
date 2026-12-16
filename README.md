# Kept

The promises you've kept. The habits you've built.

![Kept folded K](branding/app-icons/AppIconKept.svg)

Kept is a source-available iPhone and iPad habit tracker. Check off a habit, record a slip, count repetitions or time a session. Correct a day in Overview, share a weekly summary, track time between resets and export your history. Local data can be private. Review exports before sharing.

## Dark Cards

Choose **Settings → Appearance → Dark Cards** for the dark Today preview. Edit each habit to choose its own color. The sample uses Purple for Morning meditation, Mint for Read and Blue for Drink water. Empty days stay neutral. Use the View menu at the top left of Today to show the reorder handles.

## Development

[Public history](https://github.com/N3moStudio/Kept) · [Issues](https://github.com/N3moStudio/Kept/issues) · [Privacy](PRIVACY.md) · [Credits](Kept/Resources/OpenSourceNotices.txt)

The public testing branch is [kept/build-25](https://github.com/N3moStudio/Kept/tree/kept/build-25). It includes no approved Kept release. Clone it with `git clone --branch kept/build-25 https://github.com/N3moStudio/Kept.git`. On a Mac open Kept.xcodeproj, select the Kept scheme and an iOS 18 or newer simulator. The validation jobs prefer Xcode 26.6 and log the actual version used. Host and widget versions come from their common project settings.

Run `python3 Scripts/check-brand.py` from the repository root. Follow [GitHub simulator testing](https://github.com/N3moStudio/Kept/actions/workflows/simulator-regression.yml) for unit tests, UI journeys and synthetic captures. Website and device delivery are separate. Only after native validation and upgrade review, run `bash Scripts/package-personal.sh` on a Mac for an unsigned personal package. Verify signing and App Group access separately before installing over an existing copy.

## Rights

You can edit and share the covered work free with credit and license notices. Charging for covered work or access to it is prohibited. The [license](LICENSE) separates brand and website terms. Kadō by Sébastien Castiel and ThinkingOrbsKit by Jakub Antalik retain their MIT grants, as does all earlier MIT material. See [contributions](CONTRIBUTING.md).
