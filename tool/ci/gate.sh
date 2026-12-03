#!/usr/bin/env bash
# Single source of the quality gate: melos scripts and CI jobs both call this,
# so local runs and CI check exactly the same files with the same flags.
#
#   tool/ci/gate.sh format        # format hand-written code
#   tool/ci/gate.sh format-check  # fail on unformatted code
#   tool/ci/gate.sh analyze       # strict analysis + package layering + Flutter version pins
#   tool/ci/gate.sh test          # unit/widget tests, goldens excluded
#   tool/ci/gate.sh coverage      # the same tests with line coverage: writes
#                                 # coverage/lcov.info, prints a per-package table and
#                                 # fails under the floor (COVERAGE_MIN, default 36)
#   tool/ci/gate.sh goldens       # golden tests only (Linux renders them)
#   tool/ci/gate.sh all           # format-check + analyze + test
#
# Uses fvm when it is installed (local), plain flutter/dart otherwise (CI).
set -euo pipefail

cd "$(dirname "$0")/../.."

if command -v fvm >/dev/null 2>&1 && [ -f .fvmrc ]; then
  FLUTTER=(fvm flutter)
  DART=(fvm dart)
else
  FLUTTER=(flutter)
  DART=(dart)
fi

# Hand-written Dart files. Generated code is excluded: its formatting follows
# the generator version and is not maintained by hand.
dart_sources() {
  find lib test integration_test modules tool -name '*.dart' \
    ! -name '*.g.dart' \
    ! -name '*.config.dart' \
    ! -name '*.swagger.dart' \
    ! -name '*.gen.dart' \
    ! -name 'locale_keys.g.dart' \
    ! -name 'firebase_options.dart' \
    ! -name 'test_bundle.dart' \
    ! -path '*/generated/*' \
    ! -path '*/.dart_tool/*' \
    ! -path '*/build/*' \
    -print0
}

group() { if [ -n "${GITHUB_ACTIONS:-}" ]; then echo "::group::$1"; else echo "── $1"; fi; }
endgroup() { if [ -n "${GITHUB_ACTIONS:-}" ]; then echo "::endgroup::"; fi; }

format() { dart_sources | xargs -0 "${DART[@]}" format -l 120; }

format_check() { dart_sources | xargs -0 "${DART[@]}" format --output=none --set-exit-if-changed -l 120; }

analyze() {
  "${FLUTTER[@]}" analyze --fatal-infos --fatal-warnings
  "${DART[@]}" run tool/check_package_graph.dart
  tool/ci/check_flutter_pins.sh
  tool/ci/check_text_styles.sh
}

# Root app plus every workspace package with a test/ folder. `modules/base/*`
# has its own glob: base is a container, its packages sit one level deeper.
run_tests() {
  "${FLUTTER[@]}" test "$@"
  for p in packages/* modules/* modules/base/*; do
    if [ -d "$p/test" ]; then
      group "flutter test ($p)"
      (cd "$p" && "${FLUTTER[@]}" test --exclude-tags golden "$@")
      endgroup
    fi
  done
}

# Runs the tests with coverage and merges every package's lcov into one report
# (coverage/lcov.info) with a per-package table (coverage/summary.md). See
# tool/ci/merge_coverage.dart. Coverage is reported, not enforced.
coverage() {
  rm -rf coverage
  for p in packages/* modules/* modules/base/*; do rm -rf "$p/coverage"; done
  run_tests --coverage

  # The root app's own report is one of the inputs and sits where the merged
  # one goes, so the merge writes next to it and then replaces it.
  # The floor sits a few points under the measured total (39.4 % on 2026-12-03):
  # it fails the gate on a real drop, not on a file added without tests. Raise it
  # as coverage grows; it never goes down. The report is kept either way.
  local status=0
  COVERAGE_MIN="${COVERAGE_MIN:-36}" "${DART[@]}" run tool/ci/merge_coverage.dart \
    coverage/merged.info coverage/summary.md . packages/* modules/* modules/base/* || status=$?
  mv coverage/merged.info coverage/lcov.info
  return "$status"
}

goldens() { (cd modules/ui_kit && "${FLUTTER[@]}" test --tags golden "$@"); }

case "${1:-}" in
  format) format ;;
  format-check) format_check ;;
  analyze) analyze ;;
  test) run_tests ;;
  coverage) coverage ;;
  goldens) shift; goldens "$@" ;;
  # One call per line, not an `&&` chain: inside a chain bash ignores `set -e`
  # in the called functions, so a failed analysis or test run would be hidden
  # by whatever command came after it.
  all)
    format_check
    analyze
    run_tests
    ;;
  *)
    echo "usage: $0 {format|format-check|analyze|test|coverage|goldens|all}" >&2
    exit 64
    ;;
esac
