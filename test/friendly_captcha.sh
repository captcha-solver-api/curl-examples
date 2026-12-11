#!/usr/bin/env bash
set -euo pipefail
repository_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$scratch/bin" "$scratch/repo with spaces"
cp -R "$repository_root/examples" "$scratch/repo with spaces/"
printf 'exit 99\n' >"$scratch/repo with spaces/.env"
cp "$repository_root/test/fake-curl.sh" "$scratch/bin/curl"
cp "$repository_root/test/fake-sleep.sh" "$scratch/bin/sleep"
chmod +x "$scratch/bin/curl" "$scratch/bin/sleep"
export PATH="$scratch/bin:$PATH" TEST_STATE="$scratch"
fixtures=$(jq -ce '[.[] | select(.task.type | strings | startswith("FriendlyCaptcha"))]
  | if length == 4 then . else error("Expected four Friendly Captcha fixtures.") end' \
  "$repository_root/test/fixtures/requests.json")
fixture_records=$(jq -c '.[]' <<<"$fixtures" | tr -d '\r')
configurations=0
failures=0

# Every check runs the real standalone example with synthetic configuration.
load_configuration() {
  local assignments assignment
  assignments=$(jq -r '.env | to_entries[] | "\(.key)=\(.value)"' <<<"$fixture" | tr -d '\r')
  while IFS= read -r assignment; do export "${assignment?}"; done <<<"$assignments"
  unset "${prefix}_MODULE_SCRIPT" "${prefix}_NOMODULE_SCRIPT"
}

while IFS= read -r fixture; do
  file=$(jq -r '.file' <<<"$fixture" | tr -d '\r')
  version=$(jq -r '.task.version' <<<"$fixture" | tr -d '\r')
  prefix="FRIENDLY_CAPTCHA_${version^^}"
  for mode in none module nomodule both; do
    module_script=''
    nomodule_script=''
    if [[ $mode == module || $mode == both ]]; then
      module_script='https://example.org/widget.module.js?value="quoted"&mode=module'
    fi
    if [[ $mode == nomodule || $mode == both ]]; then
      nomodule_script='https://example.org/widget.js?mode=nomodule&value=2'
    fi
    rm -f "$scratch/requests" "$scratch/payload" "$scratch/sleeps"
    (
      load_configuration
      export "${prefix}_MODULE_SCRIPT=$module_script" "${prefix}_NOMODULE_SCRIPT=$nomodule_script"
      export TEST_CASE=ready
      cd /
      bash "$scratch/repo with spaces/examples/$file"
    ) >"$scratch/out" 2>"$scratch/err"
    [[ $(wc -l <"$scratch/requests") == 1 && ! -f $scratch/sleeps ]]
    jq -e --argjson expected "$fixture" --arg module "$module_script" --arg nomodule "$nomodule_script" '
      .clientKey == "PRIVATE_API_KEY" and .task == (
        $expected.task | del(.moduleScript, .nomoduleScript)
        | . + (if $module == "" then {} else {moduleScript: $module} end)
        + (if $nomodule == "" then {} else {nomoduleScript: $nomodule} end))' \
      "$scratch/payload" >/dev/null
    jq -e '.errorId == 0 and .taskId == 123' "$scratch/out" >/dev/null
    configurations=$((configurations + 1))
  done

  required_fields=("${prefix}_TARGET_URL" "${prefix}_SITE_KEY")
  if [[ $file == *_proxy.sh ]]; then
    required_fields+=(PROXY_TYPE PROXY_ADDRESS PROXY_PORT)
  fi
  for field in "${required_fields[@]}"; do
    rm -f "$scratch/requests"
    status=0
    (
      load_configuration
      unset "$field"
      bash "$scratch/repo with spaces/examples/$file"
    ) >"$scratch/out" 2>"$scratch/err" || status=$?
    [[ $status != 0 && ! -f $scratch/requests && ! -s $scratch/out ]]
    grep -q "$field" "$scratch/err"
    failures=$((failures + 1))
  done

  if [[ $file == *_proxy.sh ]]; then
    rm -f "$scratch/requests"
    status=0
    (
      load_configuration
      export PROXY_PORT=not-a-number
      bash "$scratch/repo with spaces/examples/$file"
    ) >"$scratch/out" 2>"$scratch/err" || status=$?
    [[ $status != 0 && ! -f $scratch/requests && ! -s $scratch/out ]]
    failures=$((failures + 1))
  fi
done <<<"$fixture_records"
[[ $configurations == 16 && $failures == 16 ]]
printf '%s Friendly Captcha script configurations passed; %s invalid inputs stopped before transport.\n' \
  "$configurations" "$failures"
