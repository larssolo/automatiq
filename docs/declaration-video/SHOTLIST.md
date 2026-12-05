# Erklæringsvideo v3 — skudliste (TextFox 1.10.0, play-flavor)

**Hvorfor en ny video:** Google har afvist tre gange med samme begrundelse. De to første videoer viste ikke tilladelserne. Den tredje viste dem, men kun sms → sms og mistet opkald → sms, og de øvrige handlinger blev kørt i hånden. Undtagelsen "Device automation" kræver, at appen automatiserer handlinger **på tværs af flere dele af systemet ud fra udløsere, brugeren sætter**. Det skal anmelderen kunne se: en sms, der skifter lydprofil; et klokkeslæt, der slår Forstyr ikke til; et klokkeslæt, der sender en sms; et mistet opkald, der giver en påmindelse.

Ca. 2:15, 1080×1920, engelsk tekst, ingen musemarkør, kun fiktive 555-numre.

## Før optagelse
1. Byg og installér **1.10.0 (versionCode 20)** af `play`-flavoren på en **frisk** emulator (Pixel, Android 16). Afinstallér først, så ingen tilladelser er givet.
2. Gå onboarding igennem, og giv notifikationer, præcise alarmer og batteri. **Giv ikke sms-tilladelse** — den skal komme i videoen.
3. Slå "Vis berøringer" til. Åbn Messages én gang.
4. Opret disse makroer på forhånd (alle uden sms, så sms-dialogen ikke er brugt endnu):
   - **Night mode** — Scheduled → Sound mode → Do Not Disturb on (giv adgang til Forstyr ikke)
   - **Pills** — Scheduled 20:00 → Reminder
   - **Garage** — Manual → Webhook GET https://example.com
5. Optag: `adb shell screenrecord --size 1080x1920 --bit-rate 12M /sdcard/raw.mp4` (maks 3 min pr. fil; optag i to dele, hvis det kniber).
6. Kommandoer: sms ind `adb emu sms send 5550144 "RING"` · mistet opkald `adb emu gsm call 5550188`, vent 6 sek, `adb emu gsm cancel 5550188` · sæt telefonen på vibration med lydstyrkeknappen før scene 4.

## Optagelse — hold hver forklaring og hver systemdialog stille i 5–6 sek
| # | Vis | Cirka tid |
|---|---|---|
| 1 | Makrolisten med Night mode, Pills og Garage | 0–6 |
| 2 | **+ New macro** → navn "Find my phone" → WHEN: **Incoming SMS**, nøgleord `RING` → DO THIS: **Sound mode → Normal**. Rul roligt, så både WHEN og DO THIS ses | 6–22 |
| 3 | Tryk **Save** → appens forklaring om sms (læsbar) → Continue → Androids dialog → Allow | 22–34 |
| 4 | Telefonen står på vibration (ikon i statuslinjen). Sms'en "RING" kommer ind → ikonet forsvinder / lydpanelet viser Ring | 34–48 |
| 5 | Åbn **Night mode**, sæt tiden til næste minut, Save → vent → Forstyr ikke-ikonet dukker op i statuslinjen | 48–64 |
| 6 | **+ New macro** "On my way": WHEN Scheduled (næste minut) → DO THIS **Send SMS** til 555-0144, tekst "On my way" → Save → notifikationen "Sent" → Messages-tråden med beskeden | 64–82 |
| 7 | **+ New macro** "Call back": WHEN **Missed call** → appens forklaring om opkaldsliste (læsbar) → Continue → Androids dialoger → Allow → DO THIS **Reminder** "Call them back" → Save. Opret også "Missed call text-back" (Missed call → Reply by SMS) | 82–96 |
| 8 | Mistet opkald fra 555-0188 → påmindelsen i notifikationspanelet + "Sent: Missed call text-back" → Messages-tråden | 96–116 |
| 9 | Kør **Garage** med ét tryk → snackbar "Running — Garage" | 116–126 |
| 10 | Log-fanen: Sound → Normal, Do Not Disturb on, On my way (Delivered), Reminder, text-back (Delivered), GET example.com → 200 | 126–136 |

Har du Lars' telefon og et par Bluetooth-høretelefoner ved hånden, så optag gerne en ekstra scene: Bluetooth forbinder → en makro kører. Den er ikke et krav.

## Billedtekster
`captions.tsv` har tider og tekster. Ret tiderne til optagelsen, derefter:
`./caption.sh raw.mp4 captions.tsv declaration-video.mp4` (kræver ffmpeg med drawtext; Homebrews `ffmpeg` har det ikke, så kør med `PATH=/opt/homebrew/opt/ffmpeg-full/bin:$PATH`).

Optaget 6. dec. 2026 (5:45): emulatorens statuslinje viser ikke vibrationsikonet, så scene 4 viser lydpanelet før og efter sms'en (vibration → ring). Billedteksten løftes ca. 2 sek. omkring hvert tryk på Save, fordi den ellers dækker knappen.

## YouTube
Titel: `TextFox 1.10.0 - Device automation: SMS & Call Log permission demo` · **Unlisted** · "No, it's not made for kids". Vent til HD er færdigbehandlet, før linket bruges.

## Play Console → Appindhold → SMS og opkaldshistorik
- Vejledning til gennemgangen: `review-notes.txt` (under 500 tegn).
- Video: det nye link. Behold "Automatisering af enhed".
