#!/bin/zsh
# App Store screenshots (6.9-inch iPhone) from the demo data, plus the purchase screens for App Review, into docs/ios/screenshots/.
set -euo pipefail
cd "${0:A:h}/.."
OUT="${0:A:h}/../../docs/ios/screenshots"
mkdir -p "$OUT"
SIM=$(xcrun simctl list devices available | awk '/iPhone [0-9]+ Pro Max \(/ {print; exit}' | grep -oE '[0-9A-F-]{36}')
[[ -n "$SIM" ]] || { echo "No iPhone Pro Max simulator"; exit 1; }
xcrun simctl boot "$SIM" 2>/dev/null || true
# No trial in the Keychain yet, for the purchase screens.
xcrun simctl keychain "$SIM" reset
# A clean status bar: 9:41, full battery and signal.
xcrun simctl status_bar "$SIM" override --time "9:41" --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcodegen generate --quiet
STORE_SHOTS=1 TEST_RUNNER_STORE_SHOTS=1 TEST_RUNNER_SHOT_DIR="$OUT" xcodebuild test -project TextFox.xcodeproj -scheme TextFox \
  -destination "platform=iOS Simulator,id=$SIM" -derivedDataPath build/DerivedData CODE_SIGN_IDENTITY=- \
  -only-testing:TextFoxUITests/TextFoxUITests/testAppStoreScreenshots -only-testing:TextFoxUITests/TextFoxUITests/testPurchaseReviewShots -quiet
xcrun simctl status_bar "$SIM" clear
# App Store Connect requires the 6.3-inch size (1206 × 2622); the 6.9-inch shots are optional.
mkdir -p "$OUT/6.3-inch"
for f in "$OUT"/[0-9]-*.png; do sips -z 2622 1206 "$f" --out "$OUT/6.3-inch/${f:t}" >/dev/null; done
ls "$OUT" "$OUT/6.3-inch"
