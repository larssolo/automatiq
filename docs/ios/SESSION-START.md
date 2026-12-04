# iPhone app: start of a new session

Read `docs/ios/PLAN.md` first: it is the plan and the scope.

## State (2026-11-25, night — see the handoff below for what changed since)

Milestones 2–7 are built and run in the simulator (see PLAN.md). On PR branch `ios-scheduling`.

- **Macros (2):** list, folders, search, sort mode, context menus, swipe, undo; the full editor; log; settings.
- **Scheduling (3):** `Scheduler.swift` plans local notifications (core `Planner.swift`: 60 soonest sends, every macro gets its next one). Send opens the filled-in Messages sheet, Skip logs it. The catch-up logs what came due while the app was closed (PENDING until sent). Background refresh tops up. Location macros use `UNLocationNotificationTrigger` (shares the 64 budget).
- **Shortcuts + widget (4):** `Intents.swift` (Get Message, Get Recipients, Get Auto-Reply with quiet hours, Run Macro), `Shared/MacroEntity.swift`, the widget (small = chosen macro, medium = first four, tap → `textfox://run/<id>`), and the in-app guide `ShortcutsGuideView`.
- **AI (5):** core `Gemini.swift` (Android models, thinking config, quota fallback); `AI.swift` (key in the Keychain, consent, variation/reply with fixed-text fallback); Settings → AI; AI write and Preview AI variation in the editor. Not tried against Gemini yet (no key here; don't spend Lars' free quota in tests).
- **Purchases (6):** `Purchases.swift` with StoreKit 2: `textfox_trial` (free non-consumable that starts the 30 days — Apple's rule), `textfox_unlock`, `textfox_unlock_earlybird` (after code TEXTFOX50). Trial dates are in the Keychain. Runs, notification taps, planning and intents pause outside the trial. `TextFox/TextFox.storekit` is the local test store (the scheme's Run uses it).
- **Polish (7):** `Shared/Look.swift`: backdrop image (from Android) with hue/saturation/brightness, card opacity, presets, and the **iPhone look** (default on: calmer accents, SF fonts, Apple greens, even corners). `IntroViews.swift`: the fox intro on every cold start and the first-launch guide (replay in Settings). Phone check in Settings. Privacy manifest.
- **Release (8):** `docs/ios/APP-STORE.md` (App Store Connect steps, products, texts, review notes); screenshots in `docs/ios/screenshots/` from `scripts/screenshots.sh`.
- **Tests:** core 45 (`swift test`), UI 8 + the screenshot test (`bootstrap.sh --ui`, ~10 min). Debug launch arguments: `-resetData YES`, `-paywall NO`, `-skipIntro YES`, `-open textfox://…` (new, edit/<name>, run/<id>, log, settings, unlock, widget-preview, test-fire/<name>, test-tap/<name>, test-skip/<name>). Names with apostrophes don't survive XCUITest launch arguments.
- **Simulator builds are signed locally** (`CODE_SIGN_IDENTITY=-`) so the App Group works; unsigned builds fall back to Documents.
- Lars' phone is an **iPhone 8 (iOS 16)**: it can't run the app. He's finding a newer iPhone. The simulator can't send SMS or run Shortcuts automations, so milestone 1's real-device proof is still open.
- `ios/Config/Signing.xcconfig` (not in git) holds the Team ID F545QS7GV6. The signed device build needs a registered iPhone.

**Open / next:** Lars' review of the look (iPhone look vs TextFox look); real-device test of notifications, Shortcuts automations and purchases (TestFlight); a real Gemini call with Lars' key; App Store Connect setup per APP-STORE.md.

## Send automatically: guided setup with proven checks (2026-12-04, branch `ios-auto-setup`)

Settings → Send automatically is now one summary row ("3 of 5 working"). It opens a screen listing the five shared shortcuts: Send, Auto-Reply, Charger, Wi-Fi and Bluetooth. Each row walks through its steps one at a time: **Get**, **Allow it once**, **Switch on its automation**, then **Test**. The old guide sheet (ShortcutsGuideView) is gone. The editor shows the same status under a macro's trigger and links to the right steps.

- **Status comes only from the shortcuts' own runs** (`AutoSetup` in TextFoxCore, stored in the app settings).
  - Any run means "allowed".
  - Only a run the automation started by itself turns the check green:
    - Send: started by a TextFox notification or the Test notification.
    - Auto-Reply: a real sender.
    - Charger, Wi-Fi and Bluetooth: a real change in what's connected.
  - A missed send turns the Send row back to "allowed".
  - Older settings are migrated: Send keeps "working" if it had proved itself. The other three only had their runs logged, not what started them, so they show "allowed" until their next real change.
