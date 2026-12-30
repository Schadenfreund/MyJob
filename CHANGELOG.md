# Changelog

All notable changes to MyJob will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [1.3.0] - 2026-12-30

### Added

- **Automatic backup** — Optional in Settings: saves UserData as a dated zip in
  the backup folder, daily or weekly, and keeps the chosen number of versions.
- **Movable CV sections** — One list in the PDF editor to drag sections into
  order and start any of them on a new page (Modern, Compact and Traditional
  layouts). Replaces the separate page break switches.
- **Name warnings** — The application form points out hidden characters and
  names that get shortened in folder and file names.
- **Applications since the last appointment** — Optional row in the report.

### Changed

- **Consistent design** — The same neutral arrow on everything that expands, one
  style for all notifications, and translated texts that were still English.
- **Settings** — Cards can be collapsed like in the other tabs, remember their
  state and show the most important information while collapsed.
- **Export report** — All tables list the newest application first; sections and
  the At a Glance table use the new names and rows.
- New application folders and PDF names are shorter and keep umlauts. Existing
  folders are not renamed.

### Fixed

- The application date is now the day a draft is marked as applied, not the day
  the draft was created. Reports also correct this for existing applications.
- Creating an application no longer fails silently on tabs or very long names.
- Interrupted or overlapping saves can no longer damage files in UserData, and
  unreadable files are kept instead of being overwritten.
- Optional application fields can be cleared again.
- Restoring a backup now includes templates and profile pictures. A backup that
  misses a file is reported as failed.
- The saved language and theme apply from the first frame.
- Changing the status in the application editor is recorded in the history, and
  editing another field afterwards no longer reverts it.
- Log entries written at the same time no longer overwrite each other.
- Divider lines match the theme instead of showing up white in dark mode.
- Switching the CV design keeps the language, section order, page breaks and
  photo settings.
- Report totals no longer count drafts, and successful applications have their
  own row.
- Characters such as `|` in names no longer break the tables in reports.
- A backup that cannot be extracted completely is refused before any data is
  replaced.
- A restore interrupted by a crash is repaired at the next start.
- If an update cannot be installed completely, the previous version is put back
  and started again.
- Updates are only installed if their published checksum can be verified.

---

## [1.2.5] - 2026-05-25

### Changed

#### Export Report

- **Simplified header** — Removed the total count from the header line; it
  now shows only the generation date. Total is in the At a Glance table.
- **Redesigned At a Glance table** — Dropped the percentage/share column.
  New rows: `Bewerbungen gesamt`, `Aktive Bewerbungen`, `Abgelehnt`,
  `Keine Antwort`, and `*Vorstellungsgespräche bisher*` (italic). Cleaner
  and matches real reporting needs.
- **Active count excludes drafts** — `Aktive Bewerbungen` = applied +
  interviewing only; drafts are not submitted applications.
- **Interview counter** — `Vorstellungsgespräche bisher` counts every
  application that ever reached the interviewing stage (current interviewers
  plus historical, sourced from status history with fallback to the legacy
  `interviewDate` field).
- **Interview annotation in Rejected** — When a rejected application had an
  interview, the rejection date cell shows the interview date inline:
  `30.03.2026 *(Vorstellungsgespräch am 25.03.2026)*` (DE) /
  `*(Interview on 25.03.2026)*` (EN).
- **DE: "Wartend auf Antwort" → "Warten auf Antwort"** — Grammatically
  correct German.

---

## [1.2.4] - 2026-05-09

### Changed

#### Export Report

- **Trimmed report structure** — Removed the Full Application Log and Status
  History sections. The export now contains: Header, At a Glance, Active
  Applications, and Closed Applications only.
- **Removed rate metrics** — Response rate, interview rate, and success rate
  line removed from the At a Glance table (redundant with the percentage
  column).
- **Removed auxiliary columns** — Salary and Contact columns removed from
  the Interviewing and Awaiting tables; Drafts sub-section removed from the
  Active Applications section.
- **Removed follow-up hint** — The "sorted by longest wait / follow up after
  14 days" note removed from the Awaiting Response section.
- **DE: "Im Gespräch" → "Vorstellungsgespräch"** — Used in the At a Glance
  table and the Interviewing section header.
- **Column alignment** — At a Glance table now uses left-aligned status
  column and right-aligned count/share columns (`| :---- | ----: | ----: |`).

