#!/usr/bin/env bash
set -euo pipefail

# Make ONE status request for an existing task. No task is created or retried.
# Required: exported CAPTCHA_API_KEY and the numeric taskId returned by createTask.
# Usage from the repository root: bash examples/tasks/get_task_result.sh 123
# See "Get the result" in ../../RUNNING.md for waiting and solution formats.
#
# How it works:
# STEP-01 - Check jq, the API key, and the task ID.
# STEP-02 - Build the JSON result request.
# STEP-03 - Send getTaskResult once and print the API response.

# STEP-01: Check jq, the API key, and the task ID.
command -v jq >/dev/null || {
  printf 'jq is required. Install jq and add it to PATH before running this example.\n' >&2
  exit 127
}

task_id=${1:?Usage: bash examples/tasks/get_task_result.sh TASK_ID}
[[ $task_id =~ ^[1-9][0-9]*$ ]] || {
  printf 'taskId must be a positive integer.\n' >&2
  exit 1
}
# Require configuration exported by the caller; this file never loads .env.
: "${CAPTCHA_API_KEY:?Set CAPTCHA_API_KEY}"

# STEP-02: Build the JSON result request.
# jq sends taskId as a JSON number, not a string.
payload=$(
  jq -n \
    --arg key "$CAPTCHA_API_KEY" \
    --argjson id "$task_id" \
    '{clientKey: $key, taskId: $id}'
)

# STEP-03: Send getTaskResult once and print the API response.
# Send the prepared JSON through stdin only after its construction succeeds.
curl -q --silent --show-error --fail-with-body \
  --request POST 'https://api.captcha-solver.com/getTaskResult' \
  --header 'Content-Type: application/json' \
  --data-binary @- <<<"$payload"

# If the task is still processing, getTaskResult returns:
# {
#   "errorId": 0,
#   "status": "processing"
# }
# Wait at least five seconds and run this command again with the SAME taskId.
#
# When solving succeeds, getTaskResult returns a CAPTCHA-specific solution.
# Example for reCAPTCHA; the token is abbreviated with about 95% omitted:
# {
#   "errorId": 0,
#   "status": "ready",
#   "solution": {
#     "token": "0cAFcWeA4EvVKOV8cQpfxM5FjuSFgxYxPl_DbJPkaXaL877eD_eGBLVaCId1t1...p7q4aW8AGLwAdnwv-r0g6olXCSee_WOIchUezE-vkPInuxdcpqD2XDTLrDr_xE",
#     "gRecaptchaResponse": "0cAFcWeA4EvVKOV8cQpfxM5FjuSFgxYxPl_DbJPkaXaL877eD_eGBLVaCId1t1...p7q4aW8AGLwAdnwv-r0g6olXCSee_WOIchUezE-vkPInuxdcpqD2XDTLrDr_xE"
#   }
# }
# Other CAPTCHA types have different solution fields; see their createTask examples.
# See ../../RUNNING.md for the solution formats. This file does not poll automatically.
