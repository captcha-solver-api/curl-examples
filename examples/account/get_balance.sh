#!/usr/bin/env bash
set -euo pipefail

# Read the account balance with ONE getBalance request; no CAPTCHA task is created.
# Export CAPTCHA_API_KEY first; see "Check balance" in ../../RUNNING.md.
#
# How it works:
# STEP-01 - Check jq and required configuration.
# STEP-02 - Build the JSON balance request.
# STEP-03 - Send getBalance once and print the API response.

# STEP-01: Check jq and required configuration.
command -v jq >/dev/null || {
  printf 'jq is required. Install jq and add it to PATH before running this example.\n' >&2
  exit 127
}

# Require configuration exported by the caller; this file never loads .env.
: "${CAPTCHA_API_KEY:?Set CAPTCHA_API_KEY}"

# STEP-02: Build the JSON balance request.
# jq puts the API key in clientKey; balance lookup has no CAPTCHA task.
payload=$(
  jq -n --arg key "$CAPTCHA_API_KEY" '{clientKey: $key}'
)

# STEP-03: Send getBalance once and print the API response.
# Send the prepared JSON through stdin only after its construction succeeds.
curl -q --silent --show-error --fail-with-body \
  --request POST 'https://api.captcha-solver.com/getBalance' \
  --header 'Content-Type: application/json' \
  --data-binary @- <<<"$payload"

# On success, getBalance returns the account balance as a number:
# {
#   "errorId": 0,
#   "balance": 12.34
# }
# Read the top-level balance field; this method creates no task or taskId.
