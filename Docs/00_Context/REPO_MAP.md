# Repo map

Every folder in One Word and what belongs in it. High level — for depth on the app's
layering see [ARCHITECTURE.md](ARCHITECTURE.md); for what the app *is*, see
[PROJECT_CONTEXT.md](PROJECT_CONTEXT.md).

```
One Word/
├── OneWord/              macOS app target
├── OneWordWidget/        WidgetKit extension target
├── OldSchoolNotes/       OldSchool Notes: a separate macOS notes app, own target and scheme
├── OneWord.xcodeproj/    project file — see "Adding files" below
├── tools/                verification gates + word generators (not shipped)
├── site/                 public website — landing, privacy, support; Firebase Hosting (not part of any Xcode target)
└── Docs/                 all written docs — see Docs/README.md
```

## OneWord/ — the app

| Path | Holds | Rule |
|---|---|---|
| `OneWordApp.swift` | `@main`, window + scene, app-active refresh. | Entry point. Not a layer. |
| `WordCapture.swift` | AppKit glue: `NSServices` "Save to One Word", the capture HUD. | Neither M, V, nor VM — AppKit lives at root. |
| `WordRefreshShortcut.swift` | Mac-only AppKit bridge for Home's window-local double-space refresh. | AppKit glue at root. |
| `Views/` | SwiftUI `View`s only. | **No data loading, no persistence, no JSON.** |
| `ViewModels/` | `@Observable` classes driving those views. | `import Observation` only — **never** SwiftUI, never a view type. This is the testable seam. |
| `Models/` | App-only data and state: `Wordbook`, `Appearance`, `LearnedWords`, `RelatedWords`, `Sentences`, `CloudSync`, `Rounds`, `Recall`, `Reminder`, `Level` — and app-only data files (`sentences.json`, `rounds.json`). | No SwiftUI. Not visible to the widget. |
| `Sounds/` | Real recordings a sound book plays, `<book>-<term>.m4a` (Cats & Dogs: `pets-trill.m4a`), named by each entry's `sound` field. CC0; provenance in `Docs/06_Misc/PETS_SOUND_CANDIDATES.md`. | App-only, not visible to the widget. `check_words` fails if a `sound` has no file here. |
| `Pictures/` | The picture book's photos, `pictures-<term>.jpg` (≤800px JPEG), named by each entry's `image` field. CC0 / public domain from Wikimedia Commons; provenance in `Docs/06_Misc/PICTURES_IMAGE_SOURCES.md`. | App-only, not visible to the widget. `check_words` fails if an `image` has no file here. |
| `Shared/` | `Word`, `WordProvider`, `WordSelectionStore`, `SavedWords`, `Theme`, `AppGroup`, `Shelves` (with `Shelves.json`, the per-release switch for which dictionaries show), and every `<book>.json`. | **Member of BOTH targets.** Anything the widget reads must live here. |
| `Assets.xcassets/` | App icon (Mac set plus one iOS 1024), accent color, dictionary covers, avatars. | |
| `OneWord.entitlements`, `OneWord-iOS.entitlements` | One per platform, picked by `CODE_SIGN_ENTITLEMENTS[sdk=…]`. The iOS one has no sandbox key and a `group.`-prefixed App Group. | Edit the iOS file by hand: Xcode's Signing editor only touches the Mac one. |
| `PrivacyInfo.xcprivacy` | Required-reason APIs (UserDefaults) and collected data types. Required for an iOS upload. | |

## OneWordWidget/ — the widget

