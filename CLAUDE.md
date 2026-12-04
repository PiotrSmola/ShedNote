# ShedNote — rules for contributors and agents

These rules apply to every change, whether written by a person or an agent. The product scope and data model
live in [docs/PLAN.md](docs/PLAN.md); read it before working on a feature. If a change conflicts with the plan,
stop and ask instead of silently diverging.

## Scope

- Only build what `docs/PLAN.md` puts in v1. Anything from "Out of scope for v1" needs an explicit decision.
- No paid services, SDKs or APIs. No network calls at runtime. No analytics, ads or crash reporting.
- No extra Android permissions beyond what the plan requires (notifications and boot-completed for reminders
  only; no contacts, no storage, no internet).

## Code

- Feature-first layout with layers inside each feature:

  | Layer | Path | Holds | May depend on |
  |---|---|---|---|
  | domain | `features/<f>/domain/` | plain models and drafts, pure rules | `core` |
  | data | `features/<f>/data/` | repositories over drift; the only place with queries | domain, `core` |
  | application | `features/<f>/application/` | Riverpod providers and use-case classes (editors) | data, domain, `core` |
  | ui | `features/<f>/ui/` | screens and widgets | application, domain, `core` |

  `lib/src/core/` holds infrastructure shared by all features (database, storage, photos, search, theme,
  l10n, generic widgets) and never imports from `features/`. `lib/src/app/` composes features (root widget,
  navigation shell). A feature may use another feature's `domain` models, `application` providers and `ui`
  widgets/routes, never its `data` layer. Dependencies between features are one-directional
  (`loans → items`, `search → items, loans, upkeep, circuits`, `home → items, loans, upkeep, backup`,
  `reminders → loans, upkeep, settings`, `settings → backup`); when a feature must show something from a feature
  that depends on it, it exposes an extension point provider (e.g. `itemDetailSectionsProvider`) that
  `lib/src/app/feature_overrides.dart` fills in.
- Widgets never touch `AppDatabase` or the file system; they go through providers. Use cases that span the
  database and files (photos, backup) live in `application/`.
- Material comes from `package:material_ui/material_ui.dart` (the framework's `flutter/material.dart` is
  deprecated in this Flutter version). Localisation delegates come from `ShedNoteApp.localizationsDelegates`.
- Screens expose a `static Route<…> route(...)` factory; navigation uses `Navigator` with these routes.
- **Comments: exactly one header comment block at the top of each hand-written Dart file** explaining what the
  file is for. No other comments (no inline, no TODOs, no doc comments on members). Generated files
  (`*.g.dart`, `lib/l10n/gen/`) are exempt.
- All user-visible text goes through `AppLocalizations` with keys present in **both** `app_en.arb` and
  `app_pl.arb`. No hard-coded UI strings, including semantics labels, snackbars and share messages.
- Colours, text styles, spacing and radii come from `lib/src/core/theme/`. No raw `Color(0x…)` or ad-hoc
  `TextStyle` in feature code.
- State through Riverpod providers; widgets do not talk to the database directly.
- Every write that touches a searchable column also writes `search_text` using `foldForSearch`.
- Photo paths in the database are relative to the app documents directory; never store absolute paths.
- Circuit marker coordinates are normalised to the image (0–1), never to the screen.
- Database changes: bump `schemaVersion`, add an explicit migration step and a migration test.
- Prefer small widgets and pure functions that can be unit-tested.

## Quality gate (must pass before every commit)

```bash
dart run build_runner build
dart format lib test
flutter analyze
flutter test
```

- While working, run only the tests of the changed code and of the code that depends on it
  (e.g. `flutter test test/features/items test/core/database_constraints_test.dart`); the full suite runs in
  CI on every PR. Reviews likewise cover the changed files and their direct dependents, not the whole repo.
- New logic needs unit tests; new screens need at least one widget test.
- `flutter analyze` must report zero issues; code is formatted with the project's `page_width: 110`.
- Tests use `test/helpers/test_app.dart` (in-memory database, temporary storage, fake photo picker).
- Inside `testWidgets` never perform real async I/O (files, `createTemp`, platform channels) outside
  `tester.runAsync`; it never completes under fake async and the test hangs.
- Assertions on futures that throw use `await expectLater(...)`, never a bare `expect(...)`.
- Go back in widget tests with `tester.tap(find.byType(BackButton))`; `tester.pageBack()` looks for the
  framework's deprecated Material types and fails. Run tests with `--timeout 60s` so a failing widget test
  cannot hang the run.
- Visual check: `SCREENSHOTS=1 flutter test test/screenshots` clicks through the main scenarios and writes
  phone-sized PNGs (PL/EN, 200% text) to `build/screenshots/`; look at them after UI changes.
- Run long commands with a timeout (≤ 5 min) and check background jobs before they exceed 5 minutes.

## Git

- Conventional Commits in English: `feat:`, `fix:`, `docs:`, `chore:`, `test:`, `refactor:`, `ci:`.
- Author: `Piotr Smoła <piotrsmola2002@gmail.com>`.
- **No AI attribution anywhere**: no `Co-Authored-By` trailers, no mentions of AI tools or assistants in
  commits, branch names, PR titles/descriptions, code, docs or release notes.
- Branches: `feat/…`, `fix/…`, `docs/…`, `chore/…`, `ci/…`, one stage or topic per branch.
- Flow: branch → commits → PR → review against this file → merge into `main`.
- Never commit secrets: keystores, `key.properties`, `.env`, signing passwords.

## Language

- Code, identifiers, commits, docs and README: English.
- UI: Polish and English via ARB files.

## Review checklist

Reviewers (people or the `rules-reviewer` agent in `.claude/agents/`) check every PR against:

1. Scope matches `docs/PLAN.md`.
2. Only one header comment per hand-written Dart file.
3. No hard-coded UI strings; PL and EN ARB keys in sync.
4. Theme tokens only; no raw colours or styles in features.
5. `search_text` maintained on writes; relative photo paths; image-normalised marker coordinates.
6. Schema changes have migrations and tests.
7. Quality gate passes.
8. Commit messages follow Conventional Commits; no AI attribution; no secrets.
