#!/usr/bin/env bash
set -euo pipefail
export CI=true
# CI에 Flutter가 이미 있으면 그대로 쓰고, 없으면 고정 버전을 받습니다.
if [ -z "${SKIP_SDK:-}" ]; then
  SDK="${TMPDIR:-/tmp}/nanji-flutter-sdk"
  if [ ! -x "$SDK/bin/flutter" ]; then
    git clone --depth 1 --branch 3.32.8 https://github.com/flutter/flutter.git "$SDK"
  fi
  export PATH="$SDK/bin:$PATH"
fi
flutter config --no-analytics
data="$(mktemp -d)"
trap 'rm -rf "$data"' EXIT
base="https://raw.githubusercontent.com/bootcamp-team-projects/nanji_work/46ca4ca927c159add65d57dd3aaada18e0462afc"
curl -fsSL --retry 2 "$base/ksm/nanji_hourly_modeling/nanji_hourly_model_dataset_2020_2026.csv" -o "$data/dataset.csv"
curl -fsSL --retry 2 "$base/hmw/Note/nanji_outputs_change/nanji_weight_table.csv" -o "$data/weights.csv"
for year in 2022 2023 2024 2025 2026; do
  curl -fsSL --retry 2 "$base/ose/Data/open_meteo_nanji_$year.csv" -o "$data/weather$year.csv"
done
python3 scripts/train_model.py "$data" assets/model.json
flutter pub get
[ -z "${FORMAT:-}" ] || { dart fix --apply; dart format lib test; }
flutter analyze
flutter test --timeout 60s
flutter build web --release
