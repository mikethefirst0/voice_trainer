# Project memory

## Status (2026-12-28)

- Stage 1 (Product Brief): draft in `docs/product-brief.md`, awaiting approval.
- Exercise and source research: `docs/exercises-research.md`.
- No application code and no git repository yet.

## Proposed defaults, not approved yet

- Separate app from `communication_trainer` (that one: what to say; this one: how to sound).
- Android first, offline, no INTERNET permission. Working name "Звучи".
- MVP is the voice and diction course only; improvisation and public speaking follow on the same engine.
- No automatic pronunciation scoring in MVP.
- Yandex speech test: external link plus manual result entry. PDF import only after checking a real report.
- Git: local commits only.

## Verified

- Yandex test URL: https://logotech.social-project.ru. Report is generated client-side with jsPDF and an embedded font.
- No public API, repository or license found for it.
- 10 CC0 articulation SVGs and 1 public-domain GIF are in `docs/images`.
- Two glottis SVGs from the same CC0 repository failed to render and were removed.

## Open

- Real Yandex PDF sample from the user.
- Coding model choice.
- Expert review of exercise texts and articulation diagrams.
- Diaphragm GIFs not downloaded: Wikimedia returned HTTP 429.

## Stage 2 (2026-12-28, autonomous run)

- Brief defaults accepted as approved (autonomous run, minimal option).
- SRS: `docs/srs.md`. Screen map: `docs/screen-map.md`.
- Stack decided: Flutter, drift, record (m4a), just_audio, flutter_local_notifications, url_launcher. Rejected: Kotlin native, Hive, WAV.
- Git repo initialized, local commits only.

## Stage 3 (2026-12-28, autonomous run)

- Flutter skeleton (Android only, org ru.zvuchi), no extra packages yet.
- Content: `assets/course/course.json` (4 exercises, lesson 1). Validated on load: every voiced exercise needs a silent alternative.
- `lib/content/models.dart`: Course.plan(lesson, variant): full ~10 min, short = 3x60 s, silent swaps voiced exercises.
- `lib/session/exercise_timer.dart`: wall-clock timer (survives screen lock).
- `lib/ui/session_flow.dart`: health check -> exercises -> done / pain stop screens. `lib/ui/exercise_screen.dart`: steps, feel, mistake, stop-when, timer, pinned pain-stop button.
- Manifest: allowBackup=false, label Звучи.
- `flutter test`: 8/8 pass. `flutter analyze`: only 4 infos (material.dart deprecated in favor of material_ui package since 3.47; migration deferred).
- Not yet: persistence (drift), history, recording, my sounds, reminders, backup.

## Stage 4 (autopilot)

- Persistence: `lib/session/history_store.dart`, JSON file in app support dir, atomic tmp+rename, corrupt file renamed to .corrupt. Decision: JSON instead of drift (no codegen, tiny data). dir=null means in-memory (tests).
- Records health check flags even on rest days (needed for FR-2.2 hoarseness warning, max once per 7 days per app run).
- Home: next lesson from history, 'this week N of 4', bottom nav Today/Progress; `lib/ui/history_screen.dart`.
- Tests 13/13. Analyze: only material.dart deprecation infos.

## Next step

Stage 5: voice recording in speech block (record + just_audio, RECORD_AUDIO permission, 120 s limit), recordings list.
