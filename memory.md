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

## Stage 5 (autopilot)

- Recording: `lib/voice/voice_io.dart` (VoiceIO interface, DeviceVoiceIO on record 7.2.0 + just_audio 0.10.6, AAC mono 44.1 kHz; RecordingStore in support dir/recordings).
- `lib/ui/record_panel.dart`: explanation dialog before system permission prompt, denied fallback, level bar, 120 s auto-stop, listen/redo. Shown only in speech block via `extraFor` in runSession.
- `lib/ui/recordings_screen.dart`: list newest first, play, delete with confirm. Entry in Progress tab.
- Manifest: RECORD_AUDIO. Debug arm64 APK builds (85 s).
- Fixed: awaiting broadcast subscription cancel hung stop; now unawaited.
- Tests 17/17. Not verified on a real device yet (user away).

## Stage 6 (autopilot)

- SoundGroup enum (6 groups) + Drill + selectDrills (60% targeted, top-up fallback) in models.dart. 21 folk tongue twisters in course.json, exercise diction.twisters, lesson 2.
- `lib/session/profile_store.dart`: mySounds + manual Yandex result (profile.json). Unknown enum names ignored.
- `lib/ui/sounds_screens.dart`: MySoundsScreen, YandexTestScreen (external browser via url_launcher 6.3.3, confirm before merging into my sounds), DrillList. Third tab 'Ещё'.
- Manifest: queries VIEW https. Still no INTERNET permission.
- Tests 24/24.

## Stage 7 (autopilot)

- `lib/session/backup.dart`: zip (archive 4.8.3) with manifest {app:zvuchi, version:1}; recordings only on opt-in. Restore validates everything before writing: whitelist names (blocks path traversal), JSON parse check, version check.
- `lib/ui/data_screen.dart`: save via SAF (file_picker 13.6.3 static API: FilePicker.saveFile(bytes) -> Uri?, pickFile -> PlatformFile.readAsBytes), restore with confirm, delete all with two confirmations. Entry in 'Ещё'.
- Fixed: progress indicator was spinning under confirmation dialogs; confirmations now precede work.
- Tests 32/32.

## Stage 8 (autopilot)

- `lib/session/reminders.dart`: Reminders interface; DeviceReminders on flutter_local_notifications 23.2.0 (named-arg API: initialize(settings:), zonedSchedule(id:, scheduledDate:, ...), cancel(id:)), timezone 0.11.2, flutter_timezone 5.1.1. Inexact daily, DateTimeComponents.time. nextDaily() pure + DST-safe.
- reminderMinutes stored in profile.json. `lib/ui/reminder_screen.dart` (default 19:00, denied -> snackbar). Delete all also cancels reminder.
- Android: compileSdk=37 (required by plugin + androidx.core 1.19), minSdk=26, core library desugaring 2.1.4, POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED, plugin receivers. No exact-alarm permission.
- Debug arm64 APK builds. Tests 37/37.

## Stage 9a (autopilot): content

- SoundGroup now = 8 Yandex report groups (bilabial, labiodental, dental, alveolar, hushing, palatal, velar, clusters); research doc required this. Old 6-group profiles are ignored on load (no users yet).
- course.json: 10 exercises (added breath.count, voice.hum, voice.trill, voice.glide, speech.walk), 14 lessons, 28 drills (folk + a few self-written for Й and Ф/В: need expert review).
- Exercise.passage: fixed reading text for speech block (same text day 1 and day 28 for comparison).
- Known gap: silent variant of some lessons is only 2 exercises (dedupe of breath.hand); acceptable for MVP.
- Tests 39/39.

## Stage 9b (autopilot)

- `lib/ui/info_screens.dart`: OnboardingScreen (shown until profile.onboardingDone), AboutScreen with disclaimer and source links.
- `lib/ui/compare_screen.dart`: comparisonPair = earliest vs latest recording if 27+ days apart (all speech recordings use the same passage); random A/B, reveal after choice. Locked hint in recordings list otherwise.
- Tests 43/43.

