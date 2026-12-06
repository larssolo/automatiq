# TextFox til iPhone: App Store

Sidst opdateret 3. december 2026. Det her er det, der skal gøres i App Store Connect, og teksterne der skal ind.

## Status (3. december 2026)

Appen er oprettet i App Store Connect under navnet **TextFox**. Apple ID'et er 6838885607, bundle-id'et er app.kodekid.textfox, og SKU'en er textfox-ios.

**Udfyldt:**
- Undertitel, kategorier (Productivity og Utilities) samt promotional text, beskrivelse, nøgleord, support- og marketing-URL og copyright.
- Noter til App Review. "Sign-in required" er slået fra.
- Fem screenshots i den krævede 6,3"-størrelse og i den valgfrie 6,9"-størrelse.
- Prisen er Free, og appen er tilgængelig i alle 175 lande. Den er slået fra på Mac og Vision Pro.
- TestFlight: den interne gruppe "Team" har Lars som tester og automatisk udrulning. Build 2 var klar den 3. december 2026.
- De tre køb er oprettet med navn, beskrivelse, alle lande, pris, review-screenshot og note: `textfox_trial` til 0 USD, `textfox_unlock` til 6,99 USD og `textfox_unlock_earlybird` til 3,49 USD.

**Mangler, og det skal Lars selv gøre (det er erklæringer eller kræver login):**
1. ~~Xcode-login~~ Gjort. Build 2 af 1.0 blev sendt op den 3. december 2026, og build 3 (med den guidede opsætning af automatisk afsendelse, rettelserne fra 5. december og Time Sensitive Notifications) den 6. december 2026. Build 1 blev afvist ved kontrollen, fordi appen var markeret som iPad-app med kun stående skærm; den er nu kun til iPhone.
2. Business: opdater legal entity, underskriv **Paid Apps Agreement**, og udfyld bank og skat. Uden den viser StoreKit ingen køb, heller ikke i TestFlight og sandbox.
3. Business: oplys trader-status til EU (DSA). Ellers bliver appen ikke vist i EU.
4. App Information: Content Rights og Age Ratings.
5. App Privacy: se afsnit 3 nedenfor.
6. Version 1.0 → App Review Information: kontaktperson med telefonnummer.

## Gennemgang 5. december 2026 (før TestFlight-build 3)

Koden er læst igennem, og kernepakken `TextFoxCore` er bygget og testet (52 tests grønne). Selve appen kan kun bygges i Xcode, så byg og prøv den på telefonen, før den sendes op.

**Rettet:**
- `Macro.replyMacro` svarer nu kun med makroer, hvis handling er en sms. Android 1.10.0 lader en indgående sms vise en påmindelse eller kalde en webhook; uden rettelsen ville sådan en makro fra en backup få sin tekst sendt som autosvar.
- Privacy manifestet oplyser nu "Other User Content" (AI-rapporterne), så det svarer til privatlivsetiketten i afsnit 3.
- Appen har fået capability'en **Time Sensitive Notifications**. Notifikationerne var allerede markeret time-sensitive i koden, men uden capability'en leverer iOS dem som almindelige, og så bliver de holdt tilbage af Fokus. Hvis arkivet fejler på signering, så slå capability'en til for App ID'et (automatisk signering gør det normalt selv).

**Ikke rettet — skal du tage stilling til:**
- **Early bird-koden (TEXTFOX50) er en risiko ved Apples gennemgang.** Retningslinje 3.1.1 forbyder egne mekanismer til at låse køb op, og et kodefelt i appen bliver ofte afvist, selv om købet går gennem StoreKit. Det sikre valg er Apples egne tilbudskoder (offer codes) i App Store Connect og ingen kodefelt i appen. Tjek, om tilbudskoder kan bruges til engangskøb på din konto.
- En makro fra Android med "indgående sms → påmindelse/webhook" kører ikke på iPhone. Åbner og gemmer man den i iPhone-editoren, bliver den til et sms-autosvar. Det rammer kun backups fra Android 1.10.0 eller nyere.
- `NSLocationAlwaysAndWhenInUseUsageDescription` står i Info.plist, men appen beder kun om "When In Use". Den kan blive stående; Apple kan spørge til den.

