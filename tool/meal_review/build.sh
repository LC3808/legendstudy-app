#!/bin/sh
# Isolated Flutter Web renderer for review only; production remains Native.
set -eu
repo=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
review_build=/private/tmp/legendstudy-meal-web
mkdir -p "$review_build/tool/meal_review" "$review_build/web"
for folder in lib assets fonts; do rsync -a "$repo/$folder/" "$review_build/$folder/"; done
cp "$repo/pubspec.yaml" "$repo/pubspec.lock" "$review_build/"
cp "$repo/tool/meal_review/main.dart" "$review_build/tool/meal_review/"
cat > "$review_build/web/index.html" <<'HTML'
<!DOCTYPE html><html lang="ko"><head><base href="/"><meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1.0"><title>급식 자랑 격리 검수</title></head><body><script src="flutter_bootstrap.js" async></script></body></html>
HTML
cd "$review_build"
"$HOME/fvm/versions/3.47.6/bin/flutter" pub get
"$HOME/fvm/versions/3.47.6/bin/flutter" build web --no-pub -t tool/meal_review/main.dart --dart-define=MEAL_COMMUNITY_ENABLED=true
