#!/usr/bin/env bash
set -euo pipefail
FLUTTER_HOME="${TMPDIR:-/tmp}/flutter"
if [ ! -x "$FLUTTER_HOME/bin/flutter" ]; then
  git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "$FLUTTER_HOME"
fi
export PATH="$FLUTTER_HOME/bin:$PATH"
flutter --version
flutter create --platforms=web --project-name soko_mbolea .
flutter pub get
flutter build web --wasm --release
