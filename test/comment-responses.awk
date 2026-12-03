# Extract standalone multiline JSON blocks from English shell comments.
/^# [{]$/ {
  active = 1
  json = ""
}
active {
  line = $0
  sub(/^# ?/, "", line)
  json = json line "\n"
}
active && /^# [}]$/ {
  print json
  active = 0
}
