#!/usr/bin/env bash
# The Flutter version is written in several files that nothing ties together:
# .fvmrc (the source of truth), the workflows, the Dockerfile, pubspec.yaml and
# the contributor guide. This fails when one of them disagrees with .fvmrc, so
# an SDK upgrade cannot leave a stale pin behind (the Docker image is built by
# nobody in CI and would drift silently).
set -euo pipefail

cd "$(dirname "$0")/../.."

expected="$(sed -n 's/.*"flutter"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' .fvmrc)"
if [ -z "$expected" ]; then
  echo "Cannot read the Flutter version from .fvmrc" >&2
  exit 1
fi

status=0
check() { # check <file> <version found there>
  if [ "$2" != "$expected" ]; then
    echo "$1 pins Flutter '${2:-<nothing found>}', .fvmrc says $expected" >&2
    status=1
  fi
}

for workflow in .github/workflows/*.yml; do
  if grep -q 'FLUTTER_VERSION:' "$workflow"; then
    check "$workflow" "$(sed -n 's/^[[:space:]]*FLUTTER_VERSION:[[:space:]]*"\{0,1\}\([0-9][0-9.]*\)"\{0,1\}.*/\1/p' "$workflow" | head -1)"
  fi
done
check Dockerfile "$(sed -n 's/^ARG FLUTTER_VERSION=\([0-9][0-9.]*\).*/\1/p' Dockerfile)"
check pubspec.yaml "$(sed -n 's/^  flutter:[[:space:]]*\([0-9][0-9.]*\)[[:space:]]*$/\1/p' pubspec.yaml | head -1)"
check CONTRIBUTING.md "$(sed -n 's/^| Flutter | \([0-9][0-9.]*\) |.*/\1/p' CONTRIBUTING.md)"

if [ "$status" -eq 0 ]; then
  echo "Flutter $expected is pinned consistently."
fi
exit "$status"
