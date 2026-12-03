#!/usr/bin/env bash
set -euo pipefail
repository_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# Parse fixtures before entering any loop so jq failures stop the suite.
fixtures=$(jq -cse '
  if length == 1 and (.[0] | type == "array" and length > 0 and all(.[];
    type == "object" and (.file | type == "string") and (.env | type == "object")))
  then .[0] else error("Request fixtures must be a non-empty array with file and env fields.") end
' "$repository_root/test/fixtures/requests.json")
fixture_records=$(jq -c '.[]' <<<"$fixtures" | tr -d '\r')
fixture_files=$(jq -r '.[].file' <<<"$fixtures" | tr -d '\r' | LC_ALL=C sort)
expected_files=$(
  cd -- "$repository_root/examples" || exit 1
  find . -type f -name '*.sh' \
    ! -path './recaptcha/recaptcha_v2_proxyless.sh' \
    ! -path './tasks/get_task_result.sh' |
    sed 's|^./||' | LC_ALL=C sort
)
[[ -n $expected_files && $fixture_files == "$expected_files" ]] || {
  printf 'Request fixtures must cover each non-pilot example exactly once.\n' >&2
  exit 1
}
expected_count=$(jq -r 'length * 3' <<<"$fixtures" | tr -d '\r')

scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$scratch/bin" "$scratch/repo with spaces"
cp -R "$repository_root/examples" "$repository_root/assets" "$scratch/repo with spaces/"
printf 'exit 99\n' >"$scratch/repo with spaces/.env"
cp "$repository_root/test/fake-curl.sh" "$scratch/bin/curl"
cp "$repository_root/test/fake-sleep.sh" "$scratch/bin/sleep"
chmod +x "$scratch/bin/curl" "$scratch/bin/sleep"
export PATH="$scratch/bin:$PATH" TEST_STATE="$scratch"
count=0
while IFS= read -r fixture; do
  file=$(jq -r '.file' <<<"$fixture")
  endpoint=$(jq -r '.endpoint // "createTask"' <<<"$fixture")
  for scenario in ready api-error http-error; do
    rm -f "$scratch/requests" "$scratch/payload" "$scratch/sleeps"
    # Each example gets only synthetic configuration in a fresh subshell.
    status=0
    (
      assignments=$(jq -r '.env | to_entries[] | "\(.key)=\(.value)"' <<<"$fixture" | tr -d '\r') || exit 1
      while IFS= read -r assignment; do export "${assignment?}"; done <<<"$assignments"
      export TEST_CASE=$scenario
      cd /
      bash "$scratch/repo with spaces/examples/$file"
    ) >"$scratch/out" 2>"$scratch/err" || status=$?
    [[ $(wc -l <"$scratch/requests") == 1 && ! -f $scratch/sleeps ]]
    grep -qx "https://api.captcha-solver.com/$endpoint" "$scratch/requests"
    jq -e --argjson expected "$fixture" '
      .clientKey == "PRIVATE_API_KEY"
      and (if $expected.endpoint == "getBalance" then keys == ["clientKey"]
        else .task == ($expected.task + (.task | with_entries(
          select(.key as $k | ($expected.assets // {} | has($k))))))
        end)' "$scratch/payload" >/dev/null
    asset_records=$(jq -r '.assets // {} | to_entries[] | [.key, .value] | @tsv' <<<"$fixture" | tr -d '\r')
    while IFS=$'\t' read -r field asset; do
      [[ -n $field ]] || continue
      jq -r --arg field "$field" '.task[$field]' "$scratch/payload" | tr -d '\r\n' | base64 -d >"$scratch/decoded"
      cmp "$scratch/decoded" "$repository_root/assets/captchas/$asset"
    done <<<"$asset_records"
    case $scenario in
      ready)
        ((status == 0))
        if [[ $endpoint == getBalance ]]; then
          jq -e '.errorId == 0 and .balance == 12.34' "$scratch/out" >/dev/null
        else
          jq -e '.errorId == 0 and .taskId == 123' "$scratch/out" >/dev/null
        fi
        ;;
      api-error)
        ((status == 0))
        jq -e '.errorId != 0' "$scratch/out" >/dev/null
        ;;
      http-error) ((status != 0)) ;;
    esac
    count=$((count + 1))
  done
  # A result lookup preserves each CAPTCHA-specific solution without interpreting it.
  if [[ $endpoint == createTask ]]; then
    rm -f "$scratch/requests"
    TEST_CASE=ready TEST_READY_SOLUTION=$(jq -c '.solution' <<<"$fixture") \
    CAPTCHA_API_KEY=PRIVATE_API_KEY bash "$scratch/repo with spaces/examples/tasks/get_task_result.sh" 123 >"$scratch/out"
    [[ $(wc -l <"$scratch/requests") == 1 ]]
    jq -e --argjson expected "$fixture" '.solution == $expected.solution' "$scratch/out" >/dev/null
  fi
  rm -f "$scratch/requests"
  if (
    unset CAPTCHA_API_KEY
    bash "$scratch/repo with spaces/examples/$file"
  ) >"$scratch/out" 2>"$scratch/err"; then exit 1; fi
  [[ ! -f $scratch/requests ]]
  printf 'PASS: %s\n' "$file"
done <<<"$fixture_records"
[[ $count == "$expected_count" ]] || {
  printf 'The request suite did not execute every expected case.\n' >&2
  exit 1
}
printf '%s single-request transport cases passed.\n' "$count"