- **Allow it once** opens Shortcuts' x-callback link and runs the shortcut by name. Before that, the app sets a one-shot setup flag that lasts three minutes. TextFox's action sees the flag, records the run and returns nothing, so the shortcut sends nothing. The flag is cleared as soon as that run happens.
  - Repeat loops over an empty list.
  - Auto-Reply's "If has any value" gets "", and on a manual run it has no Sender either.
  - Checked against the five shared iCloud links (records API, 2026-12-04).
  - Auto-Reply's Sender parameter now defaults to "", so a run without a message doesn't stop to ask for one.
- **The way back from Shortcuts:**
  - x-success comes back to `textfox://setup/<kind>/ok`; x-cancel comes back the same way.
  - x-error with errorCode 4 means "not found", and the steps go back to Get.
- **Checked in the iOS 27.2 simulator with the real shared shortcuts.** These are opt-in UI tests: `testSetupRunWithTheSharedShortcut` (`TEST_RUNNER_SHORTCUT_E2E=1`) and `testSetupRunDenied` (`TEST_RUNNER_SHORTCUT_DENY=1`).
  - A missing shortcut comes back as errorCode 4.
  - The run shows iPhone's question: Allow "TextFox Charger" to run actions from "TextFox"? (Don't Allow / Allow).
  - After Allow, the app is back on step 3 with the setup flag used up. There is no trigger-debug line and the log is empty, so nothing ran.
  - Don't Allow comes back as WFSmartPromptErrorDomain errorCode 0, and running it again asks again.
- **Test:**
  - Send uses the existing Test notification.
  - Charger, Wi-Fi and Bluetooth open a two-minute window. Runs in it send nothing. After the first proof, a 45-second grace covers the second half of "Wi-Fi off and on".
  - Leaving the screen ends an unfinished test.
  - Auto-Reply can't be tested alone: it turns green with the first real matching text.
- Not checked on a real iPhone yet:
  - The three live tests. The simulator has no charger, Wi-Fi or Bluetooth changes, and it doesn't run automations.
  - The wording of the Automation list entries. The steps name the shortcut rather than quoting the list.
- The how-to films still show the old Settings screens.

## App Store Connect (2026-12-03) — read this first

App Store Connect is set up as far as it can go without Lars. The status and what's still missing are at the top of `docs/ios/APP-STORE.md`. In short:

- Version 1.0 build 2 was uploaded on 2026-12-03. Build 1 was refused at upload: XcodeGen had made the app iPhone + iPad, and a portrait-only iPad app is rejected, so both targets are now iPhone-only. Raise the build number for every new upload (APP-STORE.md section 7).
- The three purchases exist. StoreKit only returns them once the **Paid Apps Agreement** is signed (Business), and that also applies to TestFlight.
- Lars' phone already has a trial date in its Keychain from the debug build. A TestFlight build installed over the dev build reads that date, so it runs without the store.
- Lars has to give legal answers himself: Content Rights, Age Ratings, App Privacy (see APP-STORE.md section 3: only the AI Report is collected), DSA trader status, and the review contact's phone number.
- The privacy policy got an iPhone section. It goes live on textfox.app when the PR is merged.

## Test results (2026-12-02, evening; film fix 2026-12-03)

`main` is at PR #112 (merged 2026-12-03), and that build is installed on Lars' iPhone.

