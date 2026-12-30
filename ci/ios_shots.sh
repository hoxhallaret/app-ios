#!/usr/bin/env bash
# iPhone pictures in the simulator, on several iPhone sizes (small SE … Pro Max), same pages as Android.
# Colours and the prayer notification are taken on the big iPhone only. Usage: bash ci/ios_shots.sh APP_PATH
set -u
APP="$1"; B=com.hoxhallarettane.app; mkdir -p shots
brew tap wix/brew 2>&1 | tail -2; HOMEBREW_NO_AUTO_UPDATE=1 brew install wix/brew/applesimutils 2>&1 | tail -3; which applesimutils || echo "no applesimutils"
xcrun simctl list devicetypes | grep -E "iPhone" | sed 's/^/  /' | head -40
RT=$(xcrun simctl list runtimes | grep -E "^iOS" | tail -1 | grep -oE "com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+")
echo "runtime: $RT"; xcrun simctl list runtimes | grep -E "^iOS"
run_device() {   # $1 = device type name, $2 = short name, $3 = full (colours + notification)
  DEV=$(xcrun simctl create "$2" "$1" "$RT" 2>/dev/null) || { echo "::warning::no simulator for $1"; return; }
  xcrun simctl boot "$DEV"; xcrun simctl bootstatus "$DEV" -b >/dev/null
  xcrun simctl ui "$DEV" appearance dark || true
  xcrun simctl status_bar "$DEV" override --time "9:41" --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 || true
  xcrun simctl install "$DEV" "$APP"
  applesimutils --byId "$DEV" --bundle $B --setPermissions notifications=YES || echo "applesimutils failed"
  xcrun simctl launch "$DEV" $B -startHash kreu >/dev/null; sleep 20
  xcrun simctl io "$DEV" screenshot "shots/$2-0-hapja-e-pare.png" >/dev/null
  # the home / lock screen widget views in their real sizes, and the app icon on the home screen
  xcrun simctl launch --terminate-running-process "$DEV" $B -widgetPreview YES >/dev/null; sleep 4
  xcrun simctl io "$DEV" screenshot "shots/$2-widget.png" >/dev/null
  xcrun simctl terminate "$DEV" $B; sleep 3; xcrun simctl io "$DEV" screenshot "shots/$2-ikona.png" >/dev/null
  for h in kreu namazi mushaf-3 hadithe dhikri numeruesi video; do
    xcrun simctl launch --terminate-running-process "$DEV" $B -startHash "$h" -startQuery noonb >/dev/null; sleep 9
    xcrun simctl io "$DEV" screenshot "shots/$2-$h.png" >/dev/null
  done
  if [ "$3" = full ]; then
    for p in zeze bardhe roze mint metal smerald tyrkez vjollce baker celik perendim; do
      xcrun simctl launch --terminate-running-process "$DEV" $B -startHash kreu -startQuery "noonb&pal=$p" >/dev/null; sleep 8
      xcrun simctl io "$DEV" screenshot "shots/$2-ngjyra-$p-kreu.png" >/dev/null
      xcrun simctl launch --terminate-running-process "$DEV" $B -startHash namazi -startQuery "noonb&pal=$p" >/dev/null; sleep 7
      xcrun simctl io "$DEV" screenshot "shots/$2-ngjyra-$p-namazi.png" >/dev/null
    done
    # the prayer-time notification as the iPhone shows it: the app asks for permission and schedules it itself
    xcrun simctl terminate "$DEV" $B || true
    applesimutils --byId "$DEV" --bundle $B --setPermissions notifications=YES || echo "applesimutils failed"
    xcrun simctl launch "$DEV" $B -startHash kreu -startQuery noonb -testNotif YES >/dev/null; sleep 4
    xcrun simctl io "$DEV" screenshot "shots/$2-njoftimi-0-leja.png" >/dev/null
    sleep 1; xcrun simctl io "$DEV" screenshot "shots/$2-njoftimi-1.png" >/dev/null
    sleep 1.5; xcrun simctl io "$DEV" screenshot "shots/$2-njoftimi-1b.png" >/dev/null
    # lock the phone (Simulator: Device > Lock, Cmd+L) before the second notification arrives
    open -a Simulator --args -CurrentDeviceUDID "$DEV" || true; sleep 4
    perl -e 'alarm 25; exec @ARGV' osascript -e 'tell application "Simulator" to activate' -e 'delay 1'       -e 'tell application "System Events" to keystroke "l" using command down' || echo "could not lock"
    sleep 9; xcrun simctl io "$DEV" screenshot "shots/$2-njoftimi-2-ekran-i-kycur.png" >/dev/null
    sleep 3; xcrun simctl io "$DEV" screenshot "shots/$2-njoftimi-3-ekran-i-kycur.png" >/dev/null
    xcrun simctl spawn "$DEV" log show --last 2m --predicate 'eventMessage CONTAINS "HXTEST"' 2>/dev/null | tail -3
  fi
  xcrun simctl shutdown "$DEV" || true
}
run_device "iPhone 16 Pro Max" promax full
if [ "${ONLY_BIG:-0}" != 1 ]; then
  run_device "iPhone 16" iphone16 basic
  run_device "iPhone SE (3rd generation)" se basic
  run_device "iPhone 13 mini" mini basic
fi
ls -la shots
