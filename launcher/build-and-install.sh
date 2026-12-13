#!/usr/bin/env bash
# Build the launcher APK with the bare SDK tools (no Gradle) and install it on the TV as the home screen.
#   launcher/build-and-install.sh            build + install
#   launcher/build-and-install.sh --build    build only
set -euo pipefail
cd "$(dirname "$0")"
export JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17}"
export PATH="$JAVA_HOME/bin:$PATH"
SDK="${ANDROID_HOME:-/opt/homebrew/share/android-commandlinetools}"
BT="$SDK/build-tools/34.0.0"
JAR="$SDK/platforms/android-34/android.jar"
# Google TV stock launcher; older Android TV sets use com.google.android.tvlauncher.
STOCK_LAUNCHER="${STOCK_LAUNCHER:-com.google.android.apps.tv.launcherx}"
B=build

rm -rf "$B" && mkdir -p "$B/gen" "$B/classes" "$B/dex"
"$BT/aapt2" compile --dir res -o "$B/res.zip"
"$BT/aapt2" link -o "$B/base.apk" -I "$JAR" --manifest AndroidManifest.xml --java "$B/gen" \
  -A assets --min-sdk-version 30 --target-sdk-version 30 "$B/res.zip"
javac -nowarn -Xlint:-options --release 11 -classpath "$JAR" -d "$B/classes" \
  $(find src "$B/gen" -name '*.java')
"$BT/d8" --min-api 30 --lib "$JAR" --output "$B/dex" $(find "$B/classes" -name '*.class')
cp "$B/base.apk" "$B/unsigned.apk"
(cd "$B/dex" && zip -q -u ../unsigned.apk classes.dex)
"$BT/zipalign" -f 4 "$B/unsigned.apk" "$B/aligned.apk"
[ -f debug.keystore ] || keytool -genkeypair -keystore debug.keystore -storepass android -keypass android \
  -alias tvhome -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=tvhome" >/dev/null 2>&1
"$BT/apksigner" sign --ks debug.keystore --ks-pass pass:android --out "$B/tvhome.apk" "$B/aligned.apk"
echo "built $B/tvhome.apk ($(wc -c < "$B/tvhome.apk") bytes)"
[ "${1:-}" = "--build" ] && exit 0

# Install commands, run one per shell call (chained pm calls can silently stop early).
CMDS=(
  "pm grant com.mihir.tvhome android.permission.ACCESS_FINE_LOCATION"
  "cmd package set-home-activity --user 0 com.mihir.tvhome/.MainActivity"
  "pm disable-user --user 0 $STOCK_LAUNCHER"
  "pm disable-user --user 0 com.google.android.tungsten.setupwraith"
  "cmd package set-home-activity --user 0 com.mihir.tvhome/.MainActivity"
  "am force-stop com.android.tv.settings"
  "input keyevent KEYCODE_HOME"
)

# Prefer the adb binary when it is installed; fall back to the bundled Python client
# (adb-shell), which is what gets around macOS blocking adb on the local network.
ADB_BIN="${ADB_BIN:-$(command -v adb || true)}"
if [ -n "$ADB_BIN" ]; then
  SERIAL="${TV_SERIAL:-}"
  if [ -z "$SERIAL" ]; then
    HOST="${TV_HOST:-$(cat ../tools/.tv_host 2>/dev/null || true)}"
    [ -n "$HOST" ] && SERIAL="$HOST:5555"
  fi
  if [ -n "$SERIAL" ]; then
    "$ADB_BIN" connect "$SERIAL" >/dev/null 2>&1 || true
    ADB=("$ADB_BIN" -s "$SERIAL")
  else
    ADB=("$ADB_BIN")   # single device attached: let adb pick it
  fi
  "${ADB[@]}" install -r "$B/tvhome.apk"
  for c in "${CMDS[@]}"; do
    printf '$ %s\n' "$c"
    "${ADB[@]}" shell "$c" || echo "  (failed: $c)"
  done
else
  PY="${PY:-../tools/venv/bin/python}"
  "$PY" -I ../tools/tv.py --push-b64 "$B/tvhome.apk" /data/local/tmp/tvhome.apk
  { printf '%s\n' "pm install -r /data/local/tmp/tvhome.apk" "rm -f /data/local/tmp/tvhome.apk"
    printf '%s\n' "${CMDS[@]}"; } | "$PY" -I ../tools/tv.py --batch
fi
echo "Installed. Press Home on the remote."
