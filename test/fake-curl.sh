#!/usr/bin/env bash
set -euo pipefail
payload=$(cat)
arguments=" $* "
[[ $arguments == *" --request POST "* && $arguments == *" --header Content-Type: application/json "* && $arguments == *" --data-binary @- "* ]] || {
  printf 'Expected POST JSON with a payload on stdin.\n' >&2
  exit 64
}
endpoint=''
for argument in "$@"; do
  case $argument in https://api.captcha-solver.com/*) endpoint=$argument ;; esac
done
[[ -n $endpoint ]] || {
  printf 'Fake transport requires a recognized API URL.\n' >&2
  exit 64
}
printf '%s\n' "$endpoint" >>"$TEST_STATE/requests"
if [[ $endpoint == */createTask || $endpoint == */getBalance ]]; then
  printf '%s' "$payload" >"$TEST_STATE/payload"
  case $TEST_CASE in
    http-error)
      printf 'PRIVATE_API_KEY' >&2
      exit 22
      ;;
    api-error)
      printf '{"errorId":1,"errorCode":"ERROR_ZERO_BALANCE","errorDescription":"PRIVATE_API_KEY"}'
      exit
      ;;
    bad-json)
      printf 'not json'
      exit
      ;;
    missing-error)
      printf '{"taskId":123}'
      exit
      ;;
    bad-id)
      printf '{"errorId":0,"taskId":"123"}'
      exit
      ;;
  esac
  if [[ $endpoint == */getBalance ]]; then
    printf '{"errorId":0,"balance":12.34}'
  else
    printf '{"errorId":0,"taskId":123}'
  fi
else
  jq -e '.taskId == 123 and (.taskId | type == "number")' >/dev/null <<<"$payload"
  case $TEST_CASE in
    http-error)
      printf 'PRIVATE_API_KEY' >&2
      exit 22
      ;;
    api-error)
      printf '{"errorId":1,"errorCode":"ERROR_ZERO_BALANCE"}'
      exit
      ;;
    poll-error)
      printf '{"errorId":1}'
      exit
      ;;
    bad-status)
      printf '{"errorId":0,"status":"failed"}'
      exit
      ;;
    no-token)
      printf '{"errorId":0,"status":"ready","solution":{}}'
      exit
      ;;
    processing)
      if [[ ! -f $TEST_STATE/processed ]]; then
        touch "$TEST_STATE/processed"
        printf '{"errorId":0,"status":"processing"}'
        exit
      fi
      ;;
  esac
  if [[ -v TEST_READY_SOLUTION ]]; then
    jq -n --argjson solution "$TEST_READY_SOLUTION" '{errorId: 0, status: "ready", solution: $solution}'
  else
    printf '{"errorId":0,"status":"ready","solution":{"gRecaptchaResponse":"test-token"}}'
  fi
fi
