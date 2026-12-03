#!/usr/bin/env bash
# Runs the Patrol scenarios on a running Android emulator against the Mockoon
# mock server: starts the server from mockoon/mockoon.json, points the dev build
# at it and stops the server afterwards.
#
#   tool/ci/e2e_mock.sh                                              # every scenario
#   tool/ci/e2e_mock.sh --target integration_test/auth_login_test.dart
#
# Needs a booted emulator, Node.js (npx) and patrol_cli on PATH. Extra arguments
# go to `patrol test`. The emulator reaches the host machine as 10.0.2.2.
set -euo pipefail

cd "$(dirname "$0")/../.."

port="${MOCK_PORT:-3000}"
log_dir=build/e2e
mkdir -p "$log_dir"

npx --yes @mockoon/cli@9.10.0 start --data mockoon/mockoon.json --port "$port" > "$log_dir/mockoon.log" 2>&1 &
mock_pid=$!
finish() {
  # The device log of the run, for a failed scenario that the report does not
  # explain. `timeout` keeps a dead emulator from hanging the script (GNU
  # coreutils: present on CI runners, usually absent on macOS).
  if command -v timeout > /dev/null 2>&1 && command -v adb > /dev/null 2>&1; then
    timeout 30 adb logcat -d -t 4000 > "$log_dir/logcat.txt" 2> /dev/null || true
  fi
  pkill -P "$mock_pid" 2> /dev/null || true
  kill "$mock_pid" 2> /dev/null || true
}
trap finish EXIT

ready=false
for _ in $(seq 1 60); do
  if curl -s -o /dev/null "http://127.0.0.1:$port/api/v1/users/me/shelters/"; then
    ready=true
    break
  fi
  sleep 2
done
if [ "$ready" != true ]; then
  echo "The mock server did not start on port $port:" >&2
  tail -20 "$log_dir/mockoon.log" >&2
  exit 1
fi

args=(
  --flavor dev
  --dart-define="ACITS_API_URL=http://10.0.2.2:$port"
  --dart-define="ACITS_TEST_SHELTER=Приют «Добрые лапы»"
)
# Uses fvm when it is installed (local), plain flutter otherwise (CI).
if command -v fvm > /dev/null 2>&1 && [ -f .fvmrc ]; then
  args+=(--flutter-command "fvm flutter")
fi

patrol test "${args[@]}" "$@"
