# ShedNote — v1 plan

ShedNote is a pocket notebook for the house, garage and garden. It answers three everyday questions:
*Where did I put it? Who did I lend it to? Which breaker feeds this device?* One search box covers all three.
Typing "jigsaw" shows "With Mark · usually on the garage shelf". Typing "pump" opens the switchboard photo
with the circuit highlighted.

v1 is a **free, offline Android app** distributed as a signed APK on GitHub Releases, in Polish and English.
One person, one phone, data stored only on the device.

## 1. Navigation and features

Bottom navigation with five tabs (icon + label). The app opens on **Start**. A search icon in every tab's
app bar opens the same global search. Settings are behind a gear icon.

| Tab PL / EN | What the user sees | What the user can do |
|---|---|---|
| **Start / Home** | A light overview: today's date, counts (items, lent out, borrowed, upkeep due within 30 days), loans and upkeep that need attention (overdue or due within 7 days), recently added items, quick actions, pro tips. First run shows a short welcome explaining the four areas. | Jump to any entry or tab, start the most common actions in one tap. |
| **Rzeczy / Items** | Alphabetical list of own items: name, thumbnail or icon, current location ("Garage · second drawer" or "With Mark"). | Add, open details, edit, change place, lend, mark returned, see loan history, delete. |
| **Pożyczki / Loans** | Two segments: **Lent out** and **Borrowed**. Active entries first, finished ones in history. | Record a loan in both directions, optional due date, share a reminder, mark returned. |
| **Obwody / Circuits** | List of switchboards ("House", "Garage"). A board shows its photo with numbered markers and the matching circuit list. | Add a board, describe circuits, place/move markers, find a circuit by room or device. |
| **Przeglądy / Upkeep** | Recurring inspections and services: car inspection and insurance, gas boiler service, chimney sweep, fire extinguisher, water filter… sorted by the next due date, overdue first. | Add a schedule from a template or from scratch, mark it done (the next date moves by the interval), see the history, get notifications 7 days and 1 day before. |

**Items.** Name and home place are required; photo, note and an **icon** are optional. The icon (about 40
symbols: hand tools, power tools, garden, ladders, bikes, camping, kitchen, cleaning, electrical, plumbing,
paint, cars, sports, toys, boxes…) is shown when there is no photo, so the list is easy to scan. The place field suggests
previously used places but accepts new text. Details show current status, home place, photo, note and loan
history. Primary action depends on status: **Lend** or **Mark as returned**.

**Loans.** Lending an own item: pick it from the list (or create it inline), type the person's name, date
defaults to today. Borrowing *from someone*: type the item name and the owner; it goes to "Borrowed" and does
not enter the item inventory. **Remind** on a lent-out loan opens the system share sheet with a ready message
in the UI language. Due date is shown in the list; past it, the entry shows "Overdue". Loans with a due date get the same
local reminders as upkeep (see below).