#### PDF Export — Open Folder Dialog

- **Post-export folder dialog** — After exporting a PDF from the PDF editor
  (CV or cover letter), a dialog now appears asking whether to open the
  containing folder. Matches the existing export report flow.
- **CV Export dialog** — The same dialog is shown after exporting from the
  Templates tab CV export dialog (replaces the snackbar with "Open Folder"
  action).
- **`DialogUtils.showExportSuccess`** — Extracted shared utility in
  `dialog_utils.dart` used by the PDF editor, the CV export dialog, and the
  statistics export. DRY: no inline `showDialog<bool>` blocks at call sites.

---

## [1.2.3] - 2026-05-07

### Added

#### Status History Tracking

- **Full status history** — Every status transition is now recorded with a
  timestamp and optional notes via `withStatusChange()`. Previously only the
  current status and application date were persisted.
- **Timeline in collapsed cards** — Compact application cards show key dates
  inline (applied, interviewing, rejected / successful / no-response) derived
  from the recorded history.
- **Status history panel** — Expanded card section with a visual timeline:
  colored dots, connectors, status labels, and dates for every recorded
  transition.
- **History editor** — "Edit History" entry in the change-status popup opens
  a dialog to add, delete, re-date, and annotate individual status entries.
  Full backward compatibility: legacy applications without recorded history
  synthesise entries from `applicationDate` and `lastUpdated` as a starting
  point.

#### Cover Letter Placeholders

- **Contact first/last name split** — `contactPerson` field replaced with
  separate `contactFirstName` and `contactLastName` fields. Old single-field
  JSON is split transparently on load; computed `contactPerson` getter
  preserves all existing read sites.
- **`==CONTACT_FIRST_NAME==` / `==CONTACT_LAST_NAME==`** — New placeholders
  available in the profile default cover letter, tabbed cover letter editor,
  and CV editor. Insertable via chip buttons; highlighted in the accent color.
- **Greeting placeholder chips** — Chip row below the greeting field in the
  profile default cover letter editor and the job application cover letter tab,
  for inserting first name, last name, and company name directly into the
  salutation.

#### Profile — Default Cover Letter

- **Greeting and closing fields** — The default cover letter card in the
  Profile tab now matches the job application editor design: separate greeting,
  body, and closing fields with their own placeholder chip rows and a unified
  save/discard bar.

#### Application Statistics

- **Sankey funnel chart** — Expanded statistics card now includes a 3-column
  Sankey diagram (Applied → Interviewed/Not Interviewed → outcomes). Node and
  flow colors are sourced from `ApplicationStatusHelper` to stay consistent
  with status chips throughout the app. Labels use an overlap-resolving
  layout with tick lines for small nodes so every outcome is always visible.
- **Split Applied / Interviewing stat cards** — The combined "Active" card is
  replaced by separate Applied (amber) and Interviewing (blue) cards, matching
  the individual status colors shown on application cards and in the funnel.

#### Export Reports

- **Restructured bilingual report** — Complete rewrite into six focused
  sections: Header, At a Glance, Active Pipeline, Outcomes, Full Log, and
  Status History. Previous structure had overlapping sections and truncated
  notes.
- **Status History section** — Each application gets a metadata line
  (date · location · salary · contact), blockquoted notes, and a full
  `| Date | Status | Notes |` history table.
- **Days-in-stage and time-to-outcome metrics** — Active apps show days in
  current stage; closed apps show days from application to outcome.
- **Awaiting Response sorted by wait time** — Longest-waiting applications
  appear first with a follow-up hint at ≥ 14 days.

#### PDF Editor

- **Slider manual input** — Tapping the value label next to any design slider
  switches it to an inline text field for precise manual entry. Value is
  clamped to `[min, max]` on submit. Styled to match the sidebar (underline
  border, accent color on focus).

### Changed

- **`statusInterviewing` color changed to blue (`#3B82F6`)** — Was amber
  (same as Applied), making the two statuses visually indistinguishable.
  Blue matches the Sankey's "Interviewed" middle node and is now consistent
  across status chips, the status menu, history timeline, and the funnel chart.
- **`ApplicationStatusHelper` as single source of truth** — Stat cards,
  section headers, and the Sankey painter all resolve status colors and icons
  through `ApplicationStatusHelper.getColor/getIcon()`. Hard-coded
  `AppColors.statusXxx` references removed from the screen.