`WordWidget`, `WordTimelineProvider`, `WordWidgetView`, `WordEntry`, `RefreshWordIntent`, plus
`OneWordWidget.entitlements` / `OneWordWidget-iOS.entitlements` (one per platform, as the app's)
and `PrivacyInfo.xcprivacy` (the widget is its own binary, so it declares its own). This folder is
**not** synchronized: a new file here needs a `project.pbxproj` reference.

No view models: a widget is timeline-driven, not user-event-driven, so `TimelineProvider`
*is* its driver. It reads `OneWord/Shared/` and nothing else from the app.

## OldSchoolNotes/ — a second app

A standalone, Mac-only, sandboxed notes app (SwiftUI + SwiftData, bundle ID
`com.hariom.swift.oldschoolnotes`). It shares the project file with One Word and nothing else:
no `OneWord/Shared/`, no Firebase, no widget.

## tools/ — gates and generators

| Path | What |
|---|---|
| `check_words.sh` | Every book decodes; date→word mapping is deterministic. |
| `check_related.sh` | Related-words embedding coverage per book (≥99%). |
| `check_learned.sh` | Learned-log recording and per-shelf counting. |
| `check_capture.sh` | Pinned-word precedence over the daily offset. |
| `check_shelves.sh` | Which dictionaries show: `Shelves.json` is sound, a broken one fails closed, and the widget offers every shelf the app does. |
| `check_sentences.sh` | Practice corpus decodes; the reel's draw excludes and stays uniform. |
| `check_rounds.sh` | The Daily Round: `rounds.json` is sound and in order, round numbers, missed → known → yours, the comeback word, resuming, the reminder's words, the starting level. |
| `check_sync.sh` | iCloud sync's merge rules: earliest learned date, latest answer, furthest round, latest bookmark event wins, tombstones, idempotence. |
| `*Check.swift` | Headless harnesses the `check_*.sh` scripts compile and run. |
| `gen_words/` | Python word-set generation/translation. Has its own README. |

Run all eight before calling work done:

```bash
for s in check_words check_related check_learned check_capture check_sentences check_shelves check_rounds check_sync check_assets; do bash tools/$s.sh; done
```

They compile source **by explicit path** — moving a Swift file means updating the script
that names it.

## Docs/ — written docs

Top-level folders are artifact types in workflow order; `Audit/` and `Resolved/` sit beneath
the artifact they challenge, so a plan and its audits live together.

```
00_Context/   standing truth (this file, ARCHITECTURE, PROJECT_CONTEXT, DESIGN_BRIEF)
01_Brainstorm/
02_Plan/         Audit/  Resolved/
03_Checklist/    Audit/  Resolved/
04_PR/           Review/ Fixed/
05_Thoughts/  06_Misc/
```

[Docs/README.md](../README.md) has the routing table: match what you produced to a row and
it names the exact path. Only `00_Context/` is kept current — the rest is a point-in-time record.

## Adding files

`OneWord/` and `OldSchoolNotes/` are Xcode 16 **file-system-synchronized groups** (the two
`PBXFileSystemSynchronizedRootGroup`s in `project.pbxproj`): create a file or folder on disk
and it joins that folder's app target automatically. No `project.pbxproj` edit, no target-membership
step. `OneWordWidget/` is **not** synchronized: the widget target lists its files explicitly,
so a new widget file needs a project-file edit.

One exception. `OneWord/Shared/` files are *also* referenced by explicit path in
`project.pbxproj` so the widget target can compile them. **Moving or renaming anything in
`Shared/` breaks the widget build** and needs a project-file edit. Everything else moves freely.

## Where things get referenced from outside the code

Move a file, and grep these too — they name paths as strings, so the compiler won't catch it:

- `tools/check_*.sh` — compile source by path.
- `site/public/privacy.html` — the privacy policy states what the app stores and fetches:
  `AuthViewModel.publishJoinDate`, the use of `photoURL`, the fields in `FeedbackViewModel.send`,
  and the Firebase products linked in `project.pbxproj`. Change any of those and re-read the page.
- `.claude/workflows/*.js` and `.claude/commands/*.md` — tell agents which files to read.
- `Docs/00_Context/*` — kept current.
- `Docs/01_*` through `Docs/06_*` — **do not update.** Point-in-time records; stale paths
  in them are correct.