**Upkeep.** A schedule has a name, a kind (template, which also picks the icon), an optional place/object ("Kocioł w kotłowni", "Skoda
Fabia"), an interval in months (or a single date with no repeat), the date it was last done, and a note.
The next due date is the last date plus the interval; "Mark as done" records today (or a chosen date) in the
history and moves the next date. Templates prefill common Polish household duties (car inspection 12 months,
OC insurance 12, gas boiler service 12, chimney sweep inspection 12 — required by law at least once a year,
fire extinguisher 12, smoke/CO detector battery 12, water filter 6, air-conditioning service 12, gutter
cleaning 12). Notifications at 09:00 local time 7 days before and 1 day before the due date; they can be
switched off in Settings. Loans with a due date get the same two reminders. Upkeep schedules are also found by
the global search (name, place/object, note).

**Circuits.** Add a board name and a photo. Tap on the photo to place a marker, name the circuit
("Garden sockets"), optionally the room or part of the house it covers ("Whole kitchen", "First floor",
"Garage and workshop" — suggested from earlier entries) and what it feeds ("pump, greenhouse lights"). Tapping a row highlights its
marker; tapping a marker selects its row. The photo is zoomable. Replacing the photo keeps all circuits but
clears marker positions; unplaced circuits are labelled "Not placed" until positioned again.

**Search.** One field searches item names, places, notes, people, borrowed item names, upkeep schedules, board names
and circuit names/descriptions. Results grouped as Items / Loans / Upkeep / Circuits. Case- and diacritic-insensitive
(`garaz` finds "Garaż", `lopata` finds "Łopata"). A result opens the item, the loan or the board with the
circuit highlighted.

**Photos.** Every photo (items, switchboards) can come from the camera app or the gallery. After picking,
an in-app crop and rotate step opens (uCrop activity via `image_cropper`), so a switchboard can be framed
before markers are placed; an existing photo can be re-cropped from the form. Cropping a switchboard photo
clears marker positions like any other photo change.

**Paper and sharing.** A loan can be shared as a "loan slip" PNG with a QR code containing the same text
(item, person, dates), readable by any phone camera without the app. A switchboard can be exported as an A4
PDF (photo with markers + table: number, name, area, what it powers) or PNG, printed through the Android
print dialog or shared. The item inventory can be exported as a PDF grouped by place. PDFs embed the app
fonts so Polish letters print correctly.

**Home.** Start shows the current date at the very top ("Środa, 3 grudnia 2026"), four count tiles (items, lent out, borrowed, upcoming upkeep) that open
their tab, a "Needs attention" list (overdue or due within 7 days: loans and upkeep), quick actions (add
item, lend, note a borrowed item, add upkeep), recently added items, and a backup reminder ("Last backup:
never / 40 days ago") when the last export is older than 30 days, and a "Pro tips" section: 5 tips for the house, garden and DIY
drawn at random from 50 (PL/EN, in the ARB files) on every app start. Items can be filtered by place with chips;
a loan can be edited (person, dates, note; the item name for borrowed loans).

**First run and settings.** Empty lists show one sentence and a button ("Add your first item"). Settings:
language (**System / Polski / English**), theme (**System / Light / Dark**) with a **Festive** switch
(a Christmas variant of the palette with hand-drawn vector decorations: a spruce sprig with baubles on the
Start header and a light garland line; detailed but cheap to draw, no animation loops), reminders on/off,
backup (export / import), version, and a note that data lives only on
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
| Orientation and large screens | Portrait and landscape. Window sizes: compact < 600 dp (bottom bar), from 600 dp a `NavigationRail` (labels beside the icons from 1200 dp); when the content area is at least 720 dp wide, items, loans and upkeep show the list and the selected entry side by side, and Start uses two columns from 840 dp. Switchboards keep the full width for the photo. Forms, details, settings and search are capped at a readable 720 dp width and keep clear of display cutouts and the gesture area. Foldables and dual-screen devices (Galaxy Z Fold, Surface Duo): a vertical hinge or fold from `MediaQuery.displayFeatures` splits the two panes exactly at the hinge, so no content sits on it. Layouts depend only on the window size and aspect ratio in dp, not on the device model, so small phones, large phones, landscape, unfolded foldables and tablets each get the fitting layout (the app itself is Android-only). |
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
| Photos & sharing | `image_picker` (max 1600 px, quality 80), `image_cropper` (crop/rotate), `path_provider`, `share_plus`. Photos copied into the app documents dir; DB stores relative paths. |
| Paper | `pdf` (A4/A6 sheets with embedded app fonts, QR code via its barcode widget) + `printing` (Android print dialog, PDF pages rendered to PNG); files shared through `share_plus`. |
| Reminders | `flutter_local_notifications` + `timezone` + `flutter_timezone`; inexact scheduling (no exact-alarm permission), rescheduled on app start and after every change. |
| Backup | `archive` for a ZIP (database + photos + manifest), shared via `share_plus`, imported via `file_picker`. |
| i18n & prefs | `flutter_localizations`, `intl`, `gen_l10n` with ARB files (PL/EN); `shared_preferences` for the language choice. |
| Quality & release | `flutter_lints`, `flutter_test`, `integration_test`; GitHub Actions builds the signed APK (keystore in repository secrets). |

Code is organised by feature: `home`, `items`, `loans`, `upkeep`, `reminders`, `circuits`, `search`, `settings`,
`backup`; shared code in `core` (database, photos, notifications, theme, search normalisation, l10n helpers).

## 4. Data model

- **items** — `id, name, home_place, note, photo_path, search_text, created_at, updated_at`.
- **loans** — `id, direction (lentOut | borrowed), item_id (nullable, FK → items ON DELETE SET NULL),
  item_name (snapshot / free text), person, lent_at, due_at, returned_at, note, search_text`.
  - `CHECK`: a lent-out loan has an `item_id` when created; a borrowed loan has no `item_id`.
  - Partial unique index: one active loan per item —
    `CREATE UNIQUE INDEX loans_one_active_per_item ON loans(item_id) WHERE returned_at IS NULL`.
  - An item with an active loan cannot be deleted. Deleting an item keeps closed loans (item name snapshot).
- **boards** — `id, name, photo_path, photo_width, photo_height, search_text, created_at`.
- **circuits** — `id, board_id (FK, cascade), number, name, area, feeds, x, y (nullable, 0–1), search_text`.
- **items** gains `icon` (nullable symbol key) and **circuits** gains `area` in schema v2.
- **upkeep_tasks** (v3) — `id, name, kind (template key, default 'other'), subject, interval_months
  (nullable = one-off, CHECK > 0), next_due_at (nullable = finished one-off), note, search_text, created_at`; **upkeep_log** (v3) — `id, task_id (FK, cascade), done_at, note`.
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

- **Export**: ZIP named `shednote-backup-YYYY-MM-DD.zip` with a consistent copy of the database
  (`VACUUM INTO`, so writes in progress cannot tear it), the photos under `photos/` and `manifest.json`
  (app name, format, app version, schema version, date), shared through the system share sheet. The date of
  the last shared export is remembered for Settings and the Start reminder.
- **Import**: pick a ZIP (refused over 1 GB; the picker's cached copy is removed), check every entry and the
  manifest, show the backup date and confirm "this replaces current data". Then extract into a staging
  folder, open and migrate the staged database, run an integrity check, add the photos and replace every
  table in one transaction (columns matched by name). A rejected or failing import leaves the current data as it was
  and says why (not a backup, unexpected files, too large, newer version, damaged).
- Android Auto Backup is disabled explicitly (`allowBackup=false`) so expectations are clear: the export is
  the backup. `file_picker` adds no permissions (system document picker).

## 7. Build order and acceptance criteria

| Stage | Done when |
|---|---|
| **1. Items end-to-end** | Theme, navigation, PL/EN, database work. Add a jigsaw with a photo, restart, find it on its shelf. |
| **2. Loans and search** | Lend the jigsaw to Mark, find it by "mark", share a reminder, mark returned. A ladder borrowed from a neighbour shows in "Borrowed". Double lending is blocked by the DB. `lopata` finds "Łopata". |
| **3. Switchboards** | Add a photo, place a circuit, find it with "pump". The marker stays put when zooming and on portrait/landscape photos. |
| **4. Polish** | Start tab; System/Light/Dark + Festive theme; item icons and circuit areas (schema v2 with migration test); photo crop; place filter; loan edit; 200% text, dark and festive screenshots look right. |
| **5. Upkeep and reminders** | Add "Chimney sweep" from a template, mark it done, next date moves a year; notifications are scheduled 7 days and 1 day before (verified with a fake scheduler in tests and on a phone). |
| **6. Paper and sharing** | Share a loan slip with a scannable QR; print a switchboard sheet and an inventory PDF with Polish letters. |
| **7. Backup and beta release** | Export → wipe → import restores everything. App icon. CI builds a release APK on a tag and attaches it to a GitHub pre-release (beta). README (EN) with install steps, PL/EN screenshots. |

## 8. Pre-release checks

- Full scenario in airplane mode; data survives restart.
- Double lending blocked; deleting an item with an active loan blocked.
- Diacritic-insensitive search (`garaz`, `lopata`, `zarowka`).
- PL/EN switch with an item open.
- Photo picking cancelled; copy failure path.
- Small screen and 200% text scale; markers on portrait and landscape photos.

## 9. Performance and security

- No `INTERNET` permission in release builds; no network code at all. `allowBackup=false`.
- Permissions: `POST_NOTIFICATIONS` (asked when the first reminder is created, Android 13+) and
  `RECEIVE_BOOT_COMPLETED` (to restore scheduled reminders); nothing else.
- Decorations are vector (`CustomPainter`/paths), drawn once and cached by a `RepaintBoundary`; no
  animations running in the background, no large bitmaps.
- Release APK built with R8 code shrinking and resource shrinking; split per ABI is not needed for a beta.
- Lists are lazy (`ListView.builder`/`separated`); thumbnails decode at display size (`cacheWidth`);
  photos are downscaled on import (max 1600 px, JPEG 80).
- Queries filter on indexed columns; search is limited to 50 rows per group and ordered before the limit.
- Backup import is untrusted input: reject entries with absolute paths or `..` (zip-slip), accept only the
  expected files (`shednote.sqlite`, `manifest.json`, `photos/<name>.<jpg|jpeg|png|webp|heic|heif|gif>`), cap
  sizes (declared and actual), validate the manifest and schema version, extract into a staging directory
  off the UI isolate, check and migrate the staged database, keep only photo paths that name a restored
  photo, and replace the tables in one transaction; the old data stays until the commit. Photos are added
  beside the current ones (unique names) and unreferenced files are removed after the commit or on the next
  start, so a crash never loses data.
- Photos are referenced only by relative paths inside app storage; nothing outside app storage is read
  except files the user explicitly picks.

## 10. Out of scope for v1

Considered for later: scanning QR labels on boxes, warranty/purchase fields.

Multiple users or devices, sync, cloud, contacts access, tags or nested categories, quantities, iOS build.

## 11. Progress

Kept up to date while working, so the remaining work is always written down.

- [x] Stage 1: items, settings, CI (merged)
- [x] Stage 2: loans, search, review fixes (merged)
- [x] Stage 3: circuits, review fixes (PR #4)
- [x] Stage 4 polish (PR #5, merged):
  - [x] dark palette, System/Light/Dark setting
  - [x] Festive switch: Christmas palettes (light/dark) and vector decorations
  - [x] schema v2: item icon (about 40 symbols, picker, list/detail), circuit area (form, list, search)
  - [x] Start tab (date at the top, counts, needs attention, quick actions, recent items, 5 random pro tips
    out of 50 per app start)
  - [x] photo crop/rotate after picking and for an existing photo
  - [x] place filter chips on Items; edit a loan
  - [x] adaptive layout: NavigationRail at ≥ 600 dp (labels beside icons at ≥ 1200 dp), list-detail panes for
    Items and Loans when the content is ≥ 720 dp wide, split at the hinge on foldables, two-column Start,
    forms, details, settings and search capped at a readable 720 dp width
  - [x] screenshots: light, dark, festive, 200% text, landscape, tablet/unfolded with hinge; insets/cutout check
- [ ] Stage 5 upkeep (branch `feat/stage-5-upkeep`):
  - [x] schema v3 (`upkeep_tasks`, `upkeep_log`) with migration and test
  - [x] Upkeep tab (5th tab, list-detail), templates sheet, form, details, mark done + history
  - [x] Start: upkeep count tile, upkeep in "Needs attention", "Add upkeep" quick action
  - [x] reminders at 09:00, 7 days and 1 day before (upkeep and loan due dates), inexact alarms, restored
    after reboot; Settings switch; permission asked once (and again when switched back on)
  - [x] upkeep in global search; rail scrolls when a landscape phone is too short for five tabs
  - [x] unit, widget and screenshot tests
  - [x] review fixes: keep shown notifications, no VIBRATE, finished one-offs stay finished, robust
    permission and scheduling, v2→v3 migration test
  - [x] PR and merge (#6)
  - [ ] verify notifications on a phone during manual beta testing
- [x] Stage 6 paper (branch `feat/stage-6-paper`):
  - [x] shared print style (embedded fonts with Polish letters, palette colours) and paper output (print, share, PDF→PNG)
  - [x] loan slip: A6 sheet with a QR code holding the same text, shared as PNG from the loan details
  - [x] switchboard sheet: A4 with the photo, numbered markers and the circuit table; print, share PDF or PNG
  - [x] item inventory grouped by place; print or share PDF from the Items tab
  - [x] review fixes: slip grows with its content (QR, hint and footer always fit), QR text capped with a
    quiet zone, PNGs on a white background, long table cells capped, up to 500 pages, page numbers via ARB,
    one paper job at a time
  - [x] PR and merge (#7)
- [ ] Stage 7 backup (branch `feat/stage-7-backup`):
  - [x] export: consistent database copy, photos and manifest in a dated ZIP, shared; last-backup date kept
  - [x] import: untrusted ZIP checks (zip-slip, links, unknown files, size, manifest, schema), staging,
    integrity check, one-transaction restore, photo folder swap; clear messages for each problem
  - [x] Settings: export with the last-backup date, restore with confirmation; Start reminder card
  - [x] unit and widget tests (round trip incl. photos, rejected archives leave data untouched)
  - [x] review fixes: restore keeps returned loans of deleted items, photo paths limited to restored photos
    (and photo storage never reads or deletes outside `photos/`), negative zip64 sizes rejected and CRC checked,
    unpacking and the database check off the UI isolate, crash-safe photo handling, picker size check and
    cache cleanup, discard on every exit
  - [ ] PR and merge (after stage 6)
  - [ ] later: read the entry count before building the entry list (memory cap on huge archives)
- [ ] Stage 7 release (branch `chore/release-beta`):
  - [x] app icon (adaptive with a monochrome layer, legacy PNGs) and a monochrome notification icon
  - [x] release build with R8 and resource shrinking; signing from `key.properties`, debug key otherwise
  - [x] CI builds the release APK; release workflow on tag `v*` publishes a pre-release APK with SHA-256
  - [x] README (features, architecture, stack, install, screenshots) and release notes
  - [x] list and details split at a vertical hinge also on foldables narrower than a tablet
  - [x] review fixes: hinge split only when both panes fit, version `0.9.0-beta.1` with the tag as version
    name and the run number as version code, no stored checkout token in the release job, escaped signing
    values, device-to-device transfer excluded like cloud backup, centred notification icon
  - [ ] PR and merge (after stage 7 backup), tag `v0.9.0-beta.1`, check the published APK
  - [ ] later: add signing secrets so updates keep one key
- [ ] Release housekeeping: delete merged branches
