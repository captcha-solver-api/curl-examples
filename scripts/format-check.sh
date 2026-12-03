#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
command -v shfmt >/dev/null || {
  printf 'shfmt 3.12.0 is required.\n' >&2
  exit 1
}
mapfile -t files < <(find examples scripts test -name '*.sh' -type f | sort)
shfmt -d -i 2 -ci "${files[@]}"
