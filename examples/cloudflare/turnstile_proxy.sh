#!/usr/bin/env bash
set -euo pipefail

# Submit a standalone Turnstile widget task (TurnstileTask).
# This sends ONE createTask request.
# Read the public site key from the standalone widget.
# Export the variables below first; see the "Turnstile widget" row under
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
: "${TURNSTILE_TARGET_URL:?Set TURNSTILE_TARGET_URL}"
: "${TURNSTILE_SITE_KEY:?Set TURNSTILE_SITE_KEY}"
: "${PROXY_TYPE:?Set PROXY_TYPE}"
: "${PROXY_ADDRESS:?Set PROXY_ADDRESS}"
: "${PROXY_PORT:?Set PROXY_PORT}"

# STEP-02: Build the JSON task payload.
# jq encodes string values safely and preserves JSON numbers, booleans, and objects.
payload=$(
  jq -n \
    --arg key "$CAPTCHA_API_KEY" \
    --arg url "$TURNSTILE_TARGET_URL" \
    --arg sitekey "$TURNSTILE_SITE_KEY" \
    --arg proxyType "$PROXY_TYPE" \
    --arg proxyAddress "$PROXY_ADDRESS" \
    --argjson proxyPort "$PROXY_PORT" \
    --arg proxyLogin "${PROXY_LOGIN:-}" \
    --arg proxyPassword "${PROXY_PASSWORD:-}" \
    '{clientKey: $key, task: ({type: "TurnstileTask", websiteURL: $url, websiteKey: $sitekey, proxyType: $proxyType, proxyAddress: $proxyAddress, proxyPort: $proxyPort}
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
# Demonstration response; values illustrate the solution format for this CAPTCHA.
# {
#   "errorId": 0,
#   "status": "ready",
#   "solution": {
#     "token": "1.6MSQ_8C4jIAg0C2Z6UOKmNT4...01625002a71ff29b39b6a8e8",
#     "userAgent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
#   },
#   "createTime": 1795524468,
#   "endTime": 1795524481
# }
# Read solution.token. For Challenge pages, keep the User-Agent sent in the task unchanged.
