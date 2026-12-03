# Contributing to captcha-solver-curl

See [README.md](README.md) for user configuration and [DEVELOPMENT.md](DEVELOPMENT.md) for the
shell contract and quality tools.

## Prepare a change

1. Fork/clone the repository and create a feature branch.

   ```bash
   git clone https://github.com/captcha-solver-api/curl-examples
   cd curl-examples
   git switch -c feat/example-improvement
   ```

2. Keep the requested scenario self-contained in one shell file. Use direct cURL requests and jq,
   English comments/output, one explicit cURL request, and labelled demonstration responses.
   Test helpers belong in `test/`, not `examples/`.

3. Update the example's README link, environment template, asset references, and result description
   together. Keep real keys, proxy credentials, cookies, targets, and task results out of Git.
   Commit templates and public demo URLs only.

## Validate a change

With the development tools installed:

```bash
bash scripts/lint.sh
bash scripts/format-check.sh
bash scripts/check.sh
```

Run lint after shell changes and the full check before committing. Tests must use fake transport
or local fixtures and must never spend account balance or visit external CAPTCHA pages.
Live checks need explicit authorization and do not replace offline regression coverage.

Offline checks cover the actual examples using synthetic credentials, expected request payloads,
response examples, and source image bytes. Live API, Linux, minimum Bash, and hosted CI validation
remain separate scopes. Report only checks actually performed.

The GitHub workflow is manual-only. Maintainers can run it from Actions when ready;
do not add automatic push/PR triggers without an explicit request.

## Commit and submit

Review the diff, stage only relevant paths, and use English Conventional Commits, for example:

```text
feat: add coordinate captcha example
fix: handle missing task result fields
docs: clarify image instruction pairing
```

Push the feature branch to your fork and open a pull request describing the changed behavior,
validation actually performed, and any remaining limitations. Avoid including unrelated files,
downloaded binaries, ignored plans, or a local `.env`.

## Report an issue

Include the example filename, OS/shell and tool versions, the expected behavior, and a sanitized
error message or reproduction. Never attach credentials, cookies, private targets, full Base64,
paid-task tokens, or request bodies containing secrets.

Receiving a service solution, delivering it to a callback, and verifying acceptance by a target
server are different outcomes. State which one your change or report demonstrates.

Follow the [Code of Conduct](CODE_OF_CONDUCT.md) in all repository interactions.
Report potentially sensitive security issues privately as described in [SECURITY.md](SECURITY.md).