- **`withOpacity` replaced with `withValues(alpha:)`** throughout the
  statistics section (stat cards, time range buttons, section headers).
- **`InsertableChipRow`** promoted to a public widget in
  `profile_long_text_editor.dart` for reuse across all three cover letter
  editors (DRY).
- **`contactPerson`** is now a computed getter; `contactFirstName` and
  `contactLastName` are stored separately. Backward-compatible JSON parsing
  splits the legacy single-field value on the first space.

### Fixed

- **Sankey "Successful" label missing** — The `height >= 11` threshold
  silently dropped labels for small nodes. Replaced with an overlap-resolving
  layout (push-down pass + tick lines) that always renders all labels.
- **Sankey miscounted successful apps** — Apps with `status == successful`
  but no documented interview history fell into the `default` case and were
  counted as "No Response". Now tracked separately via `successfulDirect` and
  routed through the "Not Interviewed" flow path.
- **Stat "Active" count included drafts** — `stats.active` was
  `draft + applied + interviewing`, while the Sankey excluded drafts. The
  mismatch is eliminated by replacing the combined card with per-status cards
  that exclude drafts by definition.
- **YAML editor painter missing params** — `_YamlEditorPainter` constructor
  called without `errorColumn` and `indentGuideColor`, causing a compile error.
- **Status changes not tracked** — `updateStatus()` in `ApplicationsProvider`
  called `copyWith(status: ...)` instead of `withStatusChange()`, so no history
  entry was ever appended.

---

## [1.2.2] - 2026-05-03

### Fixed

- **YAML import with de-indented block scalar lines** — If a line inside a
  cover letter paragraph accidentally lost its indentation (e.g. `Prior to
  this,` at column 0 instead of column 6), the YAML parser terminated the block
  scalar early and reported a cryptic "Expected ':'" error at the next mapping
  key. A pre-parse sanitizer in `UnifiedYamlImportService` now detects such
  orphaned prose lines and restores their indentation before the string reaches
  the YAML parser. Well-formed files are unaffected.

---

## [1.2.1] - 2026-03-21

### Added

#### Notes Screen

- **Cheat sheet collapsed preview** — When collapsed, interview cheat sheet
  cards now show useful chips: today's interviews, upcoming dates, and
  sections-filled count.
- **Archived notes section** — New "Archived" category filter with dedicated
  section to view and unarchive archived notes.
- **Calendar Timeline** — Vertical timeline widget showing the next upcoming
  dated notes with type-colored dots. Collapsible with a horizontal chip view.
  State persisted via preferences.

#### Cover Letter Placeholders

- **Clickable insertion chips** — Placeholder chips (==COMPANY==, ==POSITION==,
  ==RECIPIENT_NAME==, ==LOCATION==, ==SALARY==) can be clicked to insert at
  cursor position in the profile, template editor, and job application editor.
- **Placeholder highlighting** — ==PLACEHOLDER== patterns are highlighted in
  the accent color in all cover letter text editors.
- **Filled value highlighting** — In the job application cover letter editor,
  values that were auto-filled from application data (company name, position,
  etc.) are highlighted in the accent color.
- **Full placeholder auto-replacement** — All 5 placeholders are now replaced
  when creating a job application, in PDF generation, and in template instances.

### Fixed

- **Lead status emojis** — Replaced Unicode emojis with Material icons for
  consistency across platforms.
- **German locale placeholders** — `cover_letter_hint` and `cover_letter_help`
  used old German placeholder names (==FIRMA==, ==EMPFAENGER_NAME==). Now uses
  the standardized ==COMPANY==, ==RECIPIENT_NAME== format.
- **PDF placeholder gap** — Job application PDF generation only replaced
  COMPANY and POSITION. Now replaces all 5 placeholders (RECIPIENT_NAME,
  LOCATION, SALARY added).
- **Template instance placeholder gap** — `CoverLetterInstance.fromTemplate`
  only filled COMPANY and POSITION. Now accepts and fills all 5 placeholders.
- **`placeholder_tip` localization** — Referenced non-existent ==NAME==
  placeholder. Updated to list all 5 standard placeholders in EN, DE, and HR.
- **Demo data consistency** — Removed stale custom placeholders and ambiguous
  ==NAME== references from YAML template comments.

### Changed

- **`CustomTextField`** — Added `focusNode` parameter support for external
  focus management.