**Film fix (PR #112, 2026-12-03):** both films were checked against the app. "Send automatically" already matched the app's text, steps and buttons, so it is unchanged. In "Auto-replies, charging, Wi-Fi and Bluetooth", the guide screenshot predated the Allow step, so its cards showed two steps instead of three, and the first frame had the phone's clock over the cropped shot. `s-guide-2` and `s-settings-more` were retaken with `testFilmShots` in the iPhone 18 Pro simulator. Their crops and rings in `other-triggers.json` were re-measured, and the film was rebuilt with `make-films.sh` (still about 1 MB). The other shots are still from 2026-12-01. If a shot is retaken, re-measure its crop and ring, because the scroll position can change between runs. Still missing: a picture of iPhone's first-run Allow prompt. It can only be caught on the phone with a shortcut that hasn't been allowed yet; on Lars' phone that's only Auto-Reply.

**Automated tests**
- Core: 51 pass (`swift test`).
- UI, full run on 2026-12-01: 10 passed. `testAppStoreScreenshots` was skipped, as it only runs when asked for. `testSendNowLogsInTheSimulator` failed because it still looked for the old "Set up TextFox Send" label. It now looks for the `getSend` button, and on 2026-12-02 it passed together with `testTappingTheNotificationOpensTheTextToEdit`. The full UI suite has not been rerun since PR #110, which only changed guide text, a film and debug code.

**On the iPhone (remote control, 2026-12-02)**
- **First real automatic send:** the "Home safe" macro went out at 09:00 on 2026-12-02, sent by Shortcuts with no tap. Its log line says "Sent automatically by Shortcuts".
- **Charger, Wi-Fi and Bluetooth:** three test macros that only post a reminder, then each shortcut started from Shortcuts. Each run returned the right macro and logged its reminder. The state was read correctly: power connected, the home network's name, and no Bluetooth audio device.
- **No change, no fire:** the first manual runs fired nothing. The automations had already run in the background and stored the same state in `stateSeen`, so this is correct; it stops a macro from running again and again. The DEBUG log `Documents/trigger-debug.txt` (one line per run) confirmed it. The DEBUG link `textfox://reset-trigger-state` clears the stored state, so the next run counts as a change.
- **First-run prompts block automations:** a shared shortcut's first run asks to "Allow … to run actions from TextFox", and Wi-Fi also asks to share the network name. Until the user answers, the automation can't run by itself. These prompts have been answered on Lars' phone for Charger, Wi-Fi (Always Allow) and Bluetooth. PR #110 added a step to the guide and to the "other triggers" film: run each new shortcut once and tap Allow.
- **Notification tap:** a test notification opened the waiting-text card. The edited text was saved and shown under Ready to send. Nothing was sent.
- **Clean-up:** the test macros are deleted and the waiting test text was skipped. Their log lines are still in the log.

**Not tested yet**
1. **Auto-Reply:** this needs a real incoming SMS. The automation's Sender is still unset on Lars' phone ("Finish Setting Up").
2. **Real state changes with real macros:** unplug and replug, Wi-Fi off and on, or connecting a Bluetooth audio device such as a car or headphones. So far only manual shortcut runs have been checked end to end.
3. Still open from before: a real Gemini call from the iPhone app, and App Store Connect, then TestFlight.

## Handoff (2026-12-01, night)

**Shared shortcuts for every trigger.** Besides TextFox Send there are now four shared iCloud shortcuts, each carrying its own iOS 27 automation (links in `AutomationViews.swift`): **TextFox Auto-Reply** (message trigger; iPhone requires a Sender or Message-contains filter, so the user picks the sender after adding it), **TextFox Charger** (power connects or disconnects), **TextFox Wi-Fi** (any network, joins or leaves; passes the network name from Get Network Details) and **TextFox Bluetooth** (any device). All four are installed and switched on on Lars' iPhone; the Auto-Reply's message trigger is still unconfigured there ("Finish Setting Up").
- New intent `GetTriggerMacrosIntent` ("Get TextFox Trigger Macros", kind charger/wifi/bluetooth). TextFox compares what's connected now ("power", the network name, Bluetooth *audio* devices from AVAudioSession's route) with the last run (`settings.stateSeen`) and returns the macros that fire; reminders and webhooks run inside the intent. Logic and tests: TextFoxCore `StateTriggers.swift`.
- Charging, Wi-Fi and Bluetooth are now iPhone triggers in the editor (connect/disconnect, optional network/device name). Missed call stays Android-only.
- `scripts/make-shortcut.py <out> send|autoreply|charger|wifi|bluetooth` writes each shortcut with its trigger; sign with `shortcuts sign -m people-who-know-me` (the "anyone" mode hangs), import on the phone via the debug link `textfox://share-file/<file in Documents>` → Shortcuts, then Share → Copy iCloud Link. Read the copied link with `textfox://save-clipboard` (a Paste button; writes Documents/clip.txt). The shared links are the source of truth: the auto-reply's Sender/Content tokens were fixed by hand in the editor before sharing.
- **Send automatically** is now three numbered steps (Get, Switch it on in Shortcuts → Automation, Test). The guide sheet is "Auto-replies, charging, Wi-Fi and Bluetooth" with a Get button per shortcut.
- **Notification tap = edit first** (like Android): tapping a send notification (or its new Edit action) opens the waiting-text card; Send still goes straight to Messages.
- **How-to films** in the app (TextFox/Films, "Watch how" buttons): built by `docs/ios/films/make-films.sh` from `shots/` and `<film>.json` with `scripts/film-frame.swift` + ffmpeg. Phone shots were cropped so Lars' device name isn't shown. Sim shots come from `testFilmShots` (TEST_RUNNER_FILM_SHOTS=1, TEST_RUNNER_SHOT_DIR=…).
- The Mac's disk was nearly full (about 1 GB free); a clean-up of old Claude temp folders, node_modules/build folders in Documents/Claude Work and two stale automatiq copies freed 2.8 GB. The iOS simulators take 14 GB.

## Handoff (2026-11-30, evening)

**Lars' device:** an iPhone 13 on iOS 27.2.1 (the iPhone 8 note above is out of date). It's on the Mac's cable and in Developer Mode. Install with `bootstrap.sh --device`, then `xcrun devicectl device install app --device 00008110-000C4CA63C3A201E build/DerivedData/Build/Products/Debug-iphoneos/TextFox.app`. Installing over the app keeps its data. Never uninstall it.

