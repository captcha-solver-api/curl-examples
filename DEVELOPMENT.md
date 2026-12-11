# Development

The primary audience is AI agents reading the HTTP contract. Every example performs one
explicit cURL request. Submission files include labelled demonstration createTask and
CAPTCHA-specific ready responses. The common result script performs one getTaskResult lookup.
Balance performs one getBalance lookup.

Use self-contained Bash and jq. Do not add runtime task helpers, polling, retries, implicit
.env loading, response filtering, browser collectors, or website submission.
Export variables in the caller; see [README.md](README.md).
Keep numbers, booleans, objects, and strings faithful to the API. Stream Base64 through stdin;
keep images, instructions, and captured puzzle sequences paired.
Construct the complete JSON payload before cURL starts. Keep Base64 on stdin to jq,
and send the prepared payload through stdin to cURL only after construction succeeds.

All examples follow the approved reCAPTCHA v2 proxyless structure: a short How it works map
and matching STEP comments at the actual code. Steps cover prerequisite/configuration checks,
JSON construction, and one HTTP request; image files also resolve and validate their inputs
before encoding them. Map and code labels must match exactly.
After createTask, include its taskId response, the common result-example link and command,
processing/wait guidance, and a multiline ready response for the specific CAPTCHA.
Result lookup and balance show only their own request and response stages.
Real token excerpts are abbreviated for illustration; other sample values are demonstrations.
For Cloudflare Challenge and GeeTest v3, a brief note to extract dynamic parameters independently
is sufficient; keep extraction procedures out of these HTTP examples.

## Tools and checks

Use Bash 4.4+, cURL 7.76+, jq 1.6+, GNU coreutils, ShellCheck 0.11.0, and shfmt 3.12.0.
On Windows use Git Bash or WSL. Put downloaded quality tools on PATH; ignored .tools/ is
available for local binaries. Image tests also need base64, cmp, and sha256sum.

```bash
bash scripts/lint.sh
bash scripts/format-check.sh
bash scripts/check.sh
# Apply formatting when needed:
shfmt -w -i 2 -ci examples scripts test
```

Run lint after shell edits and the full check before committing. Review the diff and stage
explicit paths. Do not commit .env, *.tmp plans, downloaded tools, credentials, or live results.

## Offline coverage

test/input_failures.sh executes all real examples with a failing JSON generator, malformed
JSON settings, and failing Base64 encoding. Every case must stop before contacting transport.
test/fixture_validation.sh checks malformed, empty, duplicate, incomplete, and unknown fixtures.
test/requests.sh validates fixtures before looping, requires exact example-file coverage,
and checks that every expected transport case actually ran.

test/missing_jq.sh runs every real example with jq absent from PATH and a fake curl available.
Each must exit before contacting transport, without depending on credentials or image tools.

test/recaptcha_v2.sh covers minimal submission, numeric task IDs, required configuration,
and one result lookup for ready, processing, API errors, and HTTP failures.
test/requests.sh executes the remaining 27 examples in an isolated repository path with spaces,
from another working directory. A poisoned .env proves there is no implicit configuration load.
Fixtures in test/fixtures/requests.json define synthetic configuration and expected JSON fields.
Tests check one request per run, absence of sleeps, payload value types, proxy authentication,
raw API errors, HTTP failure exit status, byte-exact Base64 image/instruction pairing,
and CAPTCHA-specific result pass-through, including string puzzles.
test/comment_validation.sh checks multiline response contracts in all 29 examples, including
the pilot, common result lookup (processing and ready), and numeric account balance.
Six negative regressions ensure invalid token/balance types and processing status are rejected.
test/friendly_captcha.sh checks optional script URLs independently on all four Friendly Captcha
variants, missing required settings, and malformed proxy ports before transport.
Comment responses are checked by schema, not by exact token values, timestamps, or click coordinates.
The comment JSON extractor is test/comment-responses.awk; it never runs example code.
test/assets.sh verifies all nine source asset hashes and references.

Tests use fake curl/sleep commands and never read the real local .env, spend account balance,
or visit external CAPTCHA pages. Live tests need explicit authorization.
Source asset hashes and synthetic transport checks do not prove live API or website acceptance.
Yandex dimension discrepancies and asset provenance are documented in README.md#reference-images.
The maintainer reports manual API checks; exact live coverage is not established by this suite.

## Manual CI

.github/workflows/offline-checks.yml uses workflow_dispatch only. Its Ubuntu 24.04 matrix
runs system Bash and a separately built Bash 4.4 with pinned lint/format tools.
Run it through Actions → Offline shell checks → Run workflow.
Bootstrap downloads need network access; tests need no API key or Actions secrets.
The full offline matrix passed on Ubuntu 24.04 on 2026-12-02 with Bash 5.2.21 and Bash 4.4.0,
cURL 8.5.0, and jq 1.7. See the [CI run](https://github.com/captcha-solver-api/curl-examples/actions/runs/46920758638)
for the checked revision `bdedd7c` and both job logs.
Keep automatic triggers disabled until the owner requests them.

Hosted API documentation is a read-only reference and is not changed by repository work.
