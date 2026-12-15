#!/usr/bin/env bash
# Device preflight: seconds, right before the flows. It answers one question: can a flow run on this device?
# Checks: device up, its language (when the flows read texts), app installed, app opens and stays up, Maestro answers.
# One "PREFLIGHT OK|FAIL <check>: <what to do>" line per check; exit 1 on the first FAIL, so a run (or an agent
# session) stops early with one clear reason instead of a suite of red flows that all failed for the same reason.
#
#   bash scripts/device-preflight.sh ios <udid> <bundle_id> [--locale pt-BR] [--set-locale] [--app path/App.app]
#   bash scripts/device-preflight.sh android <serial> <application_id> [--locale pt-BR] [--set-locale]
#
# --locale      the language the flows are written in (the app usually follows the device language)
# --set-locale  set it first (iOS: defaults + reboot; Android emulator: adb root + setprop + restart)
# --app         iOS: reinstall this .app after the launch check, so flows still start from a clean install
set -uo pipefail
PLATFORM="${1:?ios|android}"; DEV="${2:?device id}"; APP_ID="${3:?bundle id / application id}"; shift 3
LOCALE=""; SET=0; APP_PATH=""
while [ $# -gt 0 ]; do
  case "$1" in --locale) LOCALE="$2"; shift 2 ;; --set-locale) SET=1; shift ;; --app) APP_PATH="$2"; shift 2 ;; *) shift ;; esac
done
fail() { echo "PREFLIGHT FAIL $1: $2"; exit 1; }
ok() { echo "PREFLIGHT OK $1: $2"; }
UNDER="${LOCALE//-/_}"

if [ "$PLATFORM" = ios ]; then
  state=$(xcrun simctl list devices -j | python3 -c "import json,sys; u=sys.argv[1]; print(next((d['state'] for v in json.load(sys.stdin)['devices'].values() for d in v if d['udid']==u),'missing'))" "$DEV")
  [ "$state" = Booted ] || fail device "simulator is '$state': xcrun simctl boot $DEV && xcrun simctl bootstatus $DEV -b"
  ok device "booted"
  if [ -n "$LOCALE" ]; then
    if [ "$SET" = 1 ]; then
      xcrun simctl spawn "$DEV" defaults write -g AppleLanguages -array "$LOCALE"
      xcrun simctl spawn "$DEV" defaults write -g AppleLocale -string "$UNDER"
      xcrun simctl shutdown "$DEV" && xcrun simctl boot "$DEV" && xcrun simctl bootstatus "$DEV" -b >/dev/null
    fi
    langs=$(xcrun simctl spawn "$DEV" defaults read -g AppleLanguages 2>/dev/null | tr -d ' \n"')
    case "$langs" in "($LOCALE"*) ok language "$LOCALE" ;; *) fail language "device is ${langs:-unset}, flows expect $LOCALE: rerun with --set-locale" ;; esac
  fi
  xcrun simctl get_app_container "$DEV" "$APP_ID" >/dev/null 2>&1 || fail app "$APP_ID not installed: xcrun simctl install $DEV <App.app>"
  ok app "installed"
  out=$(xcrun simctl launch --terminate-running-process "$DEV" "$APP_ID" 2>&1) || fail launch "app did not start: $(echo "$out" | tail -1 | cut -c1-160)"
  pid=${out##*: }; sleep 6
  kill -0 "$pid" 2>/dev/null || fail launch "app closed within 6 s (crash on start): read the crash log before any flow"
  xcrun simctl terminate "$DEV" "$APP_ID" >/dev/null 2>&1 || true
  if [ -n "$APP_PATH" ]; then
    if ! { xcrun simctl uninstall "$DEV" "$APP_ID" && xcrun simctl install "$DEV" "$APP_PATH"; }; then fail app "reinstall failed"; fi
  fi
  ok launch "opened and stayed up for 6 s"
elif [ "$PLATFORM" = android ]; then
  A=(adb -s "$DEV")
  [ "$("${A[@]}" get-state 2>/dev/null)" = device ] || fail device "$DEV is not online: adb devices"
  [ "$("${A[@]}" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] || fail device "boot not finished: wait for sys.boot_completed=1"
  ok device "online and booted"
  if [ -n "$LOCALE" ]; then
    if [ "$SET" = 1 ]; then
      "${A[@]}" root >/dev/null 2>&1; "${A[@]}" wait-for-device
      "${A[@]}" shell "setprop persist.sys.locale $LOCALE; setprop ctl.restart zygote" >/dev/null 2>&1
      for _ in $(seq 1 60); do [ "$("${A[@]}" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 2; done
    fi
    cur=$("${A[@]}" shell getprop persist.sys.locale 2>/dev/null | tr -d '\r')
    [ "$cur" = "$LOCALE" ] || fail language "device is ${cur:-unset}, flows expect $LOCALE: rerun with --set-locale (emulator image with root)"
    ok language "$LOCALE"
  fi
  "${A[@]}" shell pm path "$APP_ID" 2>/dev/null | grep -q package: || fail app "$APP_ID not installed: adb install <app.apk>"
  ok app "installed"
  "${A[@]}" shell monkey -p "$APP_ID" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || fail launch "app did not start"
  sleep 6
  [ -n "$("${A[@]}" shell pidof "$APP_ID" 2>/dev/null | tr -d '\r')" ] || fail launch "app closed within 6 s (crash on start): adb logcat -d | tail -100"
  "${A[@]}" shell am force-stop "$APP_ID" >/dev/null 2>&1 || true
  ok launch "opened and stayed up for 6 s"
else
  fail usage "platform must be ios or android"
fi
M=$(command -v maestro || echo "$HOME/.maestro/bin/maestro")
[ -x "$M" ] || exit 0
v=$("$M" --version 2>/dev/null | tail -1)
[ -n "$v" ] || fail maestro "installed but does not answer --version"
ok maestro "$v"
