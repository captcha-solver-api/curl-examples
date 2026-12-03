#!/usr/bin/env bash
set -euo pipefail

# Submit a traffic-light coordinate task (CoordinatesTask).
# This sends ONE createTask request.
# Export CAPTCHA_API_KEY first; see "Export configuration" in ../../RUNNING.md.
# Optional local inputs: see the "Traffic lights" row under "Submit one CAPTCHA" there.
# Optional COORDINATES_TRAFFIC_LIGHTS_IMAGE replaces the image; relative paths start at the repository root.
# Optional COORDINATES_TRAFFIC_LIGHTS_INSTRUCTIONS replaces matching instructions.
# Coordinates use the original image pixels, with (0, 0) at its top-left; preserve returned order.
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
image_path=${COORDINATES_TRAFFIC_LIGHTS_IMAGE:-assets/captchas/traffic-lights.png}
instructions_path=${COORDINATES_TRAFFIC_LIGHTS_INSTRUCTIONS:-assets/captchas/traffic-lights-instructions.png}
if [[ $image_path != /* && ! $image_path =~ ^[A-Za-z]:[\\/] ]]; then
  image_path=$repository_root/$image_path
fi
[[ -r $image_path && -s $image_path ]] || {
  printf 'Missing or empty image_path.\n' >&2
  exit 1
}
if [[ $instructions_path != /* && ! $instructions_path =~ ^[A-Za-z]:[\\/] ]]; then
  instructions_path=$repository_root/$instructions_path
fi
[[ -r $instructions_path && -s $instructions_path ]] || {
  printf 'Missing or empty instructions_path.\n' >&2
  exit 1
}

# STEP-03: Encode the images and build the JSON task payload.
# Stream pure Base64 through stdin; keep images and matching instructions out of command arguments.
payload=$(
  {
    base64 <"$image_path" | tr -d '\r\n' || exit 1
    printf '\n'
    base64 <"$instructions_path" | tr -d '\r\n' || exit 1
    printf '\n'
  } |
    # jq reads the encoded image lines and constructs the CAPTCHA-specific JSON fields.
    jq -Rn --arg key "$CAPTCHA_API_KEY" \
      --arg comment "${COORDINATES_TRAFFIC_LIGHTS_COMMENT:-Click on all traffic lights}" \
      'input as $image | input as $instructions
       | {clientKey: $key, task: {type: "CoordinatesTask", body: $image, imgInstructions: $instructions, comment: $comment, minClicks: 1, maxClicks: 2}}'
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
#   "solution": {
#     "coordinates": [
#       {
#         "x": 119,
#         "y": 175
#       },
#       {
#         "x": 420,
#         "y": 143
#       }
#     ]
#   },
#   "createTime": 1796136202,
#   "endTime": 1796136222
# }
# Read solution.coordinates in the returned order, using the original image pixels.
# The top-left corner is (0, 0); any scaling or offsets require corresponding adjustments.
