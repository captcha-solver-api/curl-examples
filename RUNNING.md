# Running the examples

Run these commands in **Git Bash, WSL, or Linux Bash**, from the repository root.
Use Bash 4.4+, cURL 7.76+, jq 1.6+, and standard Unix utilities.
Image examples also use `base64` and `tr`.

Check that jq is available before loading configuration:

```bash
jq --version
```

If you already downloaded `jq.exe` to this clone's ignored `.tools/` directory, add that directory
to PATH in the current Git Bash terminal, then check again:

```bash
export PATH="$PWD/.tools:$PATH"
jq --version
```

The portable binary is local to your clone and is not included in Git. For a fresh installation,
install jq separately and put its executable directory on PATH.

Each CAPTCHA command below sends **one paid createTask request**. Choose one command at a time.
It returns a task ID; obtaining the solution is a separate command.
The examples print API JSON and stop after their one request.

## Export configuration

Keep your existing local `.env`. If starting from a fresh clone, copy [.env.example](.env.example)
to `.env` and edit the selected example's settings. Replace all `YOUR_*` values and `example.com`
page URLs. A URL and API key alone are insufficient for token examples: also supply the widget
or session parameters below.

Explicitly export the trusted file in the terminal where you will run the example:

```bash
set -a
source .env
set +a
```

Source executes Bash code and replaces earlier shell assignments. Run this again after editing
the file, or export individual variables afterward. Scripts never load `.env` themselves.
Quote values containing spaces or shell characters. Keep credentials and session values out of Git.

Every command requires `CAPTCHA_API_KEY`. The table lists additional settings for token tasks.
The API's optional fields that are not implemented in these minimal examples must be added to the
request explicitly; setting an unused environment variable does not add it to the JSON.

| Configuration group | Required exported variables | Source / optional settings |
| --- | --- | --- |
| reCAPTCHA v2 | `RECAPTCHA_V2_TARGET_URL`, `RECAPTCHA_V2_SITE_KEY` | Widget `data-sitekey`. Proxyless defaults to the Google demo when URL is unset. |
| reCAPTCHA v2 Enterprise | `RECAPTCHA_V2_ENTERPRISE_TARGET_URL`, `RECAPTCHA_V2_ENTERPRISE_SITE_KEY` | Optional `RECAPTCHA_V2_ENTERPRISE_PAYLOAD` is a JSON object from Enterprise initialization, e.g. `{"s":"CAPTURED_VALUE"}`; default `{}`. |
| reCAPTCHA v3 | `RECAPTCHA_V3_TARGET_URL`, `RECAPTCHA_V3_SITE_KEY` | `RECAPTCHA_V3_MIN_SCORE`: `0.3` (default), `0.7`, or `0.9`. Optional `RECAPTCHA_V3_PAGE_ACTION` from execute, `RECAPTCHA_V3_IS_ENTERPRISE`: `true`/`false` (default). |
| Turnstile widget | `TURNSTILE_TARGET_URL`, `TURNSTILE_SITE_KEY` | Standalone widget initialization. |
| Cloudflare Challenge | `TURNSTILE_CHALLENGE_TARGET_URL`, `TURNSTILE_CHALLENGE_SITE_KEY`, `TURNSTILE_CHALLENGE_ACTION`, `TURNSTILE_CHALLENGE_DATA`, `TURNSTILE_CHALLENGE_PAGEDATA`, `TURNSTILE_CHALLENGE_USER_AGENT` | Extract the current CAPTCHA parameters yourself before running. |
| Yandex token | `YANDEX_SMARTCAPTCHA_TARGET_URL`, `YANDEX_SMARTCAPTCHA_SITE_KEY` | SmartCaptcha widget initialization. |
| GeeTest v3 | `GEETEST_V3_TARGET_URL`, `GEETEST_V3_GT`, `GEETEST_V3_CHALLENGE` | Extract the current CAPTCHA parameters yourself before running. |
| GeeTest v4 | `GEETEST_V4_TARGET_URL`, `GEETEST_V4_CAPTCHA_ID` | Loader/init parameters; sent as `initParameters.captcha_id` with numeric `version: 4`. |
| Friendly Captcha v1 | `FRIENDLY_CAPTCHA_V1_TARGET_URL`, `FRIENDLY_CAPTCHA_V1_SITE_KEY` | Widget `data-sitekey`; sends `version: "v1"`. Optional `FRIENDLY_CAPTCHA_V1_MODULE_SCRIPT` / `FRIENDLY_CAPTCHA_V1_NOMODULE_SCRIPT` supply the corresponding script URLs independently. |
| Friendly Captcha v2 | `FRIENDLY_CAPTCHA_V2_TARGET_URL`, `FRIENDLY_CAPTCHA_V2_SITE_KEY` | Widget `data-sitekey`; sends `version: "v2"`. Optional `FRIENDLY_CAPTCHA_V2_MODULE_SCRIPT` / `FRIENDLY_CAPTCHA_V2_NOMODULE_SCRIPT` supply the corresponding script URLs independently. |
| Tencent | `TENCENT_TARGET_URL`, `TENCENT_APP_ID` | TencentCaptcha initialization. Optional `TENCENT_SCRIPT_URL` supplies `captchaScript` when needed. |

