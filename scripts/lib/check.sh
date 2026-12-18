#!/bin/bash
# mimic-agent.sh check [LOG] [--ref GOOD_LOG]: LOG defaults to the newest log of mimic-agent.sh run.
set -e
LIB=$(cd "$(dirname "$0")" && pwd)
if [ $# -eq 0 ] || [ "${1#-}" != "$1" ]; then
    # shellcheck disable=SC1091
    . "$LIB/conf.sh"
    dir=${BUILD_LOG_DIR:-${BMW_OUT:-}}
    log=$(ls -t "$dir"/bmw-boot-*.log 2>/dev/null | head -1)
    [ -n "$log" ] || { echo "mimic-agent.sh check: no bmw-boot-*.log in $dir: run mimic-agent.sh run first" >&2; exit 3; }
    set -- "$log" "$@"
fi
exec python3 -I "$LIB/boot_log.py" check "$@"