**Automatic sending works on the phone.** "TextFox Send" (one shortcut, iOS 27 trigger "When I receive a notification from TextFox") only ran when started by hand because its **Automation switch was off**. Shared shortcuts arrive that way. It was turned on 2026-11-30 and Settings → Send automatically → **Test** passed. Show Compose Sheet was already off; Privacy has Allow Running When Locked plus Always Allow for TextFox and Messages. No real SMS has gone out automatically yet; the first planned send will show it (the log line says "Sent automatically by Shortcuts").

**Self-test (new):** the Test button plans an `autotest:` notification 20 s ahead. `GetDueMacrosIntent` notes `autoTestPassedAt` when one of those is delivered, and sends nothing for it. Apps can't read a shortcut's switches, so this is the only way to tell whether it starts by itself.

**Ready to send card (new):** tapping a waiting text opens `WaitingTextSheet` (ReviewViews.swift). It has an editable text, New AI suggestion (`AI.suggestion`, which works even when the macro's AI is off), Copy, Report, Skip, Save and Send. A saved or AI-picked text is marked `reviewed` on its log line, and Send then sends exactly that text. For AI macros, the first suggestion is fetched when the sheet opens and stored right away, so Gemini quota isn't spent again. UI test: `testWaitingTextCanBeEditedBeforeSending`. Debug link: `textfox://test-waiting/<name>`.

**Driving the real iPhone (remote control):** run `RemoteControlTests/testRemote` on the device with `TEST_RUNNER_REMOTE=phone`. Commands go into the runner's Documents folder over the cable: write `<n> <command>` to `Documents/cmd.txt` with `xcrun devicectl device copy to --device <id> --domain-type appDataContainer --domain-identifier app.kodekid.textfox.uitests.xctrunner`, then read `Documents/out.txt` and `<name>.png` back with `copy from`. Commands are `tree`, `tapxy x,y` (points), `tap <label>`, `press x,y` (opens context menus), `swipeup`/`swipedown`, `shot <name>`, `app <bundle id>` + `activate`, and `quit`. The Wi-Fi variant (`TEST_RUNNER_REMOTE_URL`) didn't reach the Mac. Every command can take up to a minute while the target app "waits to idle". **Never use `drag` to scroll in the Shortcuts editor: it moves actions (undo is bottom-left).** A screenshot whose name was used before can be a stale file from an earlier session, so check the clock in it. Only touch TextFox and its shortcut on Lars' phone.

**Open:**
1. The iCloud link in `sendShortcutURL` (AutomationViews.swift) is fine: the shortcut matches what's on the phone, and new users still have to switch Automation on, which the in-app checklist explains. Re-share it only if the shortcut changes.
2. ~~A first real automatic send on the phone, to be confirmed with Lars.~~ Done on 2026-12-02 (see the test results above).
3. A real Gemini call from the iPhone app (Lars' key, mind the free quota).
4. App Store Connect setup per APP-STORE.md, then TestFlight.
5. On port 8765 an old `python -m http.server` from 17 Nov is running (another session's site). It's not ours; leave it.

## First steps

1. Run `ios/scripts/bootstrap.sh`. It checks that Xcode is selected, set up and licensed and that XcodeGen is installed. It then generates the project, runs the core tests and builds the app and widget for the iOS Simulator. Fix whatever it reports before doing anything else.
2. If the simulator runtime is missing, run `xcodebuild -downloadPlatform iOS`. This is a large download on a slow connection, so ask Lars first.
3. Once the Team ID is in `Config/Signing.xcconfig`, run `ios/scripts/bootstrap.sh --device`. Then install it on Lars' iPhone with `xcrun devicectl device install app --device <id> build/DerivedData/Build/Products/Debug-iphoneos/TextFox.app`, using the id from `xcrun devicectl list devices`.
4. Start milestone 1 in PLAN.md: the proof. Build an App Intent that returns the expanded message, and a notification → `MFMessageComposeViewController` flow. Lars then sets up the Shortcuts automation on his phone.

## Rules (the same as the Android work)

- **No AI attribution anywhere.** No Co-Authored-By lines, no "Generated with", and no mention of AI tools in code, comments, commits or PRs.
- Commit as `larssolo <larssohl@gmail.com>` using the GIT_AUTHOR_* and GIT_COMMITTER_* env vars. Never change the git config.
- Merge only when Lars says merge, with `gh pr merge N --merge --delete-branch`.
- Lars writes in Danish, and he wants plain Danish without code in chat. The app UI is in English.
- Keep the iPhone's existing data and apps untouched. Never reset the phone or change its settings without asking.
