# Recall for iOS

Offline exam trainer. Paste a public Google Form link, tap once, and the app
submits a single junk attempt, reads every answer the form releases and keeps
them saved on the phone. Quiz offline, review misses, retry what you got wrong.
The Android build is [recall-blood](https://github.com/CometBanter/recall-blood),
same Blood core, same behaviour.

## Download

Latest IPA: [Recall-Blood-unsigned.ipa](https://github.com/CometBanter/recall-ios-blood/releases/latest/download/Recall-Blood-unsigned.ipa)

It is unsigned, so sideload it with SideStore, LiveContainer or iloader
(import the IPA). Every build comes from the `build-ipa` workflow, so the run
that made this IPA is in [Actions](https://github.com/CometBanter/recall-ios-blood/actions).

## Screenshots

| | | |
|---|---|---|
| ![Your exams](docs/screenshots/library.png) | ![Import](docs/screenshots/import.png) | ![Paste a form link](docs/screenshots/importWizard.png) |
| ![Review answers](docs/screenshots/reviewAnswers.png) | ![Exam detail](docs/screenshots/examDetail.png) | ![Quiz](docs/screenshots/quizRunner.png) |
| ![Results](docs/screenshots/quizResults.png) | ![Progress](docs/screenshots/progress.png) | ![Settings](docs/screenshots/settings.png) |

## What it does

- Import a Google Form link: fetch the questions, submit one junk attempt, read
  the "View score" page and learn the answers automatically.
- Paste `Q:/A:/X:/W:` blocks, Recall JSON, or a results page instead.
- Quiz offline with multiple choice, checkboxes, short answers and grids.
- Missed-question retry, progress and per-exam scores, all stored locally.
- Themes including true black, English and Arabic with right-to-left layout,
  haptics, plus a standalone offline HTML export of an exam.

## Build

`blood/` holds the Blood core (shared with the Android build); `Recall/` is the
SwiftUI app. `.github/workflows/build.yml` runs the core tests, the Swift unit
tests, then builds the unsigned IPA on a macOS runner. Locally:
`brew install xcodegen && xcodegen generate && open Recall.xcodeproj`

## Layout

- `Recall/Views` — screens
- `Recall/Services` — Google Forms extraction, score parsing, HTML export, storage
- `Recall/State`, `Recall/Theme`, `Recall/Utils`, `Recall/Components`
- `RecallTests` — unit tests for the parsers and storage
