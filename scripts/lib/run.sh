#!/bin/bash
# mimic-agent.sh run [DESCRIPTOR] [--check] [-- MIMIC RUN OPTIONS]
# Boots BMW_OUT/DESCRIPTOR (default bmw-b2b.mimic) with mimic's vendor/bmw/scripts/boot-image.sh
# until MIMIC-QC-STATUS: done; the serial log goes to BUILD_LOG_DIR/bmw-boot-DATE.log.

set -u
# shellcheck disable=SC1091
. "$(dirname "$0")/conf.sh"

descriptor=bmw-b2b.mimic; check=0; extra=()
while [ $# -gt 0 ]; do
    case $1 in
        --check) check=1 ;;
        --) shift; extra=("$@"); break ;;
        -*) echo "unknown option: $1" >&2; exit 2 ;;
        *) descriptor=$1 ;;
    esac
    shift
done

bmw=$MIMIC_REPO/vendor/bmw
missing=0
need() { if [ -e "$2" ]; then echo "ok       $1: $2"; else echo "MISSING  $1: $2"; missing=1; fi; }
need "boot-image.sh" "$bmw/scripts/boot-image.sh"
need "mimic" "${MIMIC:-unset}"
need "image (mimic-agent.sh build image)" "${BMW_OUT:-unset}/$descriptor"
log=${BUILD_LOG_DIR:-${BMW_OUT:-}}/bmw-boot-$(date +%Y%m%d-%H%M%S).log
echo "command  BOOT_LOG=$log $bmw/scripts/boot-image.sh --descriptor=$descriptor ${extra[*]}"
[ $missing = 1 ] && { echo "NOT STARTED: something needed is missing"; exit 3; }
[ $check = 1 ] && { echo "check only: nothing run"; exit 0; }

BOOT_LOG=$log "$bmw/scripts/boot-image.sh" --descriptor="$descriptor" "${extra[@]}"
rc=$?
echo "log      $log"
echo "exit     $rc"
echo "next     mimic-agent.sh check"
exit $rc
