# Docs

Written docs for One Word. Code lives in `OneWord/` — see
[00_Context/REPO_MAP.md](00_Context/REPO_MAP.md).

Top-level folders are **artifact types**, numbered in workflow order. A type that gets
challenged and revised has `Audit/` and `Resolved/` beneath it, so a plan and its audits
sit together instead of being filed apart.

```
Docs/
├── 00_Context/          standing truth — kept current, never archived
├── 01_Brainstorm/       options weighed, nothing committed yet
├── 02_Plan/             the decided approach
│   ├── Audit/           adversarial passes over the plan
│   └── Resolved/        the plan after audit findings are answered
├── 03_Checklist/        the plan decomposed into buildable, checkable items
│   ├── Audit/           adversarial passes over the checklist
│   └── Resolved/        the checklist after audit findings are answered
├── 04_PR/               shipping a change
│   ├── Review/          review findings, and validations of them
│   └── Fixed/           what was actually fixed in response
├── 05_Thoughts/         loose notes, half-ideas, open questions — no format
└── 06_Misc/             anything that fits nowhere above
```

## Where do I save this? (for agents)

| You produced | Save as |
|---|---|
| Options weighed, nothing decided | `01_Brainstorm/<FEATURE>_BRAINSTORM.md` |
| A committed approach | `01_Brainstorm/<FEATURE>_STRATEGY.md` |
| A file-level implementation plan | `02_Plan/<FEATURE>_PLAN.md` |
| An audit of a plan | `02_Plan/Audit/<FEATURE>_PLAN_AUDIT.md` (re-audits: `_R2`, `_R3`) |
| A plan revised to answer its audit | `02_Plan/Resolved/<FEATURE>_PLAN_RESOLVED.md` |
| A build checklist | `03_Checklist/<FEATURE>_CHECKLIST.md` |
| An audit of a checklist | `03_Checklist/Audit/<FEATURE>_CHECKLIST_AUDIT.md` |
| A checklist revised to answer its audit | `03_Checklist/Resolved/<FEATURE>_CHECKLIST_RESOLVED.md` |
| Code-review findings on a change | `04_PR/Review/<FEATURE>_REVIEW.md` |
| A validation of review findings | `04_PR/Review/<FEATURE>_REVIEW_VALIDATION.md` |
| A record of what got fixed and what was declined | `04_PR/Fixed/<FEATURE>_FIXES.md` |
| A rough note or open question | `05_Thoughts/<TOPIC>.md` |
| None of the above | `06_Misc/<TOPIC>.md` |

Which skill lands where:

| Skill | Folder |
|---|---|
| `/brainstorm`, `/strategize` | `01_Brainstorm/` |
| `/plan` | `02_Plan/` |
| `/plan-audit` | `02_Plan/Audit/` |
| `/plan-resolver` | `02_Plan/Resolved/` |
| `/checklist` | `03_Checklist/` |
| `/checklist-audit` | `03_Checklist/Audit/` |
| `/code-review`, `/validate-findings` | `04_PR/Review/` |

## Rules that keep this navigable

- **`<FEATURE>` is the join key.** Same screaming-snake prefix everywhere — the folders split
  a dossier up, and that prefix is the only thing tying it back together.
  `grep -rl RELATED_WORDS Docs/` returns the whole trail.
- **Screaming snake case**, `.md`. `RELATED_WORDS_PLAN.md`, not `related-words-plan.md`.
- **`Resolved/` is a new file, `Audit/` re-runs are a new file.** Never overwrite an audit
  or the plan it challenged — the point is the trail from what was proposed to what survived.
- **Cross-folder links need `../`**, and `../../` from inside `Audit/` or `Resolved/`.
- **Don't refresh stale file paths inside `01`–`06`.** They record what was thought and
  decided at the time. Only `00_Context/` is kept current.
- **Add a line to "Dossiers"** when you start a new feature's docs.

## 00_Context — read these first

- [REPO_MAP.md](00_Context/REPO_MAP.md) — every folder in the repo and what belongs in it.
- [ARCHITECTURE.md](00_Context/ARCHITECTURE.md) — MVVM layers, data flow, where a new file goes.
- [PROJECT_CONTEXT.md](00_Context/PROJECT_CONTEXT.md) — what the app is and why.
- [DESIGN_BRIEF.md](00_Context/DESIGN_BRIEF.md) — the visual language.

## Dossiers

