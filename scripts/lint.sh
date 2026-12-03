#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
command -v shellcheck >/dev/null || {
  printf 'ShellCheck 0.11.0 is required.\n' >&2
  exit 1
}
mapfile -t files < <(find examples scripts test -name '*.sh' -type f | sort)
for file in "${files[@]}"; do
  bash -n "$file"
  if LC_ALL=C grep -q $'\r' "$file"; then
    printf 'CRLF is not allowed in %s\n' "$file" >&2
    exit 1
  fi
done
shellcheck --external-sources --shell=bash "${files[@]}"
