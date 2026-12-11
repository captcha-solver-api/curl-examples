# Validate representative response comments independently of changing sample values.
def nonempty_string: type == "string" and length > 0;
def string_fields($names):
  . as $object | type == "object" and all($names[]; . as $name | $object[$name] | nonempty_string);
def coordinates:
  type == "array" and length > 0 and all(.[];
    type == "object" and all(.x, .y; type == "number" and . >= 0 and floor == .));
def valid_solution($expected):
  if $expected.task.type | startswith("Recaptcha") then
    string_fields(["gRecaptchaResponse"])
    and (if has("token") then .token == .gRecaptchaResponse else true end)
  elif $expected.task.type | test("^(Turnstile|YandexSmartCaptcha)") then
    string_fields(["token"])
    and (if has("userAgent") then .userAgent | nonempty_string else true end)
  elif $expected.task.type | startswith("FriendlyCaptcha") then
    string_fields(["token"])
  elif $expected.task.type == "ImageToTextTask" then
    string_fields(["text"])
  elif $expected.task.type == "CoordinatesTask" or $expected.task.type == "SmartCaptchaTask" then
    .coordinates as $points | ($points | coordinates)
    and ($points | length) >= ($expected.task.minClicks // 1)
    and ($points | length) <= ($expected.task.maxClicks // 1000000)
  elif $expected.task.type == "PazlCaptchaTask" then
    type == "string" and test("^[0-9]+$")
  elif $expected.task.type | startswith("GeeTest") then
    if $expected.task.version == 4 then
      string_fields(["captcha_id", "lot_number", "pass_token", "gen_time", "captcha_output"])
    else string_fields(["challenge", "validate", "seccode"]) end
  elif $expected.task.type | startswith("Tencent") then
    string_fields(["appid", "ticket", "randstr"]) and .ret == 0
  else false end;
def ready_response($expected):
  [.[] | select(.status == "ready")] |
  length == 1 and (.[0] | .errorId == 0 and (.solution | valid_solution($expected))
    and (if has("createTime") or has("endTime") then
      (.createTime | type == "number") and (.endTime | type == "number") and .endTime >= .createTime
    else true end));
if $expected.endpoint == "getBalance" then
  length == 1 and (.[0] | .errorId == 0
    and (.balance | type == "number" and . >= 0)
    and (has("taskId") or has("solution") | not))
elif $expected.endpoint == "getTaskResult" then
  length == 2 and ready_response($expected)
  and ([.[] | select(.status == "processing")] | length == 1
    and (.[0] | .errorId == 0 and (has("solution") | not)))
else
  length == 2 and ready_response($expected)
  and ([.[] | select(has("taskId"))] | length == 1
    and (.[0] | .errorId == 0 and (.taskId | type == "number" and . > 0 and floor == .)))
end
