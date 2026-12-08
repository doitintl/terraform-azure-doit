#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly CHANGELOG_FILE="CHANGELOG.md"

die() {
  echo "${SCRIPT_NAME}: error: $*" >&2
  exit 1
}

extract_version_notes() {
  local tag="$1"
  local in_section=false
  local result=""

  [[ -f "$CHANGELOG_FILE" ]] || die "${CHANGELOG_FILE} not found"

  while IFS= read -r line; do
    if [[ "$line" =~ ^##\  ]]; then
      if $in_section; then
        break
      fi
      if [[ "$line" == "## ${tag} "* ]]; then
        in_section=true
        result+="${line}"$'\n'
      fi
    elif $in_section; then
      result+="${line}"$'\n'
    fi
  done < "$CHANGELOG_FILE"

  [[ -n "$result" ]] || die "no entry found for ${tag} in ${CHANGELOG_FILE}"
  printf '%s' "$result"
}

tag=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -t|--tag) tag="$2"; shift 2 ;;
    *) die "unknown option: $1" ;;
  esac
done

[[ -n "$tag" ]] || die "--tag is required"
extract_version_notes "$tag"
