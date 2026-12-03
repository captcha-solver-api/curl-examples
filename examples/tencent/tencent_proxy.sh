#!/usr/bin/env bash
set -euo pipefail

# Submit a Tencent CAPTCHA task (TencentTask).
# This sends ONE createTask request.
# Read appId from TencentCaptcha initialization; use SCRIPT_URL only when the page supplies it.
# Export the variables below first; see the "Tencent" row under
# "Export configuration" in ../../RUNNING.md.
# Proxy mode: Proxy; PROXY_* fields configure the solver, not the cURL connection.
#
# How it works:
# STEP-01 - Check jq and required configuration.
# STEP-02 - Build the JSON task payload.
# STEP-03 - Send createTask once and print the API response.

# STEP-01: Check jq and required configuration.
command -v jq >/dev/null || {
  printf 'jq is required. Install jq and add it to PATH before running this example.\n' >&2
  exit 127
}

# Require configuration exported by the caller; this file never loads .env.
: "${CAPTCHA_API_KEY:?Set CAPTCHA_API_KEY}"
: "${TENCENT_TARGET_URL:?Set TENCENT_TARGET_URL}"
: "${TENCENT_APP_ID:?Set TENCENT_APP_ID}"
: "${PROXY_TYPE:?Set PROXY_TYPE}"
: "${PROXY_ADDRESS:?Set PROXY_ADDRESS}"
: "${PROXY_PORT:?Set PROXY_PORT}"

# STEP-02: Build the JSON task payload.
# jq encodes string values safely and preserves JSON numbers, booleans, and objects.
payload=$(
  jq -n \
    --arg key "$CAPTCHA_API_KEY" \
    --arg url "$TENCENT_TARGET_URL" \
    --arg appId "$TENCENT_APP_ID" \
    --arg captchaScript "${TENCENT_SCRIPT_URL:-}" \
    --arg proxyType "$PROXY_TYPE" \
    --arg proxyAddress "$PROXY_ADDRESS" \
    --argjson proxyPort "$PROXY_PORT" \
    --arg proxyLogin "${PROXY_LOGIN:-}" \
    --arg proxyPassword "${PROXY_PASSWORD:-}" \
    '{clientKey: $key, task: ({type: "TencentTask", websiteURL: $url, appId: $appId, proxyType: $proxyType, proxyAddress: $proxyAddress, proxyPort: $proxyPort}
      + (if $captchaScript == "" then {} else {captchaScript: $captchaScript} end)
      + (if $proxyLogin == "" then {} else {proxyLogin: $proxyLogin} end)
      + (if $proxyPassword == "" then {} else {proxyPassword: $proxyPassword} end))}'
)

# STEP-03: Send createTask once and print the API response.
# Send the prepared JSON through stdin only after its construction succeeds.
curl -q --silent --show-error --fail-with-body \
  --request POST 'https://api.captcha-solver.com/createTask' \
  --header 'Content-Type: application/json' \
  --data-binary @- <<<"$payload"

# On successful submission, createTask returns a task ID, not the solution:
# {
#   "errorId": 0,
#   "taskId": 123
# }
#
# Use the returned taskId to get the solution with the separate request example:
# ../tasks/get_task_result.sh
# Run from the repository root, replacing 123 with your actual taskId:
# bash examples/tasks/get_task_result.sh 123
#
# Solving takes time. If getTaskResult returns "status": "processing", wait at least
# five seconds and request the SAME taskId again. This file does not poll automatically.
#
# When solving succeeds, getTaskResult returns a response like this:
# Example response; the ticket is abbreviated for readability.
# {
#   "errorId": 0,
#   "status": "ready",
#   "solution": {
#     "ret": 0,
#     "appid": "123456789",
#     "ticket": "t03...2xx",
#     "randstr": "@Ab1"
#   },
#   "createTime": 1796137590,
#   "endTime": 1796137646
# }
# Read appid, ticket, and randstr as strings and ret as a number from solution.
