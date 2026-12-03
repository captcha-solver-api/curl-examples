#!/usr/bin/env bash
set -euo pipefail

# Submit a reCAPTCHA v2 task without your own proxy. This sends ONE createTask request.
# Required: exported CAPTCHA_API_KEY and RECAPTCHA_V2_SITE_KEY (widget data-sitekey).
# Optional: RECAPTCHA_V2_TARGET_URL; defaults to the Google demo.
# Export configuration first; see the "reCAPTCHA v2" row under
# "Export configuration" in ../../RUNNING.md.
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

# Require the API key and widget site key exported by the caller.
: "${CAPTCHA_API_KEY:?Set CAPTCHA_API_KEY}" "${RECAPTCHA_V2_SITE_KEY:?Set RECAPTCHA_V2_SITE_KEY from the widget}"

# STEP-02: Build the JSON task payload.
# jq encodes the values as JSON strings and writes the request body to stdout.
payload=$(
  jq -n \
    --arg key "$CAPTCHA_API_KEY" \
    --arg url "${RECAPTCHA_V2_TARGET_URL:-https://www.google.com/recaptcha/api2/demo}" \
    --arg sitekey "$RECAPTCHA_V2_SITE_KEY" \
    '{clientKey: $key, task: {
      type: "RecaptchaV2TaskProxyless",
      websiteURL: $url,
      websiteKey: $sitekey
    }}'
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
# Token abbreviated for readability: about 95% of its middle is omitted with "...".
# {
#   "errorId": 0,
#   "status": "ready",
#   "solution": {
#     "token": "0cAFcWeA4EvVKOV8cQpfxM5FjuSFgxYxPl_DbJPkaXaL877eD_eGBLVaCId1t1...p7q4aW8AGLwAdnwv-r0g6olXCSee_WOIchUezE-vkPInuxdcpqD2XDTLrDr_xE",
#     "gRecaptchaResponse": "0cAFcWeA4EvVKOV8cQpfxM5FjuSFgxYxPl_DbJPkaXaL877eD_eGBLVaCId1t1...p7q4aW8AGLwAdnwv-r0g6olXCSee_WOIchUezE-vkPInuxdcpqD2XDTLrDr_xE"
#   }
# }
# For reCAPTCHA, read solution.gRecaptchaResponse. Some responses also include the
# token alias shown above, cookies, or timing metadata.
