# ShedNote — v1 plan

ShedNote is a pocket notebook for the house, garage and garden. It answers three everyday questions:
*Where did I put it? Who did I lend it to? Which breaker feeds this device?* One search box covers all three.
Typing "jigsaw" shows "With Mark · usually on the garage shelf". Typing "pump" opens the switchboard photo
with the circuit highlighted.

v1 is a **free, offline Android app** distributed as a signed APK on GitHub Releases, in Polish and English.
One person, one phone, data stored only on the device.

## 1. Navigation and features

Bottom navigation with four tabs (icon + label). The app opens on **Start**. A search icon in every tab's
app bar opens the same global search. Settings are behind a gear icon.

| Tab PL / EN | What the user sees | What the user can do |
|---|---|---|
| **Start / Home** | A light overview: counts (items, lent out, borrowed, switchboards), loans that need attention (overdue or due within 7 days), recently added items, quick actions. First run shows a short welcome explaining the three areas. | Jump to any entry or tab, start the most common actions in one tap. |
| **Rzeczy / Items** | Alphabetical list of own items: name, thumbnail or icon, current location ("Garage · second drawer" or "With Mark"). | Add, open details, edit, change place, lend, mark returned, see loan history, delete. |
| **Pożyczki / Loans** | Two segments: **Lent out** and **Borrowed**. Active entries first, finished ones in history. | Record a loan in both directions, optional due date, share a reminder, mark returned. |
| **Obwody / Circuits** | List of switchboards ("House", "Garage"). A board shows its photo with numbered markers and the matching circuit list. | Add a board, describe circuits, place/move markers, find a circuit by room or device. |

**Items.** Name and home place are required; photo, note and an **icon** are optional. The icon (about 40
symbols: hand tools, power tools, garden, ladders, bikes, camping, kitchen, cleaning, electrical, plumbing,
paint, cars, sports, toys, boxes…) is shown when there is no photo, so the list is easy to scan. The place field suggests
previously used places but accepts new text. Details show current status, home place, photo, note and loan
history. Primary action depends on status: **Lend** or **Mark as returned**.

**Loans.** Lending an own item: pick it from the list (or create it inline), type the person's name, date
defaults to today. Borrowing *from someone*: type the item name and the owner; it goes to "Borrowed" and does
not enter the item inventory. **Remind** on a lent-out loan opens the system share sheet with a ready message
in the UI language. Due date is shown in the list; past it, the entry shows "Overdue". No push notifications in
v1 (no extra permissions).

**Circuits.** Add a board name and a photo. Tap on the photo to place a marker, name the circuit
("Garden sockets") and optionally what it feeds ("pump, greenhouse lights"). Tapping a row highlights its
marker; tapping a marker selects its row. The photo is zoomable. Replacing the photo keeps all circuits but
clears marker positions; unplaced circuits are labelled "Not placed" until positioned again.

**Search.** One field searches item names, places, notes, people, borrowed item names, board names and
circuit names/descriptions. Results grouped as Items / Loans / Circuits. Case- and diacritic-insensitive
(`garaz` finds "Garaż", `lopata` finds "Łopata"). A result opens the item, the loan or the board with the
circuit highlighted.

**First run and settings.** Empty lists show one sentence and a button ("Add your first item"). Settings:
language (**System / Polski / English**), theme (**System / Light / Dark**), backup (export / import), version, and a note that data lives only on
this phone. Demo data exists only behind a debug-only seed for screenshots; a fresh install starts empty.

## 2. Design and languages

The character comes from typography, layout and the user's own photos: a tidy list in a workshop notebook.
Warm flat background, thin dividers, brick colour for the primary action and selection. The signature element
is numbered markers on a real switchboard photo.