- **Related words** — shipped.
  [brainstorm](01_Brainstorm/RELATED_WORDS_BRAINSTORM.md) →
  [plan](02_Plan/RELATED_WORDS_PLAN.md) ·
  [audit](02_Plan/Audit/RELATED_WORDS_PLAN_AUDIT.md) ·
  [audit r2](02_Plan/Audit/RELATED_WORDS_PLAN_AUDIT_R2.md) →
  [checklist](03_Checklist/RELATED_WORDS_CHECKLIST.md) ·
  [checklist audit](03_Checklist/Audit/RELATED_WORDS_CHECKLIST_AUDIT.md) →
  [review validation](04_PR/Review/RELATED_WORDS_REVIEW_VALIDATION.md)
  *(the plan was revised in place to r4 — predates `Resolved/`)*
- **Startup dictionary** — shipped.
  [brainstorm](01_Brainstorm/STARTUP_DICTIONARY_BRAINSTORM.md)
- **Firebase auth** — planned, not built.
  [plan](02_Plan/FIREBASE_AUTH_PLAN.md) ·
  [audit](02_Plan/Audit/FIREBASE_AUTH_PLAN_AUDIT.md) →
  [resolved plan](02_Plan/Resolved/FIREBASE_AUTH_PLAN_RESOLVED.md)
  *(blockers B1/B2 patched; majors M1/M2 carried forward unpatched — see its §0)*
