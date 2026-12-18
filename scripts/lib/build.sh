#!/bin/bash
# mimic-agent.sh build: builds one target; the output goes to a log file.
#
#   mimic-agent.sh build mimic                  mimic and its bundled QEMU (build/debug);
#                                   the first time mimic's scripts/build.sh debug (Qt, QEMU, tests)
#   mimic-agent.sh build qemu                   mimic's bundled QEMU (cmake target qemu), or
#                                   QEMU_TREE/build-opt if QEMU_TREE is set; then checks tlmm
#   mimic-agent.sh build image [--qemu-opt]     the BMW image with make-image.sh, into BMW_OUT-DATE;
#                                   BMW_OUT links to the newest good one (as Yocto's deploy links)
#                                   --qemu-opt: with QEMU_TREE/build-opt instead of the bundled QEMU
#   add --check to any: check what is needed and print the command, build nothing
#
# Paths: conf.sh next to this script (PROJECT.conf).

set -u
# shellcheck disable=SC1091
. "$(dirname "$0")/conf.sh"

target=${1:-}; shift || true
check=0; qemu_opt=0
for a in "$@"; do
    case $a in
        --check) check=1 ;;
        --qemu-opt) qemu_opt=1 ;;
        *) echo "unknown option: $a" >&2; exit 2 ;;
    esac
done

missing=0 from_image=0
# only what is missing is printed
need() { [ -e "$2" ] || { echo "MISSING  $1: $2"; missing=1; }; }
if [ -z "$MIMIC_REPO" ]; then
    echo "MISSING  MIMIC_REPO: unset (set it in $MIMIC_CONF_DIR/PROJECT.conf)"
    echo "NOT STARTED: set MIMIC_REPO in $MIMIC_CONF_DIR/PROJECT.conf"
    exit 3
fi
reported="IMAGE"   # names already reported as MISSING

case $target in
mimic)
    need "mimic repo" "$MIMIC_REPO"
    if [ -d "$MIMIC_REPO/build/debug" ]; then
        cmd=(cmake --build "$MIMIC_REPO/build/debug" --target mimic)
    else
        echo "note     first build: Qt, QEMU and mimic, then mimic's tests (long)"
        cmd=(bash -c "cd '$MIMIC_REPO' && scripts/build.sh debug")
    fi
    ;;
qemu)
    if [ -n "$QEMU_TREE" ]; then
        need "QEMU tree (QEMU_TREE)" "$QEMU_TREE"
        need "build dir (configure it first, see the wiki)" "$QEMU_TREE/build-opt"
        cmd=(ninja -C "$QEMU_TREE/build-opt")
    else
        need "mimic repo" "$MIMIC_REPO"
        need "build dir (first: mimic-agent.sh build mimic)" "$MIMIC_REPO/build/debug"
        cmd=(cmake --build "$MIMIC_REPO/build/debug" --target qemu)
    fi
    ;;
