#!/usr/bin/env bash
# tools/min-inir.sh [VERSION]: run in an inir-hub checkout; fails naming each item whose minInir is newer than VERSION
# (default: the VERSION on snowarch/iNiR main, what people have). Hub main is production: what it serves must load there.
set -euo pipefail
main="${1:-${INIR_MAIN_VERSION:-}}"
if [ -z "$main" ]; then
    # Through git: raw.githubusercontent.com answers 503 for minutes at a time and failed the check.
    base=$(mktemp -d)
    trap 'rm -rf "$base"' EXIT
    git clone -q --depth=1 --filter=blob:none --no-checkout -b main https://github.com/snowarch/iNiR "$base"
    main=$(git -C "$base" show HEAD:VERSION)
fi
main="${main//[[:space:]]/}"
bad=0
for f in */*/hub.json; do
    m=$(jq -r '.minInir // empty' "$f")
    [ -n "$m" ] || continue
    if [ "$(printf '%s\n%s\n' "$m" "$main" | sort -V | tail -1)" != "$main" ]; then
        echo "${f%/hub.json} asks iNiR $m; main is $main"; bad=1
    fi
done
exit $bad