- **`PlaceholderHighlightController`** — Made public for reuse across editors.
  Now supports both ==PLACEHOLDER== pattern highlighting and filled-value
  string highlighting.
- **Croatian localization** — Synced 49 missing keys for cheat sheets, archive,
  timeline, export, and cover letter placeholders.

---

## [1.2.0] - 2026-03-16

### Security

- **Command injection via user-supplied URLs** — URLs passed to
  `Process.run('cmd', ...)` could allow shell metacharacters to execute
  arbitrary commands. Created `PlatformUtils` with scheme validation and
  shell escaping; replaced all 9 call sites.
- **Auto-updater checksum verification** — Downloaded ZIPs are now verified
  against a `.sha256` checksum before extraction. Skips gracefully when no
  checksum URL is available.
- **Path traversal in update extraction** — Added `..` and leading slash
  checks plus canonical path validation to the ZIP extraction isolate.
- **Path traversal in backup extraction** — Added the same guards to the
  backup restore isolate for defense in depth (the validator already
  rejects suspicious entries, but the extractor now independently skips them).

### Fixed

- **`CoverLetter.copyWith()` subject dropped** — `subject` was missing from
  the parameter list, so edits were silently lost.
- **Inconsistent log directory path** — `LogService` referenced two different
  directory names. Unified to `MyJob/logs`.
- **Hardcoded English strings in PDF dialogs** — Cover letter edit panel
  labels now use `context.tr()` with EN + DE translations.
- **Mutable lists in `MasterProfile.empty()`** — Changed to `const []` to
  prevent accidental mutation that bypasses `copyWith`.
- **Custom languages lost on backup restore** — The `localization/` directory
  was included in backup ZIPs but not whitelisted for restore. Custom
  language files are now correctly restored.
- **Critical operation errors hidden from user** — Notes and applications
  loading failures, PDF settings save failures, and inline-edit save failures
  now surface as user-visible error messages with retry options.

### Changed

#### Code Quality & DRY

- **`PlatformUtils`** — Consolidates 7 duplicated `Process.run` blocks into
  `openUrl()`, `openFolder()`, and `openFolderAndSelect()`.
- **`DateFormatUtils`** — Eliminated 3 identical `_formatDate` methods by
  reusing `AppDateUtils.formatShort()`.
- **`FileConfig.sanitizeFilename`** — Unified two divergent filename
  sanitizers with `useUnderscores`, control char handling, and max length.
- **PDF settings consolidation** — 9 near-identical load/save methods reduced
  to thin wrappers around generic `loadPdfSettings`/`savePdfSettings`.
- **Dead code removal** — Deleted unused `UserDataService` (192 lines),
  single-value `ProfilePhotoStyle` enum, and 11 deprecated provider methods.
- **`debugPrint` to `LogService`** — Migrated 13 files to proper severity
  levels. Isolate functions kept as `debugPrint` (no `LogService` in isolates).
- **Silent `catch` audit** — 9 of 14 silent catches now log warnings.
  5 intentionally kept (tryParse, font probing, enum fallback).

#### Structural Refactors

- **`UnifiedImportResult` sealed class** — Replaced nullable-field class with
  `CvImportResult`, `CoverLetterImportResult`, and `ImportError` subtypes.
  Dialog uses Dart 3 pattern matching.
- **`CvEducation` rename** — Disambiguated from `master_profile.Education`.
  Updated PDF components, templates, and dialogs.
- **`ApplicationsScreen` business logic extraction** — Statistics, filtering,
  and export logic moved to provider and `ApplicationExportService`.
- **`StorageService` repository split** — Extracted `ProfileRepository`,
  `ApplicationRepository`, and `NotesRepository`. `StorageService` reduced
  from 1100+ to ~350 lines.
- **Deleted `ElectricCoverLetterTemplate`** — Dead code with zero callers.

#### Caching

- **Filtered applications list** — Provider now caches the result and
  invalidates on data/filter changes instead of recalculating every build.

---

## [1.1.8] - 2026-03-09

### Added

- **Cover letter toggles in Two-Column layout** — Show Greeting / Show
  Closing toggles were missing from the Two-Column preset. All four
  presets now expose the full set of cover letter display options.

### Fixed

- **Layout preset not persisted** — `setLayoutPreset()` was not calling
  `_scheduleSave()`, so switching presets was never written to disk.
  The async global-customization load could also overwrite the preset
  if it resolved after the switch. Both issues fixed.

