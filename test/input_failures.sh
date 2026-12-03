#!/usr/bin/env bash
set -euo pipefail
repository_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
scratch=$(mktemp -d /tmp/curl-input-failures.XXXXXX)
[[ $(realpath "$scratch") == /tmp/curl-input-failures.* ]]
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$scratch/repo with spaces" "$scratch/bin" "$scratch/bad-jq" "$scratch/bad-base64"
cp -R "$repository_root/examples" "$repository_root/assets" "$scratch/repo with spaces/"
cat >"$scratch/bin/curl" <<'CURL'
#!/bin/sh
printf 'unexpected request\n' >"$INPUT_TEST_STATE/request"
exit 98
CURL
cat >"$scratch/bad-jq/jq" <<'JQ'
#!/bin/sh
printf 'failed\n' >"$INPUT_TEST_STATE/jq-failure"
exit 2
JQ
cat >"$scratch/bad-base64/base64" <<'BASE64'
#!/bin/sh
printf 'failed\n' >"$INPUT_TEST_STATE/base64-failure"
exit 2
BASE64
chmod +x "$scratch/bin/curl" "$scratch/bad-jq/jq" "$scratch/bad-base64/base64"
export INPUT_TEST_STATE="$scratch"
# Load only synthetic fixture values, never the owner's .env.
assignments=$(jq -r '[.[].env] | add | to_entries[] | "\(.key)=\(.value)"' \
  "$repository_root/test/fixtures/requests.json" | tr -d '\r')
while IFS= read -r assignment; do export "${assignment?}"; done <<<"$assignments"
count=0
expect_no_request() {
  local name=$1 status=0
  shift
  rm -f "$scratch/request" "$scratch/jq-failure" "$scratch/base64-failure"
  "$@" >"$scratch/out" 2>"$scratch/err" || status=$?
  if [[ $status == 0 || -f $scratch/request || -s $scratch/out ]]; then
    printf 'Input failure reached transport or succeeded: %s\n' "$name" >&2
    exit 1
  fi
  count=$((count + 1))
}
example_files=$(find "$scratch/repo with spaces/examples" -type f -name '*.sh' | sort)
[[ -n $example_files ]]
while IFS= read -r example; do
  expect_no_request "$example: jq failure" \
    env PATH="$scratch/bad-jq:$scratch/bin:$PATH" bash "$example" 123
  [[ -f $scratch/jq-failure ]]
done <<<"$example_files"
expect_no_request 'malformed Enterprise payload' \
  env PATH="$scratch/bin:$PATH" RECAPTCHA_V2_ENTERPRISE_PAYLOAD='{' \
  bash "$scratch/repo with spaces/examples/recaptcha/recaptcha_v2_enterprise_proxyless.sh"
expect_no_request 'malformed proxy port' \
  env PATH="$scratch/bin:$PATH" PROXY_PORT=not-a-number \
  bash "$scratch/repo with spaces/examples/recaptcha/recaptcha_v2_proxy.sh"
expect_no_request 'malformed v3 score' \
  env PATH="$scratch/bin:$PATH" RECAPTCHA_V3_MIN_SCORE='{' \
  bash "$scratch/repo with spaces/examples/recaptcha/recaptcha_v3.sh"
image_files=$(find "$scratch/repo with spaces/examples" -type f -name '*.sh' |
  while IFS= read -r example; do
    if grep -q '^ *base64 ' "$example"; then printf '%s\n' "$example"; fi
  done)
[[ -n $image_files ]]
while IFS= read -r example; do
  expect_no_request "$example: Base64 failure" \
    env PATH="$scratch/bad-base64:$scratch/bin:$PATH" bash "$example"
  [[ -f $scratch/base64-failure ]]
done <<<"$image_files"
printf '%s input-failure cases passed without contacting transport.\n' "$count"
