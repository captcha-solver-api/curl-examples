#!/usr/bin/env bash
set -euo pipefail
repository_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
scratch=$(mktemp -d /tmp/curl-fixture-validation.XXXXXX)
[[ $(realpath "$scratch") == /tmp/curl-fixture-validation.* ]]
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$scratch/repo/test/fixtures" "$scratch/repo/assets" "$scratch/bin"
cp -R "$repository_root/examples" "$scratch/repo/"
cp "$repository_root/test/requests.sh" "$repository_root/test/comment-response-contract.jq" \
  "$repository_root/test/fake-sleep.sh" "$scratch/repo/test/"
cat >"$scratch/bin/curl" <<'CURL'
#!/bin/sh
printf 'unexpected request\n' >"$FIXTURE_TEST_STATE/request"
exit 98
CURL
cp "$scratch/bin/curl" "$scratch/repo/test/fake-curl.sh"
chmod +x "$scratch/bin/curl" "$scratch/repo/test/fake-curl.sh"
export PATH="$scratch/bin:$PATH" FIXTURE_TEST_STATE="$scratch"
original=$(<"$repository_root/test/fixtures/requests.json")
target="$scratch/repo/test/fixtures/requests.json"
count=0
for scenario in malformed empty-file empty wrong-type invalid-entry multiple-documents duplicate missing-example unknown-example missing-file; do
  case $scenario in
    malformed) printf '{\n' >"$target" ;;
    empty-file) : >"$target" ;;
    empty) printf '[]\n' >"$target" ;;
    wrong-type) printf '{}\n' >"$target" ;;
    invalid-entry) printf '[{}]\n' >"$target" ;;
    multiple-documents) printf '%s\n%s\n' "$original" "$original" >"$target" ;;
    duplicate) jq '. + [.[0]]' <<<"$original" >"$target" ;;
    missing-example) jq '.[0:-1]' <<<"$original" >"$target" ;;
    unknown-example) jq '.[0].file = "../outside.sh"' <<<"$original" >"$target" ;;
    missing-file) rm -f "$target" ;;
  esac
  status=0
  bash "$scratch/repo/test/requests.sh" >"$scratch/out" 2>"$scratch/err" || status=$?
  [[ $status != 0 && ! -s $scratch/out && ! -f $scratch/request ]]
  grep -Eq 'Request fixtures|parse error|Could not open' "$scratch/err"
  count=$((count + 1))
done
printf '%s invalid-fixture cases rejected before running examples.\n' "$count"
