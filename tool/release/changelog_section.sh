#!/usr/bin/env bash
# Prints the CHANGELOG.md section of one version, without its `## [x.y.z]`
# heading: the text used as the GitHub release notes.
#
#   tool/release/changelog_section.sh 2.0.0 [CHANGELOG.md]
#
# The whole section is printed, wrapped bullet lines and `###` subheadings
# included. Matches `## [2.0.0]`, `## [2.0.0+25]` and `## [2.0.0] - date`.
# Exits 1 when the version has no section or the section is empty.
set -euo pipefail

version="${1:?usage: changelog_section.sh <version> [changelog]}"
changelog="${2:-CHANGELOG.md}"

section="$(awk -v ver="$version" '
  # index() instead of a regex: dots in the version must match literally.
  /^## \[/ {
    if (found) exit
    rest = substr($0, 5)
    if (index(rest, ver) == 1) {
      next_char = substr(rest, length(ver) + 1, 1)
      if (next_char == "]" || next_char == "+" || next_char == " ") { found = 1 }
    }
    next
  }
  found { lines[++n] = $0 }
  END {
    first = 1
    while (first <= n && lines[first] ~ /^[[:space:]]*$/) first++
    last = n
    while (last >= first && lines[last] ~ /^[[:space:]]*$/) last--
    for (i = first; i <= last; i++) print lines[i]
  }
' "$changelog")"

if [ -z "$section" ]; then
  echo "No $changelog section found for $version" >&2
  exit 1
fi
printf '%s\n' "$section"
