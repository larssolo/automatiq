# Opgave til Claude CLI: TextFox 1.10.0 til Google Play (4. forsøg)

## Baggrund
Google afviste den 5. dec. 2026 for tredje gang erklæringen for SMS og opkaldsliste (undtagelsen "Device automation") med samme tekst: appen svarer ikke til det erklærede formål, og videoen viser ikke funktionen. Videoen fra 2. dec. var teknisk i orden, så årsagen er appen og butikssiden:

- I Play-versionen kunne en indgående sms og et mistet opkald **kun** sende en sms. Det er en autosvar-app, ikke automatisering på tværs af systemet.
- Appen kaldte selv sms "The core of everything — without it nothing is sent" og bad om sms-tilladelsen som første trin i opsætningen. Googles politik (citeret i afvisningen) kræver, at tilladelser bliver bedt om i sammenhæng.
- Feature graphic og alle fem screenshots handler om sms ("Scheduled texts, auto-replies and missed-call messages", "Every message, accounted for", "AI writes it").

## Ændret i denne gren (`play-device-automation`)
Koden er bygget og testet i Claude i Chrome-sessionen: `compilePlayDebugKotlin`, `compileFullDebugKotlin`, `assemblePlayDebug` og 198 JVM-tests er grønne. **Den er ikke kørt på en telefon.**

- **Enhver udløser kan køre enhver handling.** Incoming SMS og Missed call har nu "DO THIS" og kan skifte lydprofil, vise en påmindelse eller kalde en webhook. Med sms-handlingen svarer de stadig afsenderen ("Reply by SMS"). Stilletid holder kun svarene tilbage; andre handlinger kører med det samme.
- **Sms-tilladelsen spørges i sammenhæng:** når man gemmer den første makro, der sender eller reagerer på en sms (appens forklaring → Androids dialog). Phone setup viser først sms-trinnet, når en sådan makro findes (`util/SmsAccess.kt`).
- **Bluetooth-udløser i Play-versionen** via `BluetoothTriggerReceiver` i manifestet (ingen foreground service). I `full` står den stille, fordi `TriggerMonitorService` allerede lytter.
- Onboarding og opsætning beskriver automatisering. Udløseren hedder "Incoming SMS" i editoren.
- Version 1.10.0 (versionCode 20).

## Dine opgaver
1. `./gradlew testPlayDebugUnitTest bundlePlayRelease` (upload-nøglen ligger hos Lars).
2. **Test på telefonen** — det er det, der ikke er gjort:
   - Opgradering oven på 1.9.9 med eksisterende makroer: alle makroer er uændrede, og et autosvar svarer stadig.
   - Frisk installation: onboarding og Phone setup beder **ikke** om sms. En makro med Sound mode kan gemmes uden sms-dialog.
   - Gem en makro med Send SMS: forklaring → Continue → Androids dialog → Allow → gemt. "Not now" → man bliver i editoren, intet gemt. Afvis i Androids dialog → gemt, og Phone setup viser sms-trinnet som åbent.
   - Incoming SMS + Sound mode: lydprofilen skifter, og der sendes ikke noget svar. Med stilletid slået til kører handlingen straks, mens et sms-svar venter.
   - Missed call + Reminder: påmindelsen kommer. Missed call + Reply by SMS: virker som før.
   - Bluetooth: vælg en parret enhed (Android beder om "Enheder i nærheden"), forbind og afbryd. Makroen kører én gang, også når appen er swipet væk, og efter genstart.
   - `full`-flavoren: en Bluetooth-makro kører én gang, ikke to.
   - Sound mode → Normal, mens telefonen står på Forstyr ikke, fejler uden adgang til Forstyr ikke. Editoren viser kun adgangskortet for Silent og DND. Vurder, om kortet skal vises for alle lydprofiler.
3. **Video:** følg `SHOTLIST.md` og `captions.tsv`.
4. **Butiksgrafik** (skabelonerne ligger hos Lars i `~/Downloads/automatiq-store/`): lav feature graphic og screenshots om med teksterne i `docs/play-console.md` afsnit 2, og tag nye skærmbilleder fra 1.10.0. Ingen af dem må have sms som hovedbudskab.
5. Aflevér til Lars: `.aab`, videoen, feature graphic og screenshots.

## Bagefter
Lars uploader videoen til YouTube (Unlisted) og vedhæfter `.aab` og grafik i chatten med Claude i Chrome. Den lægger butikstekst (`store/listing/`), grafik, erklæring og udgivelse ind i Play Console og sender til gennemgang.

## Regler
- Videoen og skærmbillederne skal vise den ægte app. Ingen montage eller mockups.
- Rør ikke Play Console, og slet ingen YouTube-videoer.
- Kun fiktive 555-numre og ingen af Lars' rigtige kontakter eller beskeder i billedet.
