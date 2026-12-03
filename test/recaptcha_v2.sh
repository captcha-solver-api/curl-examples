#!/usr/bin/env bash
set -euo pipefail
repository_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$scratch/bin" "$scratch/repo/examples/recaptcha" "$scratch/repo/examples/tasks"
cp "$repository_root/examples/recaptcha/recaptcha_v2_proxyless.sh" "$scratch/repo/examples/recaptcha/"
cp "$repository_root/examples/tasks/get_task_result.sh" "$scratch/repo/examples/tasks/"
cp "$repository_root/test/fake-curl.sh" "$scratch/bin/curl"
cp "$repository_root/test/fake-sleep.sh" "$scratch/bin/sleep"
chmod +x "$scratch/bin/curl" "$scratch/bin/sleep"
export PATH="$scratch/bin:$PATH" TEST_STATE="$scratch"
export CAPTCHA_API_KEY=PRIVATE_API_KEY RECAPTCHA_V2_SITE_KEY='site "key" with spaces'
export RECAPTCHA_V2_TARGET_URL=https://example.org/authorized
export RECAPTCHA_V2_IS_INVISIBLE=true CAPTCHA_LANGUAGE_POOL=ru
create_example="$scratch/repo/examples/recaptcha/recaptcha_v2_proxyless.sh"
result_example="$scratch/repo/examples/tasks/get_task_result.sh"

# The pilot submits only the minimal documented task and makes one request.
export TEST_CASE=ready
(cd / && bash "$create_example") >"$scratch/out" 2>"$scratch/err"
jq -e '.errorId == 0 and .taskId == 123' "$scratch/out" >/dev/null
jq -e --arg sitekey "$RECAPTCHA_V2_SITE_KEY" \
  '.clientKey == "PRIVATE_API_KEY" and .task == {
    type: "RecaptchaV2TaskProxyless", websiteURL: "https://example.org/authorized", websiteKey: $sitekey
  } and (has("languagePool") | not)' "$scratch/payload" >/dev/null
[[ $(wc -l <"$scratch/requests") == 1 ]]
grep -qx 'https://api.captcha-solver.com/createTask' "$scratch/requests"
if [[ -s $scratch/err ]]; then
  cat "$scratch/err" >&2
  exit 1
fi
[[ ! -f $scratch/sleeps ]]
printf 'PASS: one createTask request\n'

# Result lookup never creates a task or loops, even if the response is processing.
for TEST_CASE in ready processing api-error http-error; do
  export TEST_CASE
  rm -f "$scratch/requests" "$scratch/processed"
  result=0
  (cd / && bash "$result_example" 123) >"$scratch/out" 2>"$scratch/err" || result=$?
  [[ $(wc -l <"$scratch/requests") == 1 ]]
  grep -qx 'https://api.captcha-solver.com/getTaskResult' "$scratch/requests"
  [[ ! -f $scratch/sleeps ]]
  case $TEST_CASE in
    ready)
      ((result == 0))
      jq -e '.status == "ready" and .solution.gRecaptchaResponse == "test-token"' "$scratch/out" >/dev/null
      ;;
    processing)
      ((result == 0))
      jq -e '.status == "processing"' "$scratch/out" >/dev/null
      ;;
    api-error)
      ((result == 0))
      jq -e '.errorId != 0' "$scratch/out" >/dev/null
      ;;
    http-error) ((result != 0)) ;;
  esac
  printf 'PASS: one getTaskResult request (%s)\n' "$TEST_CASE"
done

# Reject invalid IDs and missing required configuration before contacting transport.
rm -f "$scratch/requests"
if bash "$result_example" not-a-number >"$scratch/out" 2>"$scratch/err"; then exit 1; fi
[[ ! -f $scratch/requests ]]
if (
  unset CAPTCHA_API_KEY
  bash "$create_example"
) >"$scratch/out" 2>"$scratch/err"; then exit 1; fi
[[ ! -f $scratch/requests ]]
printf 'Single-request pilot contract cases passed.\n'
