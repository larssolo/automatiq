---
title: TextFox — Privacy Policy
---

# TextFox — Privacy Policy

_Last updated: 3 December 2026_

TextFox ("the app") is an automation app for Android and iPhone, published by Lars Sohl, founder of kodekid.app ("we"). This policy explains what data the app uses, what leaves your phone, and why. Sections 1 and 2 describe the Android app; section 2.6 describes how the iPhone app differs.

**In short:** TextFox works on your phone. There is no account, no server of ours that stores your messages, no ads and no analytics. Data leaves your phone only in cases you set up yourself: when you use an **AI feature** (sent to Google's Gemini API with your own key), when you **report an AI-written text** to us, and when a macro **calls a web address** you entered. If you buy TextFox, the purchase is handled by **Google Play** or the **App Store**; we never see your payment details.

## 1. Data the app uses on your phone (Android)

To do its job, the app reads and stores the following **only on your device**:

| Data | Why |
|---|---|
| Your macros (names, messages, recipient phone numbers, schedules, settings) | To send the messages you set up. Stored in the app's private database. |
| Incoming SMS messages | To match auto-reply macros (sender / keyword) and reply to them. Messages are not stored, except a short preview of what the app itself sent, in the app's log. |
| Phone state and call log | To detect a missed or declined call and text the caller back (missed-call macros). |
| Contacts | To show contact names for recipient numbers and personalise messages (`{modtager}`). Contacts are read on the device and never uploaded. |
| Bluetooth and Wi-Fi state, charging state | For device-state triggers (e.g. "when my car's Bluetooth connects"). |
| Sound mode and Do Not Disturb access | For the "change sound mode" action, which switches your phone to Normal, Vibrate, Silent or Do Not Disturb when a macro runs. |
| Notifications, exact alarms, battery-optimisation exemption | So scheduled messages are sent on time and you can see/approve what was sent. |
| Free-trial start date and whether TextFox is unlocked | To count the 30-day free trial and remember a purchase. |

None of this is sent to us.

**Android backup.** If you have Android backup turned on, Android may include the app's data (your macros and settings) in **your own** Google backup, encrypted by Android. Your Gemini API key and AI settings are excluded from this backup. We have no access to your Android backup.

**Export/Import.** The app can export a backup file of your macros at your request. That file is saved wherever you choose. Your API key is only included if you explicitly turn that option on.

## 2. Data that leaves your phone

### 2.1 AI features — Google Gemini (optional)

AI features are off until you add your own Gemini API key **and** agree to an in-app notice. When you use them, the app sends text directly from your phone to Google's Gemini API:

- **AI auto-replies:** the text of the incoming SMS you are replying to, and your optional instruction.
- **AI variations:** your macro's message, and your optional instruction.
- **AI compose:** the description you type.

Phone numbers and contact names are **not** sent. The request goes directly to Google using **your** API key — it does not pass through us, and we never see it. Google processes it under the [Gemini API Additional Terms of Service](https://ai.google.dev/gemini-api/terms) and [Google's Privacy Policy](https://policies.google.com/privacy). You can stop at any time by removing your key in **Settings → AI**.

### 2.2 Reporting an AI-written text (optional)

If an AI-written text is offensive, harmful or wrong, you can tap **Report**. The app then sends us:

- the AI-written text you reported,
- the reason you picked and your optional note,
- the AI model name and the app version.

No phone numbers, contact names or incoming messages are included, and no identifier of you or your device. Reports are stored in a database hosted by Neon (EU, Frankfurt) and used only to improve the app's AI safeguards. They are deleted when no longer needed, and at the latest after 12 months. If a report can't be sent right away, the app keeps it on your phone and retries automatically.

### 2.3 Web addresses you set up (optional)

If you create a macro with the **"call a web address"** action, the app sends a request to the URL you entered — including any text you wrote for it — when the macro runs. It goes directly from your phone to that address; we never receive it. What happens to it there is up to whoever runs that address (for example your own smart-home system).

### 2.4 Purchases — Google Play

TextFox is free for 30 days. After that, a one-time in-app purchase unlocks it. The purchase is made and paid for entirely through **Google Play**, under [Google Play's Terms of Service](https://play.google.com/about/play-terms/) and [Google's Privacy Policy](https://policies.google.com/privacy). We never receive your name, email address, card or other payment details.

To check whether TextFox is unlocked, the app asks Google Play on your phone which in-app products your Google account owns. Google Play answers with a purchase record for TextFox (including a purchase token), which the app uses only to unlock itself and to confirm the purchase to Google Play. It is not sent to us. Like every app on Google Play, we get Google Play's sales reports and order records, which we use only for accounting, refunds and support.

### 2.5 Location and device triggers (only in the separately distributed "full" version)

The version of TextFox on Google Play does **not** use location, Bluetooth or Wi-Fi triggers. A separately distributed version offers a location trigger; there, the place you set and your location are processed on your device by Google Play services geofencing and are not sent to us.

### 2.6 TextFox for iPhone

The iPhone app follows the same principles: no account, no ads, no analytics, nothing about you on our servers. Because iPhone works differently, the details are:

| Data | Why |
|---|---|
| Your macros, log and settings | Stored only in the app's own storage on your iPhone (shared with the TextFox widget). |
| Incoming messages | The iPhone app **cannot read your messages**. If you set up an auto-reply, Apple's Shortcuts app passes the sender and text of a matching message to TextFox, which picks the reply on your iPhone. Nothing is stored except a short preview of the reply in the app's log. |
| Contacts | When you pick a recipient, iPhone's contact picker gives the app only the number you chose. |
| Location | Only for macros that send when you arrive at or leave a place. The place is watched by iOS on your iPhone; your location is not sent to us. |
| Charging state, Wi-Fi network name, Bluetooth audio device | Only for macros with these triggers. Shortcuts or iOS tell TextFox what is connected, and TextFox compares it on your iPhone with the last time. |
| Notifications | To remind you, or Shortcuts, when a text is due. |
| Free-trial start date, Gemini API key | Kept in the iPhone Keychain on your device. |

**Sending.** The iPhone app never sends a text by itself. It opens Apple's message composer for you to send, or, if you add a TextFox shortcut, Apple's Shortcuts app sends it.

**Backup.** If iCloud Backup is on, iOS may include the app's data in **your own** iCloud backup. We have no access to it. The app can also export a backup file of your macros at your request.

**AI, reports and web addresses** work as described in sections 2.1 to 2.3.

**Purchases.** On iPhone, the free trial and the one-time unlock are in-app purchases through Apple's **App Store**, under Apple's terms and privacy policy. The app asks the App Store on your iPhone what your Apple Account owns; we never receive your name, email address or payment details. Like every app on the App Store, we get Apple's sales reports, which we use only for accounting, refunds and support.

## 3. What we don't do

- We don't sell or share your data with anyone for advertising.
- We don't use analytics, ads or tracking SDKs.
- We don't require an account.

## 4. Security

All data sent off your phone (Gemini requests, reports) is encrypted in transit (HTTPS). Data on your phone is kept in the app's private storage, which other apps cannot read.

## 5. Children

TextFox is not directed at children under 13 and is not designed for them.

## 6. Your choices and rights

- Don't add a Gemini key, or remove it, to keep all text on your phone.
- Uninstalling the app deletes all data the app stored on your phone. On iPhone, the Keychain can keep the free-trial start date and your Gemini key after the app is deleted. The trial date stays so a reinstall doesn't restart the trial. To remove your key as well, clear the key field in **Settings → AI** before you delete the app.
- Reports contain no identifier of you, so we cannot link a report to you. If you want a report deleted, contact us with its text and roughly when you sent it, and we will delete it.

If you are in the EU/EEA, you have rights under the GDPR, including access, rectification, erasure and the right to complain to your data-protection authority (in Denmark: Datatilsynet).

## 7. Changes

We will update this page if the app's data handling changes, and change the date at the top.

## 8. This website

textfox.app sets no cookies and uses no analytics, ads or third-party scripts. Fonts and scripts are served from our own domain. The site is hosted by Vercel, which processes standard server logs (such as IP address and browser type) to deliver and protect the site.

## 9. Contact

Lars Sohl, founder of kodekid.app — hello@textfox.app