## 1. Opret appen

App Store Connect → Apps → **+** → New App:

- Platform: iOS
- Name: **TextFox** (det fik vi; højst 30 tegn)
- Primary language: English (U.S.)
- Bundle ID: **app.kodekid.textfox** (vælg det på listen; Xcode opretter det første gang appen bygges signeret)
- SKU: `textfox-ios`

## 2. Køb (In-App Purchases)

Features → In-App Purchases → **+**. Alle tre er **Non-Consumable**:

| Product ID | Reference name | Pris | Visningsnavn / beskrivelse |
|---|---|---|---|
| `textfox_trial` | 30-Day Free Trial | **Free** (0) | "30-Day Free Trial" / "Try every TextFox feature free for 30 days." |
| `textfox_unlock` | Unlock TextFox | 6,99 USD (nærmeste pristrin til 7 USD) | "Unlock TextFox" / "Unlock TextFox once. No subscription." |
| `textfox_unlock_earlybird` | Unlock TextFox Early Bird | 3,49 USD | "Unlock TextFox (early bird)" / "Unlock TextFox once, early-bird price." |

- Apples regel (3.1.1): en prøveperiode før et engangskøb skal være et gratis køb, der hedder noget med "Trial". Derfor `textfox_trial`.
- Early-bird-varen vises kun, når man har tastet koden **TEXTFOX50** i appen (samme kode som på Android).
- Hvert køb skal have et screenshot af købsskærmen til Apples gennemgang (brug simulatoren: Indstillinger → TextFox → Unlock).

## 3. App-oplysninger

- Category: **Productivity** (sekundær: Utilities)
- Age rating: 4+ (ingen af spørgsmålene er ja)
- Price: Free (købene står for betalingen)
- Support URL: https://textfox.app
- Marketing URL: https://textfox.app
- Privacy Policy URL: https://textfox.app/privacy.html (findes på hjemmesiden; tjek at den også nævner iPhone)
- Copyright: 2026 Lars Sohl

### App Privacy (privatlivsetiketten)

Svar: **Data Collected**, men kun én type: **User Content → Other User Content**.
- Det kommer fra knappen **Report** ved en AI-tekst. Rapporten indeholder AI-teksten, grunden og en valgfri note, og den gemmes hos os i Neon i op til 12 måneder. Den er frivillig og anonym.
- Formål: App Functionality. Den er ikke knyttet til brugerens identitet og bruges ikke til tracking.
- Alt andet bliver på telefonen: makroer, log og indstillinger.
- AI-tekst går direkte fra telefonen til Google med brugerens egen nøgle, og kun hvis brugeren har slået "Allow AI" til. Den går ikke gennem os.
- Appen har et privacy manifest (ingen tracking).
- Privatlivspolitikken (docs/privacy.md → textfox.app/privacy.html) har et afsnit om iPhone-appen siden 3. december 2026.

## 4. Tekster (engelsk)

**Subtitle (30):** Scheduled texts & auto-replies

**Promotional text (170):** Write a text once — TextFox has it ready on time, every time. Weekdays, every other week, random days, AI rewrites and auto-replies. Free for 30 days.

**Keywords (100):** sms,schedule,text,message,reminder,auto reply,later,timer,shortcuts,automation,ai,birthday,send

**Description:**

