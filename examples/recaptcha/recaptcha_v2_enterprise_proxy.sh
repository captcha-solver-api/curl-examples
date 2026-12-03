#!/usr/bin/env bash
set -euo pipefail

# Submit a reCAPTCHA v2 Enterprise task (RecaptchaV2EnterpriseTask).
# This sends ONE createTask request.
# Read site key and enterprisePayload (including s) from grecaptcha.enterprise.render().
# Export the variables below first; see the "reCAPTCHA v2 Enterprise" row under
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
: "${RECAPTCHA_V2_ENTERPRISE_TARGET_URL:?Set RECAPTCHA_V2_ENTERPRISE_TARGET_URL}"
: "${RECAPTCHA_V2_ENTERPRISE_SITE_KEY:?Set RECAPTCHA_V2_ENTERPRISE_SITE_KEY}"
: "${PROXY_TYPE:?Set PROXY_TYPE}"
: "${PROXY_ADDRESS:?Set PROXY_ADDRESS}"
: "${PROXY_PORT:?Set PROXY_PORT}"
enterprisePayload=${RECAPTCHA_V2_ENTERPRISE_PAYLOAD:-'{}'}

# STEP-02: Build the JSON task payload.
# jq encodes string values safely and preserves JSON numbers, booleans, and objects.
payload=$(
  jq -n \
    --arg key "$CAPTCHA_API_KEY" \
    --arg url "$RECAPTCHA_V2_ENTERPRISE_TARGET_URL" \
    --arg sitekey "$RECAPTCHA_V2_ENTERPRISE_SITE_KEY" \
    --argjson enterprisePayload "$enterprisePayload" \
    --arg proxyType "$PROXY_TYPE" \
    --arg proxyAddress "$PROXY_ADDRESS" \
    --argjson proxyPort "$PROXY_PORT" \
    --arg proxyLogin "${PROXY_LOGIN:-}" \
    --arg proxyPassword "${PROXY_PASSWORD:-}" \
    '{clientKey: $key, task: ({type: "RecaptchaV2EnterpriseTask", websiteURL: $url, websiteKey: $sitekey, enterprisePayload: $enterprisePayload, proxyType: $proxyType, proxyAddress: $proxyAddress, proxyPort: $proxyPort}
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
# ReCAPTCHA token abbreviated for illustration; about 95% is omitted with "...".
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
