#!/usr/bin/env bash
set -euo pipefail
repository_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd -- "$repository_root/assets/captchas"
command -v sha256sum >/dev/null || {
  printf 'sha256sum is required for asset checks.\n' >&2
  exit 1
}
sha256sum --check "$repository_root/test/fixtures/assets.sha256"

# Every shipped binary asset must be referenced by an example.
for asset in *.png *.jpg; do
  [[ -f $asset ]]
  grep -Fq "$asset" "$repository_root"/examples/*/*.sh
done
printf 'Asset reference hashes and usage verified.\n'
