#!/usr/bin/env bash
set -euo pipefail
export CI=true
SDK="${TMPDIR:-/tmp}/nanji-flutter-sdk"
if [ ! -x "$SDK/bin/flutter" ]; then
  git clone --depth 1 --branch 3.32.8 https://github.com/flutter/flutter.git "$SDK"
fi
export PATH="$SDK/bin:$PATH"
flutter config --no-analytics
flutter pub get
flutter test
flutter build web --release
