#!/usr/bin/env bash
# Prepares a fresh clone for work: the pinned Flutter SDK, the gitignored
# configuration files, the dependencies.
#
#   tool/bootstrap.sh            # SDK, config templates, pub get
#   tool/bootstrap.sh --hooks    # the same, plus the pre-commit format check
#
# Safe to run again: a configuration file that already exists is left alone.
set -euo pipefail

cd "$(dirname "$0")/.."

hooks=false
for arg in "$@"; do
  case "$arg" in
    --hooks) hooks=true ;;
    -h | --help)
      sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 2
      ;;
  esac
done

if ! command -v fvm > /dev/null; then
  echo "fvm is not installed. Install it first: dart pub global activate fvm" >&2
  exit 1
fi

echo "── Flutter SDK pinned in .fvmrc"
fvm install

# Firebase configuration is gitignored. The templates carry placeholder values:
# the app builds and starts with them, Firebase itself stays off until real
# values are filled in.
echo "── Configuration templates"
templates=(
  android/app/src/dev/google-services.json
  android/app/src/prod/google-services.json
  ios/flavors/dev/GoogleService-Info.plist
  ios/flavors/prod/GoogleService-Info.plist
)
for target in "${templates[@]}"; do
  if [ -e "$target" ]; then
    echo "   kept    $target"
  else
    cp "$target.example" "$target"
    echo "   created $target"
  fi
done

echo "── Dependencies"
fvm flutter pub get

if [ "$hooks" = true ]; then
  git config core.hooksPath .githooks
  echo "── Pre-commit format check enabled (core.hooksPath = .githooks)"
fi

echo
echo "Ready. Run the app:  fvm flutter run -t test/dev/main.dart --flavor dev"