| Element | Decision |
|---|---|
| Colours | Paper `#F7F4EC`, graphite `#252720`, brick `#963F2C` (≈6.3:1 on paper), rule lines `#D8D3C7`, green `#365C43` (≈6.9:1) for returned/OK states. A dark variant (warm charcoal paper, lighter brick and green) follows the system setting or the choice in Settings; feature code uses only `ColorScheme` and theme extensions, never raw colours. |
| Typography | **Barlow Semi Condensed SemiBold** for headings, **Source Sans 3** for body. Bundled as assets (OFL, licences registered in `LicenseRegistry`). Headings 28–32 sp, item names 18 sp, secondary 16 sp. |
| Lists | 16 dp margins, 48 dp thumbnails, name on line one, place/person on line two, neutral icon when no photo. |
| Actions | One labelled primary action per screen. Edit/delete in the details menu. Delete asks for confirmation naming the entry. |
| Accessibility | Touch targets ≥ 48 dp, system text scaling up to 200% without clipping (rows wrap instead of truncating), semantics labels for icons and markers, status always has a text label, every marker has a list counterpart, contrast ≥ 4.5:1 in both themes. |
| Screen edges | Edge-to-edge: content respects system insets (status bar, gesture/nav bar, display cutouts) through `Scaffold`/`SafeArea`; nothing interactive sits closer than 16 dp to a side edge, so rounded screen corners never cut content. |
| App icon | Outline of an open notebook with a brick bookmark. |

**ShedNote** is the name in both languages. First launch follows the system locale (Polish → `pl`, otherwise
`en`). Language changes apply immediately, including dates, errors, semantics and reminder messages.
User-entered names keep their original spelling.

## 3. Stack

| Area | Choice |
|---|---|
| App | Flutter stable, Dart, Material 3 with a custom ShedNote theme. `Navigator` + `IndexedStack` for tabs; a small app-level router for "open X from search". |
| State | `flutter_riverpod` (no code generation). Providers expose drift streams. |
| Data | SQLite via `drift` + `drift_flutter`, generated with `drift_dev` / `build_runner`. Versioned schema with explicit migrations. |
| Photos & sharing | `image_picker` (max 1600 px, quality 80), `path_provider`, `share_plus`. Photos copied into the app documents dir; DB stores relative paths. |
| Backup | `archive` for a ZIP (database + photos + manifest), shared via `share_plus`, imported via `file_picker`. |
| i18n & prefs | `flutter_localizations`, `intl`, `gen_l10n` with ARB files (PL/EN); `shared_preferences` for the language choice. |
| Quality & release | `flutter_lints`, `flutter_test`, `integration_test`; GitHub Actions builds the signed APK (keystore in repository secrets). |

Code is organised by feature: `items`, `loans`, `circuits`, `search`, `settings`, `backup`; shared code in
`core` (database, photos, theme, search normalisation, l10n helpers).

## 4. Data model

- **items** — `id, name, home_place, note, photo_path, search_text, created_at, updated_at`.
- **loans** — `id, direction (lentOut | borrowed), item_id (nullable, FK → items ON DELETE SET NULL),
  item_name (snapshot / free text), person, lent_at, due_at, returned_at, note, search_text`.
  - `CHECK`: a lent-out loan has an `item_id` when created; a borrowed loan has no `item_id`.
  - Partial unique index: one active loan per item —
    `CREATE UNIQUE INDEX loans_one_active_per_item ON loans(item_id) WHERE returned_at IS NULL`.
  - An item with an active loan cannot be deleted. Deleting an item keeps closed loans (item name snapshot).
- **boards** — `id, name, photo_path, photo_width, photo_height, search_text, created_at`.
- **circuits** — `id, board_id (FK, cascade), number, name, feeds, x, y (nullable, 0–1), search_text`.
  - `x, y` are normalised to the **image itself** (after EXIF orientation), never to the screen.
    Screen position is derived from the `InteractiveViewer` transform.
- **search_text** columns are filled on every write with `foldForSearch(...)` (lowercase + Polish letter
  folding incl. `ł → l`), and search uses `LIKE '%query%'` on folded text.

## 5. Photos

- Picking: camera or gallery via `image_picker`; cancel keeps the form intact.
- Copy into `<documents>/photos/<uuid>.jpg`; on copy failure the user can retry.
- A new photo replaces the old one only after the record is saved; the old file is deleted afterwards.
- Orphaned files are cleaned on startup (files not referenced by any row).