For every **Proxy** command also export `PROXY_TYPE`, `PROXY_ADDRESS`, and integer `PROXY_PORT`.
Optional authentication uses `PROXY_LOGIN` and `PROXY_PASSWORD`. These configure the solver's
proxy; cURL connects to the API directly. If you have no proxy, choose a **Proxyless** command.
The examples do not extract parameters or refresh saved session values.

For Friendly Captcha, use the page and sitekey for the selected version. Script URLs come from
the widget's `type="module"` and `nomodule` script tags; leave unused fields empty.
When applying a token, block the widget script before loading the target page.
See [token usage](https://captcha-solver.com/en/docs/token-usage#friendly-captcha); these scripts
only demonstrate the API requests.

## Submit one CAPTCHA

Select a row after configuring its group above. The response is a createTask response, such as:

```json
{
  "errorId": 0,
  "taskId": 123
}
```

Use the actual returned `taskId` in the [result command](#get-the-result), including after image tasks.
The ID shown here is a demonstration.

| Configuration group | Mode | Command |
| --- | --- | --- |
| reCAPTCHA v2 | Proxyless | `bash examples/recaptcha/recaptcha_v2_proxyless.sh` |
| reCAPTCHA v2 | Proxy | `bash examples/recaptcha/recaptcha_v2_proxy.sh` |
| reCAPTCHA v2 Enterprise | Proxyless | `bash examples/recaptcha/recaptcha_v2_enterprise_proxyless.sh` |
| reCAPTCHA v2 Enterprise | Proxy | `bash examples/recaptcha/recaptcha_v2_enterprise_proxy.sh` |
| reCAPTCHA v3 | Proxyless | `bash examples/recaptcha/recaptcha_v3.sh` |
| Turnstile widget | Proxyless | `bash examples/cloudflare/turnstile_proxyless.sh` |
| Turnstile widget | Proxy | `bash examples/cloudflare/turnstile_proxy.sh` |
| Cloudflare Challenge | Proxyless | `bash examples/cloudflare/turnstile_challenge_proxyless.sh` |
| Cloudflare Challenge | Proxy | `bash examples/cloudflare/turnstile_challenge_proxy.sh` |
| Yandex token | Proxyless | `bash examples/yandex/yandex_smartcaptcha_proxyless.sh` |
| Yandex token | Proxy | `bash examples/yandex/yandex_smartcaptcha_proxy.sh` |
| GeeTest v3 | Proxyless | `bash examples/geetest/geetest_v3_proxyless.sh` |
| GeeTest v3 | Proxy | `bash examples/geetest/geetest_v3_proxy.sh` |
| GeeTest v4 | Proxyless | `bash examples/geetest/geetest_v4_proxyless.sh` |
| GeeTest v4 | Proxy | `bash examples/geetest/geetest_v4_proxy.sh` |
| Friendly Captcha v1 | Proxyless | `bash examples/friendly/friendly_captcha_v1_proxyless.sh` |
| Friendly Captcha v1 | Proxy | `bash examples/friendly/friendly_captcha_v1_proxy.sh` |
| Friendly Captcha v2 | Proxyless | `bash examples/friendly/friendly_captcha_v2_proxyless.sh` |
| Friendly Captcha v2 | Proxy | `bash examples/friendly/friendly_captcha_v2_proxy.sh` |
| Tencent | Proxyless | `bash examples/tencent/tencent_proxyless.sh` |
| Tencent | Proxy | `bash examples/tencent/tencent_proxy.sh` |
| Image-to-Text digits | Not applicable | `bash examples/image/image_to_text_digits.sh` |
| Image-to-Text math | Not applicable | `bash examples/image/image_to_text_math.sh` |
| Fruit coordinates | Not applicable | `bash examples/coordinates/coordinates_fruit.sh` |
| Traffic-light coordinates | Not applicable | `bash examples/coordinates/coordinates_traffic_lights.sh` |
| Yandex ordered-image clicks | Not applicable | `bash examples/yandex/yandex_smartcaptcha_image.sh` |
| Yandex Kaleidoscope | Not applicable | `bash examples/yandex/yandex_smartcaptcha_kaleidoscope.sh` |

The six image commands need only the API key when using bundled files.
They send local image bytes, without a target URL, site key, or proxy.

| Image command | Optional path / content variables |
| --- | --- |
| Digits | `IMAGE_TO_TEXT_DIGITS_IMAGE` |
| Math | `IMAGE_TO_TEXT_MATH_IMAGE`, `IMAGE_TO_TEXT_MATH_INSTRUCTIONS` |
| Fruit | `COORDINATES_FRUIT_IMAGE`, `COORDINATES_FRUIT_COMMENT` |
| Traffic lights | `COORDINATES_TRAFFIC_LIGHTS_IMAGE`, `COORDINATES_TRAFFIC_LIGHTS_INSTRUCTIONS`, `COORDINATES_TRAFFIC_LIGHTS_COMMENT` |
| Yandex ordered clicks | `YANDEX_SMARTCAPTCHA_IMAGE_IMAGE`, `YANDEX_SMARTCAPTCHA_IMAGE_INSTRUCTIONS`, `YANDEX_SMARTCAPTCHA_IMAGE_COMMENT` |
| Yandex Kaleidoscope | `YANDEX_SMARTCAPTCHA_KALEIDOSCOPE_IMAGE`, `YANDEX_SMARTCAPTCHA_KALEIDOSCOPE_STEPS` |

Relative image paths start at the repository root. Absolute paths are supported.
Replace matching image/instruction pairs together. For Kaleidoscope, also replace the steps
with those captured for that image. Its `task.task` field is a string containing a JSON array.
The bundled Yandex instruction and Kaleidoscope dimensions differ from published API guidance;
see [reference images](README.md#reference-images) before live use.

## Get the result

Replace `123` with the returned numeric ID. This sends one request, without creating another task:

```bash
bash examples/tasks/get_task_result.sh 123
```

Inspect `errorId` first. If it is zero and `status` is `processing`, wait at least five seconds
and run the same result command with the same ID again.
When `status` is `ready`, read the CAPTCHA-specific solution.
For example, this is a demonstration digits response:

```json
{
  "errorId": 0,
  "status": "ready",
  "solution": {
    "text": "58204"
  }
}
```

| CAPTCHA | Ready response fields |
| --- | --- |
| reCAPTCHA v2 / Enterprise / v3 | `solution.gRecaptchaResponse` string |
| Turnstile / Cloudflare Challenge / Yandex token / Friendly Captcha v1/v2 | `solution.token` string |
| Image-to-Text | `solution.text` string |
| Coordinates / Yandex image | `solution.coordinates` ordered array of numeric `x`/`y` points |
| GeeTest v3 | `solution.challenge`, `validate`, `seccode` strings |
| GeeTest v4 | `solution.captcha_id`, `lot_number`, `pass_token`, `gen_time`, `captcha_output` strings |
| Tencent | `solution.appid`, `ticket`, `randstr` strings and numeric `ret` |
| Kaleidoscope | `solution` itself is a string, e.g. `"8"` |

Coordinate points refer to the original image, with (0, 0) at its top-left corner.
Preserve the returned order; scaling or offsetting an image changes how points would be applied.
These examples stop at the API response and perform no page actions.

## Check balance

Only `CAPTCHA_API_KEY` is needed. This lookup creates no task:

```bash
bash examples/account/get_balance.sh
```

Demonstration response: `{"errorId":0,"balance":12.34}`.

## Interpret failures

A nonzero cURL exit code indicates an HTTP/network failure. API errors may arrive with HTTP 200
and exit code zero; inspect `errorId` and `errorCode` in the printed JSON.
Do not repeat createTask automatically after an uncertain transport failure.
`processing` means to query the existing task ID again, not create a replacement task.
Saved session values may expire; exporting the same .env again does not refresh them.

If Bash reports `[200~bash: command not found` or `~bash: command not found`, remove the
extra pasted characters and type the command starting with `bash`. Do not copy the terminal's
`$` prompt. Use Bash syntax in Git Bash or WSL, rather than a PowerShell command prompt.

Reference: [API methods and response contract](https://captcha-solver.com/en/docs/methods).
For local validation without API calls, see [DEVELOPMENT.md](DEVELOPMENT.md).