- **Apple sign-in** — shipped (PR #8, `fb65fae`). Build and all gates green; Apple enabled
  in Firebase (S1) and a real Apple sign-in confirmed by hand. The rest of the manual matrix
  (M2–M11) was not run before merge — it's still open in the resolved checklist.
  [plan](02_Plan/APPLE_SIGN_IN_PLAN.md) ·
  [audit](02_Plan/Audit/APPLE_SIGN_IN_PLAN_AUDIT.md) →
  [resolved plan](02_Plan/Resolved/APPLE_SIGN_IN_PLAN_RESOLVED.md) →
  [checklist](03_Checklist/APPLE_SIGN_IN_CHECKLIST.md) ·
  [checklist audit](03_Checklist/Audit/APPLE_SIGN_IN_CHECKLIST_AUDIT.md) →
  [resolved checklist](03_Checklist/Resolved/APPLE_SIGN_IN_CHECKLIST_RESOLVED.md)
  *(**tick the resolved checklist** — it stands alone; its git gates diff against the fork
  point, so they still check after a commit.)*
  *(every audit finding resolved — build from the resolved plan, it stands alone.
  Operator calls: delete `apple_icon`, Apple button first, static button titles)*
  *(second provider on the existing Firebase gate; custom button matching Google's;
  account deletion + token revocation deferred to its own plan — fork F2)*
- **Feedback** — planned, not built.
  [plan](02_Plan/FEEDBACK_PLAN.md) ·
  [audit](02_Plan/Audit/FEEDBACK_PLAN_AUDIT.md) →
  [resolved plan](02_Plan/Resolved/FEEDBACK_PLAN_RESOLVED.md)
  *(email + an in-app note filed to a Firestore `complaints` collection; every audit finding
  resolved — build from the resolved plan, it stands alone)*
- **Themes** — built on `feat/themes` (Steps 1–4: the `Appearance` refactor, Midnight's repaint +
  the popover fix, Umber, these docs); not merged. Build and gates green; the by-eye checks in
  the resolved checklist are still open.
  [brainstorm](01_Brainstorm/THEMES_BRAINSTORM.md) *(written after the plan — it had no
  upstream brainstorm; weighs which themes to ship and argues F1/F2)* →
  [plan](02_Plan/THEMES_PLAN.md) ·
  [audit](02_Plan/Audit/THEMES_PLAN_AUDIT.md) →
  [resolved plan](02_Plan/Resolved/THEMES_PLAN_RESOLVED.md) →
  [checklist](03_Checklist/THEMES_CHECKLIST.md) ·
  [checklist audit](03_Checklist/Audit/THEMES_CHECKLIST_AUDIT.md) →
  [resolved checklist](03_Checklist/Resolved/THEMES_CHECKLIST_RESOLVED.md)
  *(**tick the resolved checklist** — it stands alone. The first checklist has two gates that
  cannot do their job; every new done-when in the resolved one was dry-run against `main`.)*
  *(every audit finding resolved — build from the resolved plan, it stands alone. The
  second theme's pick and name are the one open call; they gate Step 3 only.)*
  *(Midnight repainted near-black with a blue band from the top; a second dark theme, Umber;
  the Midnight flag becomes the `Appearance` so a theme is a `case` and a `static let`)*
- **Themes — the rest of the slate** — planned, not built.
  [brainstorm](01_Brainstorm/THEMES_BRAINSTORM.md) →
  [plan](02_Plan/THEMES_SLATE_PLAN.md) ·
  [audit](02_Plan/Audit/THEMES_SLATE_PLAN_AUDIT.md)
  *(builds the brainstorm's three Tier A items on top of the shipped Themes work: **Paper**,
  a warm light palette; the **widget** finally reading `Theme`; and **High Contrast**, the
  first appearance that resolves by scheme. Each step ships alone.)*
  *(audit: Steps 1–2 ready; **Step 3 needs a rewrite first** — it was written against
  pre-Step-2 code, and its auto-contrast path never reaches the widget)*
- **Sentence practice** — planned, not built.
  [resolved plan](02_Plan/Resolved/SENTENCE_PRACTICE_PLAN_RESOLVED.md)
  *(plan and audit were worked through in session and never filed — the resolved plan
  carries the audit findings in §1 and stands alone)*
- **Premium** — **removed from main 2026-12-27**, code and all; kept here as the record. Was shipped (Steps 1–6 + 8). Build and all gates green; free tier smoke-tested
  live. Purchase, refund, Ask to Buy and restore still need an Xcode Run with
  `StoreKit/OneWord.storekit`; App Store Connect setup and the sign-in plan gate release.
  [plan](02_Plan/PREMIUM_PLAN.md) ·
  [audit](02_Plan/Audit/PREMIUM_PLAN_AUDIT.md) →
  [resolved plan](02_Plan/Resolved/PREMIUM_PLAN_RESOLVED.md)
  *(Everyday English free; the other seven dictionaries unlock together with one $9.99
  non-consumable Apple in-app purchase, sold from a premium bar under the shelf. Search keeps
  locked words as a teaser. The lock's rules live in `Shared/Premium.swift` so the widget obeys
  them. Grounded in the 2026-09-21 dictionary-lineup scout run.)*
  *(every audit finding resolved — **build from the resolved plan, it stands alone**. Search rows
  hide a locked word's Hindi; the German goal hides until German unlocks. **Release is gated** on a
  separate sign-in plan: Sign in with Apple + in-app account deletion.)*
- **Dictionary 3000** — shipped. Build and all gates green.
  [plan](02_Plan/DICTIONARY_3000_PLAN.md)
  *(Idioms 3,047 · Corporate Slang 3,038 · Philosophy 3,076 · Classical English 3,193 — every
  original entry untouched, Philosophy's 138 rewritten first. Each book took a first run plus
  a top-up; Idioms needed none. Batches ran ~50 entries per theme, not the plan's ~110.)*
  *(Lessons for the next run: the merge's case-fold lowercased names until two fixes landed, and
  a name the book never writes on its own still slips through, so scan definition openings by hand.
  Never tell editors to stay inside their theme: they drop words they only guess a neighbour
  will write, and Classical's first pass lost 30% that way.)*
- **Onboarding** — planned, not built.
  [plan](02_Plan/ONBOARDING_PLAN.md) ·
  [audit](02_Plan/Audit/ONBOARDING_PLAN_AUDIT.md) →
  [resolved plan](02_Plan/Resolved/ONBOARDING_PLAN_RESOLVED.md) →
  [checklist](03_Checklist/ONBOARDING_CHECKLIST.md)
  *(**tick the checklist** — it stands alone. Five DECIDE items at the top carry the resolved plan's
  defaults; steps 1–3, the PremiumView extractions, depend on none of them and can start now.)*
  *(every audit finding resolved — **build from the resolved plan, it stands alone**. Defaults
  applied for the five operator calls sit in its review queue: Restore Purchase in card 5's nav plus
  the title-bar strip taken back, Free-safe copy on cards 2 and 4, the plain crossfade, existing
  users see it once, CLAUDE.md's gate list fixed in the PR.)*
  *(audit: no blockers, ready to build once four majors are written in — modifier order so
  cards don't stack in the ScrollView, a slide that reverses, a bounds check in `go`, and card 5
  at 1000×680 where the buy button and Restore fall below the fold; five operator questions)*
  *(five full-window first-launch cards shown before sign-in and only once: welcome with today's
  word, the widget, the shelf, your words, then Free vs Premium through a `PlanPair` extracted
  from PremiumView. Skippable on every card; one `onboardingSeen` flag; nothing in `Shared/`
  changes and no new gate. Five operator forks open — placement, existing users, copy, card-5
  height, a Hindi toggle.)*
- **iPhone** — planned, not built.
  [plan](02_Plan/IPHONE_PLAN.md) ·
  [audit](02_Plan/Audit/IPHONE_PLAN_AUDIT.md) →
  [resolved plan](02_Plan/Resolved/IPHONE_PLAN_RESOLVED.md) →
  [checklist](03_Checklist/IPHONE_CHECKLIST.md) ·
  [checklist audit](03_Checklist/Audit/IPHONE_CHECKLIST_AUDIT.md) →
  [resolved checklist](03_Checklist/Resolved/IPHONE_CHECKLIST_RESOLVED.md)
  *(**tick the resolved checklist** — it stands alone. Every audit finding is applied; the audit's three
  questions took the recommended default and sit in its resolution log for review: iPad as a fifth
  DECIDE item, code-changing DECIDEs settled before their step, a Program-done pointer after L5.)*
  *(checklist audit: **fix gaps first** — every plan step is covered; the defects are two done-whens
  that can't be ticked honestly, a circular 1.4b/1.4f and 1.5f/1.2e observing the iOS build before it
  compiles. Line edits, not a rebuild.)*
  *(the checklist covers Leaf 1 only, steps 1.0–1.10 plus ten iOS-rigor gates; the four DECIDE items
  at its top carry the resolved plan's defaults and block nothing. Leaves 2–5 each get their own
  `/plan` once Leaf 1 is green.)*
  *(every audit finding resolved — **build Leaf 1 from the resolved plan, it stands alone**. Four
  defaults wait in its review queue: iPhone tabs keyed on device idiom, `.ambient` audio for
  everything, Designed-for-iPad off, platform-neutral copy for eight "Mac" strings.)*
  *(audit: **fix blockers first** — two missed compile errors, `SavedWords.swift`'s `canImport(CoreServices)`
  branch and `RootView`'s non-optional `List(selection:)`, plus an iOS audio-session line and a fuller
  privacy manifest; all one-line fixes inside Leaf 1.)*
  *(the same two targets build for iOS 17+; a `TabView` shell on compact widths, the Mac's
  split view on iPad; capture and lock-screen widgets deferred. A spine with five leaves —
  Leaf 1, the iOS build compiling, is fully grounded; L2–L5 each get their own `/plan` run.)*
- **Website** — built 2026-09-27 from the resolved checklist; live at `https://one-word-a2f3a.web.app` (uncommitted on `main`). Open: the two hero screenshots (2d), the in-app click-through (5b, 5c), App Store Connect and the consent screen (6a–6d), the badge's Apple ID (2b), the second deploy (4d).
  [plan](02_Plan/WEBSITE_PLAN.md) ·
  [audit](02_Plan/Audit/WEBSITE_PLAN_AUDIT.md) →
  [resolved plan](02_Plan/Resolved/WEBSITE_PLAN_RESOLVED.md) →
  [checklist](03_Checklist/WEBSITE_CHECKLIST.md) ·
  [checklist audit](03_Checklist/Audit/WEBSITE_CHECKLIST_AUDIT.md) →
  [resolved checklist](03_Checklist/Resolved/WEBSITE_CHECKLIST_RESOLVED.md)
  *(**tick the resolved checklist** — it stands alone. It deploys twice on purpose: privacy and
  support first, the landing page after, so the App Store record never waits on design.)*
  *(three static pages, landing + privacy + support, on Firebase Hosting in the app's own
  project; no framework, no JS, no webfonts. Privacy and support are the App Store record's
  required URLs, so they ship first. Forks: domain, copy, whether German is on the shelf.)*
  *(every audit finding resolved — **build from the resolved plan, it stands alone**. Operator
  calls: WebP covers, the in-app privacy link lands in this PR, "$9.99, once" with a US note.
  The audit's blocker was the privacy draft missing the Google profile-photo fetch.)*
- **Paywall** — **removed from main 2026-12-27**, code and all; kept here as the record. Was built on `release/1.1.0`, not committed. Both builds and all seven gates green; the
  by-eye and purchase checks in the resolved checklist are still open (they need an Xcode Run with
  `StoreKit/OneWord.storekit`). True perk copy, App Store Connect and a sandbox pass gate release.
  [plan](02_Plan/PAYWALL_PLAN.md) ·
  [audit](02_Plan/Audit/PAYWALL_PLAN_AUDIT.md) →
  [resolved plan](02_Plan/Resolved/PAYWALL_PLAN_RESOLVED.md) →
  [checklist](03_Checklist/PAYWALL_CHECKLIST.md) ·
  [checklist audit](03_Checklist/Audit/PAYWALL_CHECKLIST_AUDIT.md) →
  [resolved checklist](03_Checklist/Resolved/PAYWALL_CHECKLIST_RESOLVED.md)
  *(**tick the resolved checklist** — it stands alone. `PaywallView` sells Monthly $14.99 / Yearly $149.99 in one card
  with a corner toggle, Lifetime $169.99; no sign-in; nothing gated. Mac: its own window; iPhone: an
  expandable sheet. Owners get a gold Premium card with mock perks; confetti, "Welcome to the
  Premium Club" and a haptic on purchase or a Restore that unlocks.)*
- **Cat UI** — planned, not built. Cat becomes the default look (light and dark pages);
  Midnight stays as the cat-free alternative; System/Light/Dark/Umber fold into Cat.
  [theme brief](01_Brainstorm/CAT_THEME_BRIEF.md) →
  [plan](02_Plan/CAT_UI_PLAN.md)
  *(design source: the "Pencil Cat Mascot" Claude Design canvas, used as inspiration, not
  spec. Forks F1–F9 carry recommended defaults; streaks, stickers, notes, What's New and
  the thank-you sheet are deferred to §14.)*
- **Cats & Dogs dictionary** (`pets`) — built on `release/1.0`. Build and all gates green.
  [strategy](01_Brainstorm/PETS_DICTIONARY_STRATEGY.md) →
  [resolved plan](02_Plan/Resolved/PETS_DICTIONARY_PLAN_RESOLVED.md)
  *(Sound-first: 33 cat and dog vocalisations, each playing a real CC0 recording from
  `OneWord/Sounds/` ([sources](06_Misc/PETS_SOUND_CANDIDATES.md); body language and terms were cut). App-only:
  not in the widget, whose Follow App Settings falls back to Everyday English. **Release is
  gated** on the painted cover: it borrows the Idioms art until `Dictionary_of_CatsAndDogs` lands.)*
- **Sanskrit dictionary** (`sanskrit`) — built on `feat/icloud-and-subscription-wall` (`de23af4`).
  Build and all gates green; the by-hand checks (shelf, today's word, search, widget) are still open.
  [strategy](01_Brainstorm/SANSKRIT_DICTIONARY_STRATEGY.md) →
  [resolved plan](02_Plan/Resolved/SANSKRIT_DICTIONARY_PLAN_RESOLVED.md)
  *(The language under your Hindi: 216 curated entries with Devanagari headwords, the `hindi`
  line naming what each word became, English definitions. Free, on the shelf and in the widget.
  Borrows the Idioms art until `Dictionary_of_Sanskrit` lands.)*
- **Picture Book** (`pictures`) — built on `feat/icloud-and-subscription-wall`.
  Builds and all gates green; the by-hand checks are still open.
  [image sources](06_Misc/PICTURES_IMAGE_SOURCES.md)
  *(Picture-first: 243 everyday nouns, each with a CC0 / public-domain photo from
  `OneWord/Pictures/` above the headword, via the entry's `image` field. App-only: not in the
  widget, whose Follow App Settings falls back to Everyday English. Borrows the Everyday
  English art until `Dictionary_of_PictureBook` lands.)*
- **Traction** — report, nothing decided.
  [brainstorm](01_Brainstorm/TRACTION_BRAINSTORM.md)
  *(where users leak today, sixteen candidate features, a top five, and one pick: a five-question
  Daily Round, the same for everyone, with a spoiler-free result to share.)*
- **Home and Profile UI** — report; its first seven (H1, H2, H3, H6, T1, C1, P1) are built, the rest undecided.
  [PDF](06_Misc/HOME_PROFILE_UI_REPORT.pdf) · [animated](06_Misc/HOME_PROFILE_UI_REPORT.html)
  *(24 improvements to Home, Profile, type and spacing, each scored by ROI = reach × impact ÷ effort;
  keeps the current faces and rules out a rounded one.)*