## 6. Backup (v1, not later)

- **Export**: ZIP with `shednote.sqlite`, `photos/`, `manifest.json` (app version, schema version, date),
  shared through the system share sheet.
- **Import**: pick a ZIP, validate the manifest and schema version, confirm "this replaces current data",
  replace DB and photos, reopen the database.
- Android Auto Backup is disabled explicitly (`allowBackup=false`) so expectations are clear: the export is
  the backup.

## 7. Build order and acceptance criteria

| Stage | Done when |
|---|---|
| **1. Items end-to-end** | Theme, navigation, PL/EN, database work. Add a jigsaw with a photo, restart, find it on its shelf. |
| **2. Loans and search** | Lend the jigsaw to Mark, find it by "mark", share a reminder, mark returned. A ladder borrowed from a neighbour shows in "Borrowed". Double lending is blocked by the DB. `lopata` finds "Łopata". |
| **3. Switchboards** | Add a photo, place a circuit, find it with "pump". The marker stays put when zooming and on portrait/landscape photos. |
| **4. Polish: Home, themes, icons** | Start tab with summary and attention list; System/Light/Dark theme; item icons (schema v2 with migration test); 200% text and dark screenshots look right. |
| **5. Backup and beta release** | Export → wipe → import restores everything. App icon. CI builds a release APK on a tag and attaches it to a GitHub pre-release (beta). README (EN) with install steps, PL/EN screenshots. |

## 8. Pre-release checks

- Full scenario in airplane mode; data survives restart.
- Double lending blocked; deleting an item with an active loan blocked.
- Diacritic-insensitive search (`garaz`, `lopata`, `zarowka`).
- PL/EN switch with an item open.
- Photo picking cancelled; copy failure path.
- Small screen and 200% text scale; markers on portrait and landscape photos.

## 9. Performance and security

- No `INTERNET` permission in release builds; no network code at all. `allowBackup=false`.
- Release APK built with R8 code shrinking and resource shrinking; split per ABI is not needed for a beta.
- Lists are lazy (`ListView.builder`/`separated`); thumbnails decode at display size (`cacheWidth`);
  photos are downscaled on import (max 1600 px, JPEG 80).
- Queries filter on indexed columns; search is limited to 50 rows per group and ordered before the limit.
- Backup import is untrusted input: reject entries with absolute paths or `..` (zip-slip), accept only the
  expected files (`shednote.sqlite`, `manifest.json`, `photos/<name>.<jpg|jpeg|png|webp>`), cap total size,
  validate the manifest and schema version, restore into a staging directory and swap only after the
  database opens; the old data stays until then.
- Photos are referenced only by relative paths inside app storage; nothing outside app storage is read
  except files the user explicitly picks.

## 10. Out of scope for v1

Considered for later: QR labels on boxes, warranty/purchase fields, due-date notifications.


Multiple users or devices, sync, cloud, notifications, contacts access, tags or nested categories,
quantities, iOS build.

## 11. Progress

Kept up to date while working, so the remaining work is always written down.

- [x] Stage 1: items, settings, CI (merged)
- [x] Stage 2: loans, search, review fixes (PR #3)
- [ ] Stage 3: circuits — boards list, board form, board screen with zoomable photo and markers,
  placement mode, circuit form, circuits in search, tests (done), review, PR, merge
- [ ] Stage 4 extras: place filter chips on Items; edit a loan (person, dates, note); backup reminder and
  quick actions on Start
- [ ] Stage 4: theme mode setting (System/Light/Dark) and dark palette; Start tab; item icons (schema v2,
  migration + test, icon picker, list/detail show icon); 200% text check; insets/cutout check; screenshots
  in light and dark
- [ ] Stage 5: backup export/import with safe ZIP handling; app icon; R8 release build; release workflow
  on tag `v*` publishing a pre-release with the APK; README with screenshots; tag `v0.9.0-beta.1`
- [ ] Wrap-up: remove worktrees, stop Gradle daemons, unsubscribe from PRs, final summary for the user
