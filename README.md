# Recall for iOS

Native SwiftUI build of Recall, the offline exam trainer (the Android app is the reference).

- Library, onboarding, import hub + wizard, exam detail, quiz runner, results, review, progress, settings.
- Themes: System / Light / Dark / true-black OLED, English + Arabic with per-element RTL.
- Haptics on answers and real actions.
- Import: Google Form link (junk attempt + score page reading), paste `Q:/A:/X:/W:` blocks, Recall JSON, or a results page.
- Standalone offline HTML export of an exam.

This build has no hosting / local-server feature: the app is fully offline.

## Build

Unsigned IPA for SideStore / LiveContainer / iloader is built by `.github/workflows/build.yml` on a macOS
runner (push to `main`, or run the workflow by hand). `codemagic.yaml` is the fallback route.

Locally: `brew install xcodegen && xcodegen generate && open Recall.xcodeproj`

## Layout

- `Recall/Views` — screens
- `Recall/Services` — Google Forms extraction, score parsing, HTML export, storage
- `Recall/State`, `Recall/Theme`, `Recall/Utils`, `Recall/Components`
- `RecallTests` — unit tests for the parsers and URL validation
