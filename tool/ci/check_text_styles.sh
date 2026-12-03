#!/usr/bin/env bash
# Text styles are defined in ui_kit (AppTextStyles and the theme). This fails
# when a screen outside ui_kit builds one inline, with `TextStyle(` or
# `fontSize:`, so a size or a colour is not decided twice.
set -euo pipefail

cd "$(dirname "$0")/../.."

found="$(grep -rnE 'TextStyle\(|fontSize:' lib modules --include='*.dart' \
  | grep -v -e '^modules/ui_kit/' -e '/test/' -e '\.g\.dart:' -e '/build/' -e '/\.dart_tool/' -e 'DefaultTextStyle(' || true)"

if [ -n "$found" ]; then
  echo "Inline text styles outside ui_kit. Use context.appTextStyles or a theme slot:" >&2
  echo "$found" >&2
  exit 1
fi
echo "No inline text styles outside ui_kit."