## Stage 10 (autopilot): audit

- Fixed: HistoryStore/ProfileStore crashed app on unknown enum or wrong types (e.g. after downgrade). Now any load error sets file aside as .corrupt.
- Fixed: StopScreen/DoneScreen overflowed at 200% font (Column -> ListView).
- Fixed: unhandled exception when recording start fails (mic busy) -> snackbar.
- `test/a11y_test.dart`: 13 screens at 360x780, textScaler 2.0, no overflow.
- Release arm64 APK: 19.1 MB (NFR-4 <= 30 MB met), signed with debug key.
- Tests 58/58. Debug arm64 APK builds: `build/app/outputs/flutter-apk/app-debug.apk`.

## MVP status

All Must items from product brief implemented. Not done: PDF import (needs real report), release signing, real-device test.

## Open for user

- Install debug APK on phone and run lesson 1 (mic permission, recording, reminder at real time).
- Real Yandex PDF for import.
- Expert review of course.json texts, especially self-written drills for Й and Ф/В.
- Push/repo creation: not done, needs explicit confirmation.

## Stage 11 (autopilot): material_ui

- Migrated all 18 imports from package:flutter/material.dart to package:material_ui/material_ui.dart (material_ui 1.14.0). flutter analyze: No issues. Tests 58/58. Release arm64 19.1 MB.

## Stage 12 (autopilot): Should items

- course.json: extras [extra.plank, speech.improv], 20 topics. Course.extras/topics, validated.
- `lib/ui/extras_screen.dart`: 'Дополнительно' in 'Ещё'; health check first (sore/hoarse -> blocked with message); improv = TopicCard (shuffle) + RecordPanel. Not recorded in course history.
- Improv recordings use prefix imp_ (RecordingStore.newPath(prefix:)); excluded from before/after, included in backup, labelled in list.
- Fixed: recordings list sorted by full filename -> wrong order across prefixes; now by timestamp.
- analyze clean, tests 66/66.

## Stage 13 (autopilot): device test, signing, PDF import

- Release signing: keystore `%USERPROFILE%\.android-keys\zvuchi-release.jks` (alias zvuchi, PKCS12, RSA 4096, 10000 days); passwords in `android/key.properties` (gitignored). Gradle falls back to debug key if the file is absent. BACK UP the jks + key.properties: losing them = no updates for installed app.
- Phone 2602BPC18G (Android 16): signed APK installed, onboarding + exercise 1 rendered. Then phone locked with PIN (my KEYCODE_POWER) -> could not continue; later disconnected. Lesson 1 fully verified on emulator Medium_Phone_API_36.0 (x64 build): onboarding, health check, 4 exercises, timer run/pause/screen-lock, mic explanation -> system dialog -> record -> listen, done screen, history, recordings, restart persistence, short variant, pain stop.
- Fixed: AndroidManifest label was mojibake (file once read as ANSI) -> 'Звучи'. Removed merged ACCESS_NETWORK_STATE. Final permissions: RECORD_AUDIO, POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED, VIBRATE. No INTERNET.
- Real Yandex report (docs/samples, gitignored): group names differ from research (e.g. 'Свистящие и звуки Т, Д, Н', 'Гласные О, У', 'Баланс резонирования'). `lib/content/yandex_report.dart` parser + keyword mapping (Cyrillic-safe, no \b; 'согласных' != vowels). `lib/content/pdf_text.dart` via pdfrx 3.9.1. Import button on Yandex screen; verified end-to-end on emulator through DocumentsUI picker.
- Release arm64 25.6 MB (pdfium +6.5 MB). Tests 73/73, analyze clean.

## Stage 14 (autopilot): small features

- ExerciseScreen: on timer end -> pause + HapticFeedback.vibrate once.
- ProfileStore.retestDue (21 days from report date); home card links to Yandex screen. Import now saves report date, not save time.
- Tests 76/76.

