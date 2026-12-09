#!/usr/bin/env bash
set -euo pipefail
repository_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# Read with Bash so native Windows jq need not open a Unicode checkout path.
comment_contract=$(<"$repository_root/test/comment-response-contract.jq")
pilot='{"file":"recaptcha/recaptcha_v2_proxyless.sh","task":{"type":"RecaptchaV2TaskProxyless"}}'
result='{"file":"tasks/get_task_result.sh","endpoint":"getTaskResult","task":{"type":"RecaptchaV2TaskProxyless"}}'
balance='{"endpoint":"getBalance"}'
fixtures=$(jq -ce --argjson pilot "$pilot" --argjson result "$result" \
  '. + [$pilot, $result]' "$repository_root/test/fixtures/requests.json")
fixture_files=$(jq -r '.[].file' <<<"$fixtures" | tr -d '\r' | LC_ALL=C sort)
expected_files=$(
  cd -- "$repository_root/examples" || exit 1
  find . -type f -name '*.sh' | sed 's|^./||' | LC_ALL=C sort
)
[[ -n $expected_files && $fixture_files == "$expected_files" ]] || {
  printf 'Response comment checks must cover every example exactly once.\n' >&2
  exit 1
}
fixture_records=$(jq -c '.[]' <<<"$fixtures" | tr -d '\r')
validate_comments() {
  awk -f "$repository_root/test/comment-responses.awk" "$1" |
    jq -se --argjson expected "$2" "$comment_contract" >/dev/null
}
count=0
while IFS= read -r fixture; do
  file=$(jq -r '.file' <<<"$fixture" | tr -d '\r')
  validate_comments "$repository_root/examples/$file" "$fixture"
  count=$((count + 1))
done <<<"$fixture_records"
printf '%s example response comment contracts passed.\n' "$count"

# Regressions: these broken comments previously passed the complete offline suite.
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
for file in recaptcha/recaptcha_v2_proxyless.sh tasks/get_task_result.sh account/get_balance.sh; do
  if [[ $file == account/get_balance.sh ]]; then
    expected=$balance
    mutation='s/^# *"balance": .*/#   "balance": "not-a-number"/'
  else
    expected=$pilot
    [[ $file != tasks/get_task_result.sh ]] || expected=$result
    mutation='s/^# *"gRecaptchaResponse": .*/#     "gRecaptchaResponse": 7/'
  fi
  sed "$mutation" "$repository_root/examples/$file" >"$scratch/broken.sh"
  if validate_comments "$scratch/broken.sh" "$expected"; then
    printf 'Invalid response comment was accepted: %s\n' "$file" >&2
    exit 1
  fi
done
sed 's/"status": "processing"/"status": "unknown"/' \
  "$repository_root/examples/tasks/get_task_result.sh" >"$scratch/broken.sh"
if validate_comments "$scratch/broken.sh" "$result"; then
  printf 'Invalid processing response comment was accepted.\n' >&2
  exit 1
fi
for version in v1 v2; do
  file="friendly/friendly_captcha_${version}_proxyless.sh"
  expected=$(jq -c --arg file "$file" '.[] | select(.file == $file)' <<<"$fixtures")
  sed 's/^# *"token": .*/#     "token": 7/' \
    "$repository_root/examples/$file" >"$scratch/broken.sh"
  if validate_comments "$scratch/broken.sh" "$expected"; then
    printf 'Invalid Friendly Captcha token comment was accepted: %s\n' "$file" >&2
    exit 1
  fi
done
printf '6 invalid response comment regressions rejected.\n'
