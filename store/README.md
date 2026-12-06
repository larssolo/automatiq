# Google Play store assets

| File | Play Console field | Size |
|---|---|---|
| `icon-512.png` | App icon | 512×512 |
| `feature-1024x500.png` | Feature graphic | 1024×500 |
| `logo/textfox-icon.svg`, `logo/textfox-tile.svg` | Vector masters of the fox logo (full-bleed and rounded tile) | — |
| `screenshots/01-autopilot.jpg` … `05-log.jpg` | Phone screenshots (in this order) | 1080×1920 |
| `screenshots/da/01-autopilot.jpg` | Danish screenshot 1 (da-DK listing): same capture, caption "Din telefon på autopilot." / "Udløsere, du vælger. Handlinger, telefonen selv udfører." | 1080×1920 |

The screenshots (redone for 1.10.0, 5 Dec 2026) are real captures of the `play` release build on an Android 16 emulator (Pixel 7) with fictional macros and 555 numbers, framed with the captions from `docs/play-console.md` section 2: 01 the macro list with Night mode (sound) first, then reminder, webhook, Bluetooth and the call macros, 02 the five triggers, 03 Sound mode as the action, 04 the in-app call-log explanation, 05 the log. None of them has texting as the main message; the feature graphic follows the same copy.

## Videos (not in git — too large)

Recorded on the same emulator; kept locally in `~/Downloads/automatiq-store/videos/`. Upload to YouTube (unlisted) or Google Drive and paste the link where Play Console asks:

| File | Use | Length |
|---|---|---|
| `TextFox-1.10.0-declaration-video.mp4` | **SMS/Call Log declaration for 1.10.0 (versionCode 20), shot list v3 in `docs/declaration-video/SHOTLIST.md`, 1080×1920, 30 fps, captions from `captions.tsv`.** Raw recording: `TextFox-1.10.0-declaration-raw.mp4` | 5:45 |
| `declaration-device-automation.mp4` | **SMS/Call Log declaration (use this one), `play` 1.8 (versionCode 9), 1080×1920 9:16, 30 fps:** the macro list → SMS permission in Phone setup → the user's "Out of office" trigger and reply → an incoming SMS fires the auto-reply, shown sent in Messages → the call-log/phone permission dialogs when opening "Missed call text-back" → a missed call texts the caller back (notification + Messages) → Pills / Ping / Quiet mode run other parts of the OS → Log with every run SUCCESS and both SMS "Delivered" | 53 s |
| `../old/pre-textfox/` | The same videos and graphics with the Automatiq name. Not used | |
| `declaration-device-automation-v1.mp4` | Old version (no permission dialogs, no editor for the SMS macros). Not used | 43 s |
| `intro-guide.mp4` | Intro guide from the `play` 1.8 build (no location trigger). Promo / store listing video, or for sharing | 37 s |
