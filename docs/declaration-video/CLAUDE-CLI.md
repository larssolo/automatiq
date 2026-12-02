# Opgave til Claude CLI: ny erklæringsvideo til Google Play (SMS / opkaldslog)

## Baggrund
Google afviste 2. dec. 2026 TextFox' erklæring for SMS og opkaldslog (undtagelsen "Device automation"). Begrundelse: videoen viste ikke funktionaliteten. Fejl fundet: ingen forklaring i appen før tilladelserne, og videoen viste hverken SMS-dialogen eller en forklaring.

## Allerede lavet i denne gren
- `ui/common/PermissionDisclosures.kt`: forklaringsdialoger for SMS og opkaldslog.
- `Setup.kt` (SMS-trinnet) og `MacroEditorScreen.kt` (Missed call) viser dem, før Androids egen dialog.
- Version 1.9.9 (versionCode 19).
- Koden er IKKE kompileret endnu. Byg først, og ret fejl, hvis der er nogen.

## Dine opgaver
1. Byg `play`-flavoren (`./gradlew assemblePlayDebug`, eller release hvis nøglen findes) og kør enhedstests.
2. Tjek på telefonen, at forklaringen vises FØR Androids dialog, at "Not now"/Tilbage ikke udløser dialogen, og at Continue gør.
3. Afinstallér appen, installér 1.9.9 frisk, og optag skærmen efter `SHOTLIST.md` (`adb shell screenrecord`, hent med `adb pull`). Hold hver forklaring og dialog stille i 5–6 sek. Brug fiktive 555-numre.
4. Pak billedtekster på med `./caption.sh raw.mp4 captions.tsv declaration-video.mp4` (justér tiderne i `captions.tsv`).
5. Giv Lars den færdige fil. Han uploader til YouTube (Unlisted) og sender linket til Claude i Chrome, som indsætter det og `review-notes.txt` i Play Console og sender erklæringen.

## Regler
- Videoen skal vise den ægte app. Ingen montage eller mockups.
- Lav ikke tilladelses- eller Play Console-ændringer på egen hånd, og slet ingen YouTube-videoer.
- Bump ikke versionen yderligere uden at spørge.