> TextFox puts your regular texts on autopilot.
>
> Good morning to Mom on weekdays. "Bedtime in 15 minutes" every other week. A reminder to take your vitamins. Write the message once, pick when, and TextFox has it ready at the right time — every time.
>
> ONE TAP TO SEND
> At the send time you get a notification with the finished message: recipients, date, weekday and names filled in. Tap Send and it's gone.
>
> NO TAP AT ALL
> Add the TextFox Send shortcut once and switch it on. From then on it starts by itself with every TextFox notification and sends the message — scheduled texts and arrivals alike (iOS 27). Auto-replies work through a Shortcuts automation too; the guide in the app shows how.
>
> SCHEDULE IT YOUR WAY
> • Weekdays, weekends or any days you pick
> • Every 2, 3 or 4 weeks
> • Only some of the days, picked at random each week
> • A slightly different time each day
> • Once on a date, or until an end date
>
> AI THAT SOUNDS LIKE YOU
> With your own free Google Gemini key, every send can be a fresh rewrite so it never reads the same twice — and auto-replies can answer in your words. No AI fees, no account, no server.
>
> AND MORE
> • Auto-replies for texts from a person or with a word
> • Messages when you arrive at or leave a place
> • Variables: date, time, weekday, name
> • Folders, colours, search and a log of everything sent
> • Home-screen widget: send a macro with one tap
> • Moves your macros from TextFox on Android (same backup file)
>
> FAIR PRICING
> Free for 30 days. Then unlock TextFox once — no subscription.

**What's New (1.0):** The first version of TextFox for iPhone.

## 5. Screenshots

Billederne ligger i `docs/ios/screenshots/`: 6,9" (1320 × 2868) øverst og den krævede 6,3"-størrelse (1206 × 2622) i `6.3-inch/`. Købsskærmene til review hedder `iap-*.png`. Lav dem alle igen med `ios/scripts/screenshots.sh`. Scriptet bruger demo-makroerne og et rent statusfelt kl. 9:41, og simulatoren skal stå på engelsk (US), ellers står klokken som 09.41. App Store Connect kræver 6,3" ("iPhone with Dynamic Island, medium display"); 6,9" er valgfri.

1. Makrolisten med mapper
2. Editoren (hvornår: tid, ugedage, næste afsendelse)
3. Beskeden med variabler og AI-variation
4. Widgets
5. Guiden til Genveje

## 6. Noter til Apples gennemgang (App Review Information)

> TextFox never sends texts in the background. At a scheduled time it shows a local notification; tapping Send opens the system message composer pre-filled, and the user sends it. For fully automatic sending the app offers App Intents ("Get Due TextFox Macros", "Get TextFox Message", "Get TextFox Recipients", "Get TextFox Auto-Reply", "Get TextFox Trigger Macros"). The user adds a shared shortcut, "TextFox Send", whose iOS 27 notification automation runs these with Shortcuts' own Send Message action when a TextFox notification arrives; the user switches the automation on themselves (Settings → Send automatically explains it). On older iOS versions the same shortcut runs from Time of Day automations the user creates. Auto-replies, charging, Wi-Fi and Bluetooth macros work the same way through their own shared shortcuts (TextFox Auto-Reply, Charger, Wi-Fi, Bluetooth), each switched on by the user; short how-to films in the app show the steps.
>
> To test: open the app, go through the short intro, tap "Start 30-day free trial", then long-press any macro → Send now. No login is needed. AI features need a free Google Gemini API key and are optional.

Kontakt: Lars Sohl, hello@textfox.app.

## 7. Bygge og sende ind

1. Sæt iPhonen til (Udviklertilstand til) og kør `ios/scripts/bootstrap.sh --device` én gang. Så opretter Xcode App ID'erne, App Group'en og certifikaterne i din konto.
2. Byg arkivet: `xcodebuild archive` med Release, `generic/platform=iOS` og `-allowProvisioningUpdates`. Send det op med `xcodebuild -exportArchive`, hvor eksportindstillingerne har method `app-store-connect` og destination `upload`. Begge dele kræver, at Xcode er logget ind. Hæv `CURRENT_PROJECT_VERSION` i `ios/project.yml` for hvert nyt build.
3. I App Store Connect: TestFlight → tilføj dig selv som tester, og prøv appen på telefonen.
4. Når alt virker: udfyld afsnit 3–6, vælg buildet under version 1.0, og tryk **Submit for Review**.
