# Ny erklæringsvideo — skudliste (TextFox 1.9.9, play-flavor)

Mål: en video, der lader Google-anmelderen *se* hver tilladelse blive forklaret, bedt om og brugt. Ca. 100 sek, 1080×1920, engelsk tekst, ingen musemarkør.

## Før optagelse
1. Byg/installér **1.9.9 (versionCode 19)** af `play`-flavoren på en **frisk** emulator (Pixel, Android 16) — afinstallér først, så ingen tilladelser er givet.
2. Slå "Vis berøringer" til (Developer options), så tryk kan ses.
3. Brug fiktive 555-numre. Åbn Messages én gang, så tråden findes.
4. Optag: `adb shell screenrecord --size 1080x1920 --bit-rate 12M /sdcard/raw.mp4` (maks 3 min), hent med `adb pull`.
5. Indgående SMS: `adb emu sms send 5550144 "Hi! Are you free for lunch tomorrow?"` — mistet opkald: `adb emu gsm call 5550188`, vent 6 sek, `adb emu gsm cancel 5550188`.

## Optagelse — hold hver forklaring og dialog stille i mindst 5–6 sek
| # | Vis | Cirka tid |
|---|---|---|
| 1 | Makrolisten (6 makroer) | 0–5 |
| 2 | Phone setup → tryk på "Send & receive SMS" → **forklaringsskærmen, læsbar** → Continue → systemdialogen → Allow | 5–21 |
| 3 | Åbn "Out of office": WHEN (indgående SMS, afsender/nøgleord) og REPLY-teksten | 21–31 |
| 4 | Send SMS ind → notifikation → åbn Messages-tråden, hvor svaret står som sendt | 31–43 |
| 5 | Ny/åbn "Missed call text-back" → **forklaringsskærmen om opkaldslog, læsbar** → Continue | 43–53 |
| 6 | Systemdialogerne for telefon og opkaldslog → Allow | 53–61 |
| 7 | Mistet opkald → notifikation "Sent: Missed call text-back" → Messages-tråden | 61–73 |
| 8 | Kør Quiet mode (lyd/DND), Pills (påmindelse), Ping (webhook) fra listen | 73–87 |
| 9 | Log-fanen: alle kørsler SUCCESS, "Delivered" | 87–99 |

## Billedtekster
`captions.tsv` har tider og tekster. Ret tiderne til din optagelse, derefter:
`./caption.sh raw.mp4 captions.tsv declaration-video.mp4` (kræver ffmpeg).

## YouTube
Titel: `TextFox — SMS & Call Log permission demo (Device automation)` · **Unlisted** · "No, it's not made for kids" · vent til HD er færdigbehandlet, før linket bruges.

## Play Console → Appindhold → SMS og opkaldshistorik
- Vejledning til gennemgangen: indsæt `review-notes.txt` (under 500 tegn).
- Video: nyt link. Behold "Automatisering af enhed".
- Upload 1.9.9 til et spor **før** du sender, så anmelderen ser samme version som videoen.
