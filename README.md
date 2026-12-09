# Captcha Solver API cURL Examples

![cURL examples](assets/repo-banner-curl.png)

Self-contained Bash examples for developers and AI agents integrating the
[Captcha Solver API](https://captcha-solver.com/en/docs/introduction).
Each file makes one cURL request and prints the raw JSON response. STEP comments explain the
request, and response comments show the expected format with abbreviated or anonymized values.

## Installation

Use Git, Bash 4.4+, [cURL](https://curl.se/download.html) 7.76+, and
[jq](https://jqlang.org/download/) 1.6+ on PATH. Image examples also require `base64` and `tr`.
On Windows, run commands in Git Bash or WSL.

```bash
git clone https://github.com/captcha-solver-api/curl-examples.git
cd curl-examples
[[ -f .env ]] || cp .env.example .env
```

Edit your local `.env`: set `CAPTCHA_API_KEY` and the selected example's settings.
Replace `YOUR_*` values and `example.com` URLs. See [RUNNING.md](RUNNING.md) for all required
variables, commands, and jq setup.

## Usage

Export your local settings, then submit one CAPTCHA:

```bash
set -a
source .env
set +a

bash examples/recaptcha/recaptcha_v2_proxyless.sh
# Example response: {"errorId":0,"taskId":123}

# Replace 123 with the returned taskId.
bash examples/tasks/get_task_result.sh 123
```

CAPTCHA solving is a paid service. If the result has `status: "processing"`, wait
at least five seconds and query the same ID again. A successful solution has `status: "ready"`
and a CAPTCHA-specific `solution`.

All methods use POST JSON at `https://api.captcha-solver.com`; the API key is the
`clientKey` field in the request body.

| Method | Request fields | Successful result |
| --- | --- | --- |
| `/createTask` | `clientKey`, `task` | Numeric `taskId` |
| [`/getTaskResult`](examples/tasks/get_task_result.sh) | `clientKey`, numeric `taskId` | `processing`, or `ready` with `solution` |
| [`/getBalance`](examples/account/get_balance.sh) | `clientKey` | Numeric `balance` |

The caller controls waiting and retries. The examples do not extract browser parameters or
submit solutions to websites. An API solution does not prove acceptance by the target website.

## Examples

`Proxyless` uses the service's solving IPs. `Proxy` uses the proxy configured in the task,
independently of cURL's connection to the API. Extract dynamic CAPTCHA parameters yourself.

| CAPTCHA | Task types | Proxyless | Proxy |
| --- | --- | --- | --- |
| reCAPTCHA v2 | `RecaptchaV2TaskProxyless` / `RecaptchaV2Task` | [Example](examples/recaptcha/recaptcha_v2_proxyless.sh) | [Example](examples/recaptcha/recaptcha_v2_proxy.sh) |
| reCAPTCHA v2 Enterprise | `RecaptchaV2EnterpriseTaskProxyless` / `RecaptchaV2EnterpriseTask` | [Example](examples/recaptcha/recaptcha_v2_enterprise_proxyless.sh) | [Example](examples/recaptcha/recaptcha_v2_enterprise_proxy.sh) |
| reCAPTCHA v3 | `RecaptchaV3TaskProxyless` | [Example](examples/recaptcha/recaptcha_v3.sh) | Not applicable |
| Turnstile widget | `TurnstileTaskProxyless` / `TurnstileTask` | [Example](examples/cloudflare/turnstile_proxyless.sh) | [Example](examples/cloudflare/turnstile_proxy.sh) |
| Cloudflare Challenge | `TurnstileTaskProxyless` / `TurnstileTask` | [Example](examples/cloudflare/turnstile_challenge_proxyless.sh) | [Example](examples/cloudflare/turnstile_challenge_proxy.sh) |
| Yandex SmartCaptcha | `YandexSmartCaptchaTaskProxyless` / `YandexSmartCaptchaTask` | [Example](examples/yandex/yandex_smartcaptcha_proxyless.sh) | [Example](examples/yandex/yandex_smartcaptcha_proxy.sh) |
| GeeTest v3 | `GeeTestTaskProxyless` / `GeeTestTask` | [Example](examples/geetest/geetest_v3_proxyless.sh) | [Example](examples/geetest/geetest_v3_proxy.sh) |
| GeeTest v4 | `GeeTestTaskProxyless` / `GeeTestTask` | [Example](examples/geetest/geetest_v4_proxyless.sh) | [Example](examples/geetest/geetest_v4_proxy.sh) |
| Friendly Captcha v1 | `FriendlyCaptchaTaskProxyless` / `FriendlyCaptchaTask` | [Example](examples/friendly/friendly_captcha_v1_proxyless.sh) | [Example](examples/friendly/friendly_captcha_v1_proxy.sh) |
| Friendly Captcha v2 | `FriendlyCaptchaTaskProxyless` / `FriendlyCaptchaTask` | [Example](examples/friendly/friendly_captcha_v2_proxyless.sh) | [Example](examples/friendly/friendly_captcha_v2_proxy.sh) |
| Tencent | `TencentTaskProxyless` / `TencentTask` | [Example](examples/tencent/tencent_proxyless.sh) | [Example](examples/tencent/tencent_proxy.sh) |

Image tasks use local files and need no target URL, site key, or proxy:

| Scenario | Task type | Example |
| --- | --- | --- |
| Five-digit text | `ImageToTextTask` | [Digits](examples/image/image_to_text_digits.sh) |
| Math expression | `ImageToTextTask` | [Math](examples/image/image_to_text_math.sh) |
| Green-apple coordinates | `CoordinatesTask` | [Fruit](examples/coordinates/coordinates_fruit.sh) |
| Traffic-light coordinates | `CoordinatesTask` | [Traffic lights](examples/coordinates/coordinates_traffic_lights.sh) |
| Yandex ordered-image clicks | `SmartCaptchaTask` | [Ordered clicks](examples/yandex/yandex_smartcaptcha_image.sh) |
| Yandex Kaleidoscope | `PazlCaptchaTask` | [Kaleidoscope](examples/yandex/yandex_smartcaptcha_kaleidoscope.sh) |

See [RUNNING.md](RUNNING.md) for image overrides and solution formats, and the
[API reference](https://captcha-solver.com/en/docs/methods) for additional optional request fields.

## Reference images

The nine images come from the [official Python SDK](https://github.com/captcha-solver-api/python-sdk/tree/3c0e87d21e8cf192c3802b2727497453fbc8db06/examples/assets).
Their bytes are unchanged; the Yandex challenge uses `.jpg` because its source `.png` contains JPEG
data. Reference hashes are in [assets.sha256](test/fixtures/assets.sha256).

Keep matching images, instructions, and puzzle steps together. Relative file paths start at the
repository root. The Yandex instruction image is 480×80 and Kaleidoscope is 592×356; published API
guidance lists 480×180 and 320×180 respectively.

## Error handling

JSON or Base64 preparation errors stop the script before any HTTP request.
HTTP/network failures produce a nonzero cURL exit code. API errors may use HTTP 200 and exit code
zero: inspect `errorId` and `errorCode` in the printed JSON, for example
`{"errorId":1,"errorCode":"ERROR_ZERO_BALANCE"}`.

Keep any returned task ID after an uncertain transport failure; do not automatically submit a
replacement task.

## Security

Keep API keys, proxy credentials, cookies, and private URLs out of Git. The local `.env` is ignored;
`source .env` executes shell code, so use only a file you trust.
Raw responses can contain session data: redact it before sharing logs.
Report vulnerabilities privately as described in [SECURITY.md](SECURITY.md).

## Development

See [DEVELOPMENT.md](DEVELOPMENT.md) for quality tools, offline tests, and manual CI.

```bash
bash scripts/check.sh
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) and follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## License

[MIT](LICENSE.md).