### Changed

- **`LayoutPreset` locale key** — `currentLayoutPresetName` now returns a
  locale key instead of a hardcoded English string. Old saved presets fall
  back gracefully.
- **Dead code removal** — Removed unused `setStyle()` from
  `PdfEditorController` and the unused `label` field from `PdfViewMode`.

---

## [1.1.7] - 2026-03-09

### Added

- **Show Greeting / Show Closing toggles** — Sidebar toggles to hide or
  show the greeting and closing lines in cover letter PDFs. Available in
  Modern, Compact, and Traditional presets. Persists via
  `TemplateCustomization` (backward-compatible defaults to `true`).

### Fixed

- **`TypeError` on old UserData** — Numeric fields in
  `TemplateCustomization` were deserialized with `as double?`, which throws
  when the stored value is an integer. Changed to `(as num?)?.toDouble()`.
- **Job-specific PDF settings overwritten** — Async global customization
  load could overwrite job-specific settings. Fixed with an
  `_hasExplicitCustomization` guard.
- **Cover letter subject not saved** — `_saveFieldChanges()` omitted
  `subject` from the `copyWith` call.

### Changed

- **Cover letter DRY cleanup** — Extracted `CoverLetterHelpers` with shared
  `formatDate()` and `splitBodyParagraphs()`. Removed duplicate private
  methods from all 4 templates.

---

## [1.1.6] - 2026-03-08

### Fixed

#### Profile Import / Export

- **Work experience `description` not exported** — Descriptions were silently
  dropped, causing data loss on re-import.
- **`default_cover_letter` ignored on import** — The value was parsed but
  never applied.
- **Interest `level` not round-tripped** — Not written on export, not read
  on import. Both directions now work.

#### Profile Import — Target Profile Selector

- **Import always wrote to the active profile** — The dialog now shows a
  target profile chip row so you can import into any language without
  changing the global selection.
- **Cover letter import ignored target selector** — Now respects the same
  chip selection as CV imports.
- **Silent failure on first use** — On a fresh install the dialog reported
  success while writing nothing. Now creates the target profile if needed.

#### Import Service

- **Duplicate language-detection code** — Extracted into a single
  `_detectLanguage()` helper.
- **Fragile file-path parsing** — Replaced manual string splitting with
  `File(filePath).uri.pathSegments.last`.

---

## [1.1.5] - 2026-03-07

### Fixed

#### UserData Portability

- **Relative path storage** — `folderPath` and `profilePicturePath` are now
  stored relative to the UserData root. Existing folders can be moved freely.
- **Backward-compatible path resolution** — Stale absolute paths are
  recovered at load time by scanning for known directory names and
  re-anchoring to the current root.
- **Backup/restore guard** — Path remapping now requires an absolute path
  before rewriting, preventing JSON corruption from relative paths.

#### Notes

- **Multi-line text round-trip** — Literal newlines were collapsed by YAML
  line-folding. The serializer now escapes `\n`, `\r`, and `\\` correctly.
- **Nullable fields can be cleared** — `NoteItem.copyWith` used
  `value ?? this.value`, making it impossible to clear optional fields.
  Fixed with a private sentinel pattern.

---

## [1.1.4] - 2026-02-24

### Added

#### Custom Language Import

- **Import language files** — Add any UI language by importing a JSON locale
  file from Settings > Language. Appears immediately in the language
  selector and PDF editor.
- **Delete custom languages** — Remove imported languages via the delete
  button. Falls back to English automatically.
- **PDF language dropdown** — Now lists every installed language, not just
  English and German.
- **Persistent PDF language choice** — Saved per document and restored on
  reopen.
- **Croatian demo locale** — `DEMO_DATA/localization/locale_hr.json`
  included as a ready-to-import example.

### Changed

#### PDF Language System

- Replaced `CvLanguage` enum with a plain language code string. Old
  `pdf_settings.json` files with enum values are upgraded transparently.
- Section headers fall back to English for languages without explicit
  translations.

#### PDF Editor — Full UI Localization

- All hardcoded English strings in the PDF editor now use the localization
  system: sidebar headers, toolbar tooltips, template panel buttons, info
  panels, and cover letter preset descriptions.

### Fixed

- Import summary labels were hardcoded English; now translated correctly.

---

## [1.1.3] - 2026-02-20

### Fixed

#### Backup & Restore

