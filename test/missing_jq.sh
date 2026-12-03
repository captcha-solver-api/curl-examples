#!/usr/bin/env bash
set -euo pipefail
repository_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
bash_binary=$(command -v bash)
mkdir -p "$scratch/bin"
cat >"$scratch/bin/curl" <<'CURL'
#!/bin/sh
printf 'unexpected request\n' >"$TEST_CURL_LOG"
exit 99
CURL
chmod +x "$scratch/bin/curl"
count=0
while IFS= read -r example; do
  status=0
  # PATH contains fake curl only: jq and other external tools are unavailable.
  PATH="$scratch/bin" TEST_CURL_LOG="$scratch/requests" \
    "$bash_binary" "$example" 123 >"$scratch/out" 2>"$scratch/err" || status=$?
  [[ $status == 127 && ! -f $scratch/requests && ! -s $scratch/out ]]
  grep -q '^jq is required\.' "$scratch/err"
  count=$((count + 1))
done < <(find "$repository_root/examples" -type f -name '*.sh' | sort)
printf '%s missing-jq cases passed without contacting transport.\n' "$count"
