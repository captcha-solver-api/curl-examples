#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
bash scripts/lint.sh
bash scripts/format-check.sh
bash test/missing_jq.sh
bash test/input_failures.sh
bash test/fixture_validation.sh
bash test/recaptcha_v2.sh
bash test/requests.sh
bash test/friendly_captcha.sh
bash test/comment_validation.sh
bash test/assets.sh
printf 'All offline checks passed.\n'
