# Play Console — udfyldningsguide for TextFox

Udkast til alt, der skal udfyldes i Play Console for `app.kodekid.automatiq`. Tekster i kodeblokke er klar til at kopiere ind (engelsk, som appen). Punkter markeret **⚠ Beslut** kræver dit valg, før de sendes ind.

> Google ændrer formularerne løbende. Brug teksterne som udgangspunkt, og læs feltet i konsollen, før du indsætter.

---

## 0. Før du starter

- [x] **Privatlivspolitik online.** Online på `https://www.textfox.app/privacy`. Siden bygges fra `docs/privacy.md` (`python3 website/build.py`), så ret kun den fil. Den gamle kopi på `https://larssolo.github.io/automatiq-privacy/` skal pege hertil eller fjernes.
- [x] Pladsholderne i `docs/privacy.md` er udfyldt (Lars Sohl, founder of kodekid.app · hello@textfox.app).
- [x] Rapporter slettes senest efter 12 måneder (besluttet). Husk oprydning i Neon: `DELETE FROM ai_reports WHERE created_at < now() - interval '12 months'`.
- [ ] Upload-nøglen er sikkerhedskopieret (`~/.android/automatiq-upload.jks` + `keystore.properties`).
- [ ] Byg: `./gradlew bundlePlayRelease` → `app/build/outputs/bundle/playRelease/app-play-release.aab`.
- [ ] Slå **Play App Signing** til, når du opretter appen (standard).

---

## 1. Opret appen

| Felt | Værdi |
|---|---|
| App name | `TextFox: Phone Automation` (maks 30 tegn). Dansk: `TextFox: Telefonautomatik` |
| Default language | English (United States) |
| App or game | App |
| Free or paid | Free |

---

## 2. Butiksside (Main store listing)

Teksterne ligger i `store/listing/en-US.txt` og `store/listing/da-DK.txt` (titel, kort og fuld beskrivelse). De er skrevet om den 5. dec. 2026: butikssiden skal vise en automatiseringsapp, hvor sms er én af flere handlinger, og den har et afsnit, der forklarer hver tilladelse.

**Grafik — skal laves om til 1.10.0.** De gamle billeder handlede kun om sms og var en del af grunden til afvisningerne.

Feature graphic 1024×500:
- Overskrift: `Your phone, on autopilot.` (uændret)
- Undertekst: `Pick a trigger. Pick an action. TextFox runs it — sound mode, reminders, smart home and texts.`
- De tre bobler: `22:00 → Do Not Disturb` · `Text "RING" → sound on` · `Car connects → "On my way"`
- Piller: `on-device` · `no account` · `no ads`

Screenshots 1080×1920 (rigtige skærmbilleder fra 1.10.0, i denne rækkefølge):

| # | Kicker | Overskrift | Undertekst | Skærmbillede |
|---|---|---|---|---|
| 1 | `> textfox` | Your phone, on autopilot. | Triggers you choose. Actions your phone runs on its own. | Makrolisten med makroer af forskellig slags (lyd, påmindelse, webhook, sms) |
| 2 | `// triggers` | Pick a trigger. | A time, one tap, Bluetooth, an incoming text or a missed call. | Editoren: WHEN med alle fem udløsere |
| 3 | `// actions` | Pick what it does. | Sound mode, Do Not Disturb, reminders, smart-home calls or a text. | Editoren: DO THIS med Sound mode valgt |
| 4 | `// permissions` | Asks only for what a macro needs. | And explains why first. | Appens forklaring om sms eller opkaldsliste |
| 5 | `// log` | Everything it did, in one log. | Every run with its result. | Loggen med kørsler af forskellig slags |

**Kategori:** Tools · **Kontakt-e-mail:** `hello@textfox.app` · **Privatlivspolitik:** URL fra afsnit 0.

---

## 3. App content

### 3.1 Privacy policy
URL fra afsnit 0.

### 3.2 Ads
`No, my app does not contain ads.`

### 3.3 App access
`All functionality is available without special access.` (ingen login). AI kræver brugerens egen nøgle — nævn det:
```
No login is required. AI features are optional and use the user's own free Google Gemini API key (created at aistudio.google.com/apikey); all other features work without it.
```

### 3.4 Content rating (IARC-spørgeskema)
Kategori **Utility / Productivity**. Svar *nej* til vold, sex, sprog, stoffer, gambling. *Brugerinteraktion:* appen sender SMS'er, men har ingen deling/chat mellem brugere i appen. Forventet resultat: Everyone / PEGI 3.

### 3.5 Target audience
Vælg **18+** (eller 13+). Ikke rettet mod børn.

### 3.6 Data safety

**Indsamler/deler appen data?** Ja.
**Krypteres al data under overførsel?** Ja (HTTPS).
**Kan brugere anmode om sletning?** Ja (via kontakt-e-mail, se politikken afsnit 6).