- **Profile pictures missing after restore** — `profilePicturePath` was an
  absolute path tied to the original machine. Restore now remaps it.
- **Application data inaccessible after restore** — `folderPath` was also
  absolute. Now remapped in the same pass.
- **CV data picture path stale** — `cv_data.json` inside application
  subfolders also stores `profilePicturePath`. All three path types are now
  patched together.

---

## [1.1.2] - 2026-02-20

### Fixed

#### Backup & Restore

- **Restore always failed** — Safety backup used the public `createBackup()`
  which rejects destinations inside UserData.
- **Old backups rejected** — Pre-v1.1.1 backups without `manifest.json` were
  incorrectly treated as invalid. Manifest is now optional.
- **Incomplete restore** — `pdf_presets/`, `preferences.json`, and other
  files were not covered by the atomic rename/rollback cycle.
- **Foreign files written to UserData** — Non-UserData entries from ZIPs
  were extracted. Restore now uses a strict whitelist.
- **Safety backups included nested zips** — `.backup_safety/` and
  `.restore_temp/` are now always excluded.
- **`settings.json` check too broad** — Validator matched any path containing
  `settings.json`. Now requires an exact root-level match.

#### Software Updates

- **False "up to date" report** — Version comparison was gated on download
  availability. Version detection and download are now independent.
- **404 shown as "up to date"** — Now shows a proper error message.
- **Missing download URL** — Falls back to opening the releases page in the
  browser.

---

## [1.1.1] - 2026-02-15

### Added

This release makes backup and restore safe and reliable for production use.

- **Automatic safety backups** — Current data is backed up before every
  restore. Failed restores roll back automatically. Keeps last 2 safety
  backups.
- **Validation** — Corrupted or invalid files are rejected before extraction.
  Every backup includes metadata (version, timestamp, file counts). Security
  checks prevent malicious files.
- **Atomic restore** — Either completes fully or not at all. No partial
  corruption.
- **Better UX** — Warning dialog before backup creation. Clear error messages
  for disk full, permission denied, etc.

### Fixed

- Settings could be lost due to path inconsistencies
- Corrupted backups could destroy all user data
- Partial restore could leave data in a broken state

---

## [1.1.0] - 2026-02-14

### Added

#### Full Localization (English & German)

- App-wide localization system via JSON locale files
- All UI strings, skill levels, language proficiency levels, interest levels,
  note types, and note priorities translated
- Personal Info and Work Experience add/edit buttons in Profile tab

### Fixed

- `context.tr()` crash in event handlers — now uses `listen: false`
- About card header formatting inconsistency

---

## [1.0.5] - 2026-02-11

### Added

- **Bilingual statistics export** — Export job application reports as
  Markdown in both English and German
- Professional report structure: executive summary, chronological history,
  status breakdown, and statistics

### Changed

- Export button redesigned to match profile tab style
- Removed underline from job URL links for cleaner appearance

---

## [1.0.4] - 2026-02-02

### Fixed

- German CV translations: language proficiency levels, "at" preposition,
  section labels
- Centralized translation logic in `CvTranslations`

---

## [1.0.3] - 2026-01-20

### Fixed

- Application editor: prevent accidental dismissal; accent-colored close button
- PDF preview responsiveness: reduced debounce, optimized controller changes
- PDF settings persistence: deferred controller updates until after saved
  settings load — no more flashing or incorrect defaults
- Two-Column CV layout: fixed sidebar alignment, text wrapping, and profile
  picture positioning

---

## [1.0.2] - 2026-01-19

### Added

- **Master Profile PDF Preview** — Preview CV and cover letter from the
  Profile tab to check formatting before creating applications
- **Style Preset Management** — PDF style changes in the master profile save
  as defaults; new applications inherit them automatically
- Language-specific presets (EN/DE profiles maintain separate defaults)

---

## [1.0.0] - 2026-01-16

### Initial Release

The first stable release of MyJob — a portable Windows desktop app for
managing job applications.

**Core features:**

- Bilingual profile management (English & German)
- Job application tracking with status, dates, contacts, and notes
- Notes system with types, priorities, tags, due dates, and archiving
- Professional PDF generation with multiple CV and cover letter templates
- Backup & restore with ZIP files
- Five accent color themes, dark and light mode
- Portable UserData folder — no installation required

---

**For older versions, see [GitHub Releases](https://github.com/Schadenfreund/MyJob/releases)**
