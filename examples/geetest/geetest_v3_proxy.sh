#!/usr/bin/env bash
set -euo pipefail

# Submit a GeeTest v3 task (GeeTestTask).
# This sends ONE createTask request.
# Extract the dynamic CAPTCHA parameters yourself before running this example.
# Export the variables below first; see the "GeeTest v3" row under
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
: "${GEETEST_V3_TARGET_URL:?Set GEETEST_V3_TARGET_URL}"
: "${GEETEST_V3_GT:?Set GEETEST_V3_GT}"
: "${GEETEST_V3_CHALLENGE:?Set GEETEST_V3_CHALLENGE}"
: "${PROXY_TYPE:?Set PROXY_TYPE}"
: "${PROXY_ADDRESS:?Set PROXY_ADDRESS}"
: "${PROXY_PORT:?Set PROXY_PORT}"

# STEP-02: Build the JSON task payload.
# jq encodes string values safely and preserves JSON numbers, booleans, and objects.
payload=$(
  jq -n \
    --arg key "$CAPTCHA_API_KEY" \
    --arg url "$GEETEST_V3_TARGET_URL" \
    --arg gt "$GEETEST_V3_GT" \
    --arg challenge "$GEETEST_V3_CHALLENGE" \
    --arg proxyType "$PROXY_TYPE" \
    --arg proxyAddress "$PROXY_ADDRESS" \
    --argjson proxyPort "$PROXY_PORT" \
    --arg proxyLogin "${PROXY_LOGIN:-}" \
    --arg proxyPassword "${PROXY_PASSWORD:-}" \
    '{clientKey: $key, task: ({type: "GeeTestTask", websiteURL: $url, gt: $gt, challenge: $challenge, version: 3, proxyType: $proxyType, proxyAddress: $proxyAddress, proxyPort: $proxyPort}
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
#     "challenge": "a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6|sample",
#     "validate": "a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6",
#     "seccode": "1234567890abcdef1234567890abcdef1234"
#   },
#   "createTime": 1795610913,
#   "endTime": 1795610938
# }
# Read the challenge, validate, and seccode strings together from solution.
