#!/usr/bin/env bash
set -euo pipefail

# Submit a Yandex SmartCaptcha Kaleidoscope task (PazlCaptchaTask).
# This sends ONE createTask request.
# Export CAPTCHA_API_KEY first; see "Export configuration" in ../../RUNNING.md.
# Optional local inputs: see the "Yandex Kaleidoscope" row under
# "Submit one CAPTCHA" there.
# Optional YANDEX_SMARTCAPTCHA_KALEIDOSCOPE_IMAGE replaces the image; relative paths start at the repository root.
# Image and captured steps must stay paired; task.task is a STRING containing a JSON array.
# Source image dimensions differ from API documentation; see ../../README.md#reference-images.
# Proxy mode: Not applicable; this task uses local images.
#
# How it works:
# STEP-01 - Check jq and required configuration.
# STEP-02 - Resolve and check the local image inputs.
# STEP-03 - Encode the images and build the JSON task payload.
# STEP-04 - Send createTask once and print the API response.

# STEP-01: Check jq and required configuration.
command -v jq >/dev/null || {
  printf 'jq is required. Install jq and add it to PATH before running this example.\n' >&2
  exit 127
}

# Require configuration exported by the caller; this file never loads .env.
: "${CAPTCHA_API_KEY:?Set CAPTCHA_API_KEY}"

# STEP-02: Resolve and check the local image inputs.
# Resolve relative asset paths from the repository root, then check file readability.
repository_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
image_path=${YANDEX_SMARTCAPTCHA_KALEIDOSCOPE_IMAGE:-assets/captchas/yandex-smartcaptcha-kaleidoscope.jpg}
if [[ $image_path != /* && ! $image_path =~ ^[A-Za-z]:[\\/] ]]; then
  image_path=$repository_root/$image_path
fi
[[ -r $image_path && -s $image_path ]] || {
  printf 'Missing or empty image_path.\n' >&2
  exit 1
}
steps=${YANDEX_SMARTCAPTCHA_KALEIDOSCOPE_STEPS:-'[7,15,14,0,11,6,6,0,11,15,6,10,1,14,3,12,9,0,15,1,5,1,8,11,12,11,0,12,1,10,1,4,14,6,10,6,10,8,3,0,5,9,7,8,0,3,8,0,9,12,12,11,3,0,8,10]'}

# STEP-03: Encode the images and build the JSON task payload.
# Stream pure Base64 through stdin; keep images and matching instructions out of command arguments.
payload=$(
  {
    base64 <"$image_path" | tr -d '\r\n' || exit 1
    printf '\n'
  } |
    # jq reads the encoded image lines and constructs the CAPTCHA-specific JSON fields.
    jq -Rn --arg key "$CAPTCHA_API_KEY" \
      --arg steps "$steps" \
      'input as $image
       | {clientKey: $key, task: {type: "PazlCaptchaTask", image: $image, task: $steps}}'
)

# STEP-04: Send createTask once and print the API response.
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
#   "solution": "7",
#   "createTime": 1796136249,
#   "endTime": 1796136255
# }
# solution itself is a string containing the arrow-click count, not a nested object.