image)
    bmw=$MIMIC_REPO/vendor/bmw
    need "vendor/bmw" "$bmw/make-image.sh"
    if [ -z "${QNX_SDP:-}" ] || [ ! -f "$QNX_SDP/qnxsdp-env.sh" ]; then
        echo "MISSING  QNX_SDP: ${QNX_SDP:-unset} (QNX SDP 8.0 with its licence; set it in $MIMIC_CONF_DIR/PROJECT.conf)"
        missing=1; reported="$reported QNX_SDP"
    fi
    if [ ! -s "$HOME/.qnx/license/licenses" ]; then
        echo "MISSING  QNX licence: ~/.qnx/license/licenses (activate it with the QNX Software Center)"
        missing=1
    fi
    # VAR SOURCE: an input that mimic-agent.sh unpack makes from IMAGE
    from() {
        local v=${!1:-}
        [ -n "$v" ] && [ -e "$v" ] && return
        echo "MISSING  $1: ${v:-unset} (from IMAGE $2)"; missing=1; reported="$reported $1"
        [ $from_image = 0 ] && from_image=1
    }
    if [ -n "${IMAGE:-}" ] && [ -e "$IMAGE" ]; then
        from IMAGE_DIR "(unpacked)"
    else
        echo "MISSING  IMAGE: ${IMAGE:-unset} (set it in $MIMIC_CONF_DIR/PROJECT.conf)"
        missing=1; from_image=2
    fi
    from BMW_PACKAGE package/
    from MIMIC_GUEST_BIN kernel/qcboot.ifs
    from QNX_SDP_EXTRA kernel/qcboot.ifs
    from CAMERA_VIDEO_DIR video/
    # mimic's own check (as CI), its MISSING lines only
    if [ -d "$bmw" ] && ! out=$(cd "$bmw" && scripts/ci/check-image-inputs.sh 2>&1); then
        echo "$out" | grep MISSING | sed "s/^ *//" | awk -v r=" $reported " 'index(r, " " $2 " ") == 0'
        missing=1
    fi
    # sudo only lets make-image.sh mount system.img (qnx6, loop) to resolve links into /mnt
    sudo -n true 2>/dev/null || echo "note     no sudo: system.img not mounted"
    if [ $qemu_opt = 1 ]; then
        if [ -z "$QEMU_TREE" ]; then echo "MISSING  QEMU_TREE in $MIMIC_CONF_DIR/PROJECT.conf (needed for --qemu-opt)"; missing=1; fi
        need "build-opt QEMU" "$QEMU_TREE/build-opt/qemu-system-aarch64"
        export MIMIC_QEMU_BIN=$QEMU_TREE/build-opt/qemu-system-aarch64
        export MIMIC_QEMU_DATA=$QEMU_TREE/build-opt/pc-bios
        echo "QEMU     build-opt: $MIMIC_QEMU_BIN"
    else
        unset MIMIC_QEMU_BIN MIMIC_QEMU_DATA
    fi
    dest=${BMW_OUT:-}-$(date +%Y%m%d-%H%M%S)
    echo "output   $dest (then ${BMW_OUT:-} -> it)"
    cmd=(bash -c "mkdir -p '$dest' && cd '$bmw' && ./make-image.sh '${BMW_PACKAGE:-}' '$dest'")
    ;;
*)
    echo "usage: mimic-agent.sh build mimic | qemu | image [--qemu-opt] [--check]" >&2
    exit 2 ;;
esac

echo "command  ${cmd[*]}"
if [ $missing = 1 ]; then
    case $from_image in
        2) echo "NOT STARTED: set IMAGE in $MIMIC_CONF_DIR/PROJECT.conf" ;;
        1) echo "NOT STARTED: run mimic-agent.sh unpack" ;;
        *) echo "NOT STARTED: something needed is missing" ;;
    esac
    exit 3
fi
[ $check = 1 ] && { echo "check only: nothing built"; exit 0; }

# an older BMW_OUT that is a folder becomes BMW_OUT-DATE, BMW_OUT a link to it
if [ "$target" = image ] && [ -d "$BMW_OUT" ] && [ ! -L "$BMW_OUT" ]; then
    old=$BMW_OUT-$(date -r "$BMW_OUT" +%Y%m%d-%H%M%S)
    if [ "$old" = "$dest" ] || [ -e "$old" ]; then old=$old-prev; fi
    mv "$BMW_OUT" "$old" && ln -s "$(basename "$old")" "$BMW_OUT" && echo "moved    $BMW_OUT -> $old"
fi

RUNS=${BUILD_LOG_DIR:-$MIMIC_CONF_DIR/logs}
mkdir -p "$RUNS"
log=$RUNS/build-$target-$(date +%Y%m%d-%H%M%S).log
echo "log      $log"
start=$(date +%s)
"${cmd[@]}" > "$log" 2>&1
rc=$?

if [ $rc = 0 ] && [ "$target" = qemu ]; then
    if "$QEMU_BIN" -machine virt,help 2>/dev/null | grep -q "tlmm"; then
        echo "tlmm     present in -machine virt,help" | tee -a "$log"
    else
        echo "tlmm     MISSING from -machine virt,help" | tee -a "$log"; rc=4
    fi
fi
if [ "$target" = image ]; then
    if [ $rc = 0 ]; then
        ln -sfn "$(basename "$dest")" "$BMW_OUT" && echo "image    $BMW_OUT -> $dest"
    else
        echo "failed   $dest (kept; $BMW_OUT still -> $(readlink "$BMW_OUT" 2>/dev/null || echo none))"
    fi
    grep -a -A10 "unresolved links:" "$log" | grep -a -E "unresolved links:|^   /" | sed "s/^/staging  /"
    if grep -a -A10 "unresolved links:" "$log" | grep -a -q -- "-> /mnt"; then
        echo "staging  links into /mnt are unresolved: with 'sudo -v' before the build they would be"
    fi
fi
echo "exit     $rc after $(( $(date +%s) - start )) s"
exit $rc
