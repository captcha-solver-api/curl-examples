# Repository instructions

The primary audience is AI agents learning the exact HTTP request/response contract.
The new format is one explicit cURL request per example, with short English comments showing
createTask success (taskId) and the CAPTCHA-specific ready response from getTaskResult.
Do not reproduce SDK solve/polling/retry logic in new-format examples. Variables are explicitly
exported by the caller; new examples do not load .env implicitly or hide requests in helpers.

All examples use the single-request format. Preserve the CAPTCHA variants and reference assets.
Keep required fields and CAPTCHA-specific response shapes visible in each file.
Examples live in examples/<family>/; the shared result request lives in examples/tasks/.
Keep README.md's index, RUNNING.md's commands, and .env.example aligned with the examples.

The reCAPTCHA v2 proxyless structure is approved and applies to all examples.
Use a short How it works map and matching consecutive STEP-NN comments at the actual code.
Keep map and code step names identical. Token, result, and balance examples have three steps;
image examples add a step for local input preparation before Base64/JSON construction.
After each create request, show the taskId response, the common result-example link and command,
processing/wait guidance, and a multiline CAPTCHA-specific ready response.
Use only relevant stages and fields; result and balance do not create a new task.
Keep abbreviated response tokens clearly marked; do not copy one family's token to another.
For Cloudflare Challenge and GeeTest v3, briefly state that callers extract dynamic parameters
themselves. Keep required variable names visible; do not add extraction tutorials or collectors.

Keep examples self-contained Bash scripts using cURL and jq. Do not introduce a runtime helper
for task creation or polling. Test helpers belong in `test/`.
Build the complete JSON payload successfully before starting cURL. JSON or Base64 failures
must stop the script without making an HTTP request.

After changing shell files run `bash scripts/lint.sh`. Before committing run
`bash scripts/check.sh`, review the diff, and stage explicit paths only.
Run checks in Git Bash, WSL, or Linux with the tools documented in DEVELOPMENT.md.

Tests must execute real example scripts with fake transport and must never call the paid API
or external CAPTCHA pages. Live tests require explicit authorization.

Do not commit `.env`, local plans (`*.tmp`), downloaded tools, credentials, or live task results.
Use English comments and output. A service solution does not prove page acceptance.