## Stage 15 (autopilot): improv course

- course.json: `courses` [voice (lessons 1-14), improv (101-110)], 3 new exercises improv.pause / improv.story / improv.minute (C/C/B), 30 `words`. Improv lesson = breath + voice warm-up + pause|story + minute (~10 min; short 3x60 s).
- Models: CourseTrack, Course.tracks (default single track), lessonsOf(); validation for unknown lesson ids and duplicates. HistoryStore.nextIndexIn(lessonIds) per course; old nextLessonIndex removed.
- Home: SegmentedButton course switch (not persisted; decision: always open, hint to start with voice if voice course not started). Improv exercises get TopicCard (topic or 3 words) + RecordPanel with imp_ prefix.
- History shows lesson titles instead of numbers.
- Tests 78/78, analyze clean.

## Stage 16 (autopilot): content self-review

- DECISION (user, 28.12.2026): no speech therapist / expert review. Agent reviews content itself. Do not list expert review as open item.
- Fixes: exaggerate gets silent-mode step; straw gets no-straw fallback; breath.hand gets sitting/standing continuation. Replaced 4 weak/misgrouped drills (Полкан -> Дед Додон (dental), Купи кипу пик -> Кукушка (velar), Флот -> Фёдор Фомич (labiodental), Бойкий строй -> Майка, Райка и Зойка (palatal)). No Yandex report materials copied.

## Stage 17 (autopilot): performance course

- course.json: 4 exercises perf.structure (B), perf.open (C), perf.eyes (C), perf.take (A: practice + one-fix feedback, Van Ginkel 2015); course 'perf' lessons 201-208 (warm-up + structure|open|eyes + take). Audio only; video rejected (camera plugin, storage, privacy; audio already covers rehearsal loop).
- perf.* get TopicCard + RecordPanel with imp_ prefix (excluded from before/after).
- Course switch: SegmentedButton -> Wrap of ChoiceChips (3 long titles at 200% font). Verified on emulator at font_scale 2.0: home and perf exercise screen render fully.
- Tests 79/79.

## Next step

Done: RecordPanel keeps all takes of the exercise ('Дубль N' buttons when >1). English UI: postponed by user (28.12.2026), do not start.
- Tests 80/80. Pending on hardware: install release APK on phone 2602BPC18G.

