#!/usr/bin/env bash
# Builds the signed, single-ABI release APK distributed via GitHub Releases.
# Version comes from apps/app/pubspec.yaml; pass extra args through to flutter.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home}"
export PATH="$JAVA_HOME/bin:$PATH"

VERSION_LINE="$(grep -m1 '^version:' "$ROOT/apps/app/pubspec.yaml" | awk '{print $2}')"
VERSION_NAME="${VERSION_LINE%%+*}"
VERSION_CODE="${VERSION_LINE##*+}"
if [[ -z "$VERSION_NAME" || -z "$VERSION_CODE" ]]; then
  echo "Could not parse version from apps/app/pubspec.yaml: $VERSION_LINE" >&2
  exit 1
fi

if [[ ! -f "$ROOT/apps/app/android/key.properties" ]]; then
  echo "Missing apps/app/android/key.properties — release would be debug-signed." >&2
  exit 1
fi

cd "$ROOT/apps/app"
flutter build apk --release --target-platform android-arm64 \
  --dart-define=APP_VERSION_NAME="$VERSION_NAME" \
  --dart-define=APP_VERSION_CODE="$VERSION_CODE" \
  "$@"

OUT_DIR="$ROOT/apps/app/build/release"
mkdir -p "$OUT_DIR"
cp "$ROOT/apps/app/build/app/outputs/flutter-apk/app-release.apk" \
  "$OUT_DIR/thenavigator-arm64.apk"

echo
echo "Built v$VERSION_NAME ($VERSION_CODE) -> $OUT_DIR/thenavigator-arm64.apk"
ls -lh "$OUT_DIR/thenavigator-arm64.apk"
shasum -a 256 "$OUT_DIR/thenavigator-arm64.apk"
