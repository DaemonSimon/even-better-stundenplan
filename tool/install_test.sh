#!/usr/bin/env bash
# Baut die Test-App ("Stundenplan Test", app.betterstundenplan.test) und
# installiert sie per USB neben der echten App.
#
#   tool/install_test.sh            bauen + installieren
#   tool/install_test.sh --no-build nur installieren
#   tool/install_test.sh --debug    Debug-Build (schneller, mit Logs)
set -euo pipefail
cd "$(dirname "$0")/.."

MODE=release
if [[ "${1:-}" == "--debug" ]]; then MODE=debug; fi
APK=build/app/outputs/flutter-apk/app-arm64-v8a-$MODE.apk
PKG=app.betterstundenplan.test

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
ok() { printf '\033[1;32m✓ %s\033[0m\n' "$*"; }

if [[ "${1:-}" != "--no-build" ]]; then
  step "Baue Test-APK ($MODE, dauert im Energiesparmodus 10+ Minuten)"
  start=$(date +%s)
  flutter build apk --$MODE --split-per-abi \
    --target-platform android-arm64 \
    --android-project-arg testBuild=true
  ok "Gebaut in $(( $(date +%s) - start )) s"
fi

step "Prüfe APK"
badging=$(aapt2 dump badging "$APK" 2>/dev/null || true)
grep -E "^package|application-label:" <<<"$badging" || true
if ! grep -q "name='$PKG'" <<<"$badging"; then
  echo "Das ist nicht die Test-APK ($PKG). Abbruch." >&2
  exit 1
fi

step "Warte auf Handy per USB (Datenkabel, USB-Debugging erlauben)"
until adb devices | grep -qw device$; do
  if lsusb | grep -qi samsung; then
    printf '\rUSB erkannt – bestätige "USB-Debugging zulassen" am Handy… '
  else
    printf '\rKein Handy am USB. Datenkabel? USB-Modus "Dateiübertragung"? '
  fi
  sleep 2
done
echo
adb devices -l | grep -w device

step "Installiere"
adb install -r "$APK"
ok "Installiert"

step "Starte Stundenplan Test"
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
ok "Fertig – der Rundgang sollte jetzt auf dem Handy zu sehen sein"