| Datatype | Indsamlet | Delt | Valgfri | Formål | Kommentar |
|---|---|---|---|---|---|
| **Messages → SMS or MMS** | Ja | Ja (Google, Gemini API) | Ja | App functionality | Kun ved AI-svar: teksten i den indgående SMS sendes til Gemini med brugerens egen nøgle |
| **App activity → Other user-generated content** | Ja | Nej | Ja | App functionality *(forbedring af AI-filtre)* | AI-rapporter: den rapporterede AI-tekst, årsag og valgfri note |
| Location | Nej | — | — | — | Play-versionen har ingen lokation |
| Contacts | Nej | — | — | — | Læses kun på telefonen |
| Phone numbers / call logs | Nej | — | — | — | Bruges kun på telefonen |

**Webhook-handlingen:** sender en forespørgsel til en adresse, brugeren selv indtaster, med en tekst brugeren selv skriver. Det er brugerstyret overførsel til brugerens egen tjeneste og ikke indsamling hos dig. Hvis du vil være på den sikre side, kan du angive *App activity → Other user-generated content* som "delt, valgfri, brugerstyret".

**Ingen** data behandles ephemeralt hos dig; rapporter gemmes. Gemini-data "deles" fordi teksten sendes til en tredjepart (Google).

### 3.7 Government apps / Financial features / Health
Nej til alle.

---

## 4. Tilladelseserklæringer (Permissions declaration form)

### 4.1 SMS og opkaldslog (`SEND_SMS`, `RECEIVE_SMS`, `READ_CALL_LOG`)

Appen er ikke standard-SMS-app. Vælg undtagelsen **Device automation**. Googles ordlyd: *"apps that enable the user to automate repetitive actions across multiple areas of the OS, based on one or more conditions (triggers) set by the user"* — teksten nedenfor er skrevet til netop den formulering.

**Vejledning til gennemgangen** (maks 500 tegn): `docs/declaration-video/review-notes.txt`.

**Video:** `docs/declaration-video/SHOTLIST.md` (v3, optaget på 1.10.0). Den viser en sms, der skifter lydprofil, et klokkeslæt, der slår Forstyr ikke til, et klokkeslæt, der sender en sms, og et mistet opkald, der giver en påmindelse og et sms-svar. De tidligere videoer er afvist: 22. nov. (viste ikke tilladelserne), 2. dec. (360p, ingen forklaring i appen) og 5. dec. (viste kun sms → sms).

**Historik:** se `docs/declaration-video/CLAUDE-CLI.md` for, hvad der blev ændret i appen efter den tredje afvisning.

### 4.2 Foreground service
**Ikke relevant for Play-versionen.** Opladning- og Wi-Fi-triggerne (og tjenesten bag dem) er kun med i den delbare APK. Bluetooth-triggeren er med i Play fra 1.10.0, men bruger en manifest-receiver og ingen tjeneste. Play-bundlen har ingen foreground service-type at erklære.

### 4.3 Exact alarms (`SCHEDULE_EXACT_ALARM`)
Hvis konsollen spørger:
```
Scheduled macros send a user-set message at an exact user-set time (e.g. 08:30). The user grants this in Android's "Alarms & reminders" setting from the in-app setup; without it the app falls back to inexact alarms.
```

### 4.4 Batterioptimering (`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`)
Ingen formular, men brugen skal holde politikken (Task automation app). Begrundelse ved review:
```
Core function is running user-scheduled automated actions (sound mode, reminders, webhooks and SMS at user-set times and on user-set conditions). Doze and App Standby would delay or drop them.
```

---

## 5. Test før produktion (ny personlig konto)

- [ ] Opret **Closed testing**-spor og upload `.aab`.
- [ ] Tilføj mindst **12 testere** (e-mail-liste eller Google-gruppe), som skal være tilmeldt **14 dage i træk**.
- [ ] Testerne installerer via opt-in-linket og bruger appen.
- [ ] Efter 14 dage: ansøg om produktionsadgang (spørgsmål om testen og appen).

## 6. Første produktionsudgivelse

- [ ] Release name: `1.9.2` (versionCode 12), med det nye ræve-ikon (også i notifikationerne), widget-kortet i Settings og rettelsen af setup-banneret. Appen hedder nu TextFox; pakkenavnet `app.kodekid.automatiq` er uændret, så det er en almindelig opdatering. Ret også App name, app-ikonet (`store/icon-512.png`) og feature graphic under Main store listing.
- [ ] Release notes:
```
First Play Store release of TextFox.
• Scheduled, one-tap, auto-reply and missed-call SMS macros
• See when each scheduled macro runs next
• Add a macro as a one-tap button on your home screen, straight from Settings
• Guided phone setup for reliable background sending
• Optional AI (Google Gemini) with approval mode and in-app reporting
```