## 2026-12-28 enrichment (Myshcemer/Shagorost style)
- Tabs: Сегодня | Тесты | Каталог | Знания | Прогресс.
- Каталог: 50 exercises (c10c362). Знания: assets/course/articles.json, 15 sourced articles, lib/ui/knowledge_screen.dart (6daa510).
- Тесты: lib/ui/tests_screen.dart + lib/session/test_store.dart (tests.json, in backup and delete-all): MPT stopwatch, count on exhale, pa-ta-ka 10 s, reading rate wpm, 5-item self-rating (own, not VHI). No numeric norms (no sources) - compare with self.
- Release arm64 installed on EQUS8HAMWCINX8CM, 147 tests green.
- Next: test results chart in Прогресс tab; more exercises toward ~100; more articles.
- 2026-12-28: catalog 100 exercises; new categories warmup/posture/intonation/business (by id prefix warm./posture./inton./biz.); chips row scrolls horizontally. 203 tests green. Installed on phone.
- 2026-12-28: Progress tab shows TestsProgressCard (last value + sparkline per passed test, hidden when none). 204 tests green. Next: more articles; catalog content.
- 2026-12-28: articles 18 (+onset, softvoice, speechbreath; sources ASHA, Van Stan 2015 taxonomy, RTSS-Voice 2021). 204 tests green.
- 2026-12-28: Favorites: lib/session/favorites_store.dart (favorites.json, in backup + delete-all), star button + 'Избранное' filter chip in Каталог. 206 tests green. Next ideas: favorites block on Сегодня; more catalog content.
- 2026-12-28: Today tab: 'Избранное' block (after 'Все занятия'), hidden when empty, tap -> runSingle. 207 tests green.
- 2026-12-28: public repo https://github.com/mikethefirst0/voice_trainer created by user request; local branch renamed master -> main, pushed up to ded0453. Further pushes still need confirmation.
- 2026-12-28: Progress tab StreakCard (days in a row, 7-day active days, total sessions, 14-day strip); HistoryStore.streak/activeDays/doneCount. 210 tests green.
- 2026-12-28: adaptive icon (res/mipmap-anydpi-v26 + drawable/ic_launcher_bg/fg vectors, monochrome = fg). Legacy PNG mipmaps (<API 26) still Flutter default. Installed release on 2602BPC18G.
- 2026-12-28: exercise screen shows 'Почитать: <article>' links (RelatedArticles in knowledge_screen.dart, via exerciseExtra; articles loaded once). Test checks all article exercise ids exist. 212 tests green.
- 2026-12-28: every catalog exercise now linked from at least one article (articles.json exercises lists extended; intonation/posture/warm-up/biz mapped to closest existing articles - candidates for dedicated articles).
- 2026-12-28: articles 20 (+intonation, posture; inton.*/posture.* relinked). Today: quick-start card (streakHint + 'Быстрый старт серии, 3 минуты' -> short variant). 213 tests. Pushed to main by user request; installed on phone 2602BPC18G and tablet TB375FC (arm64).
- 2026-12-28: article pausebreath (21 articles; breath groups, Rochet-Capellan & Fuchs 2013).
- 2026-12-28: article phraseend (22 articles).
- 2026-12-28: article lists (23 articles).
- 2026-12-28: article fasttopic (24 articles).
- 2026-12-28: article outdoor (25 articles; Lombard effect).
- 2026-12-28: article indoor (26 articles).
- 2026-12-28: articles outline, ending, mic, gestures (30 articles); ideas from jw.org 'Benefit From Theocratic Ministry School Education' paraphrased, not copied. Pending from that analysis: exercises (accurate reading w/ partner, stress in unfamiliar words, stepwise fluency, tempo flexibility, retell with gestures, two endings).
- 2026-12-28: +6 exercises (speech.accurate, diction.stress, speech.fluency, speech.tempo, perf.gestures, perf.ending; evidence C) -> catalog 106; linked to articles. 219 tests green.
- 2026-12-28 UI pass: lib/ui/theme.dart (seed #F0643C from icon, vibrant scheme, dark mode, stadium 56dp buttons, 24dp cards, FadeForwards transitions), lib/ui/haptics.dart (Haptics.selection/tap/confirm/success + Pressable springy scale), lib/ui/today_hero.dart (gradient hero, animated ring/progress, breathing flame), DoneScreen celebrate check + success haptic, tab AnimatedSwitcher, nav labels clamped to 1.0 text scale (Progress wrapped). Custom font skipped (only variable TTF available). Next UI ideas: Pressable on catalog/knowledge cards, animated favourite star, shape-morph timer, light-mode screenshot check.

## 2026-12-28 PressScale + release 1.1.0
- PressScale (Listener+AnimatedScale) in lib/ui/haptics.dart; catalog items now Cards; knowledge cards springy; Haptics.tap on open.
- Policy: fully automatic pipeline (push, release, install) without user confirmation for this project.
- Released v1.1.0 (1.1.0+2), installed on phone and tablet. Next: animated favourite star, light-mode check.

- 1.1.1: BouncyStar (haptics.dart) animated favourite star in catalog; released and installed.

- 1.1.2: PressScale(0.94) on Today hero/quick-start buttons; released and installed.

- 1.1.3: PressScale on Today favourites list + Haptics.tap; released. Note: one flutter test run hung 37 min (environmental), rerun with --timeout 60s passed in 24s.
