#!/bin/bash
# The paths the mimic skills use. Source it, or run it to print them.
#
#   PROJECT.conf  the project's settings
# Found in the current directory or above it: run the commands inside the project.

_mimic_conf_dir() {
    local d=$PWD
    while :; do
        [ -f "$d/PROJECT.conf" ] && { echo "$d"; return; }
        [ "$d" = / ] && return
        d=$(dirname "$d")
    done
}

# KEY=VALUE lines of FILE into the environment, keys already set are kept.
_mimic_conf_load() {
    local file=$1 line key value name
    [ -f "$file" ] || return 0
    while IFS= read -r line || [ -n "$line" ]; do
        line=${line%$'\r'}
        [[ $line =~ ^[[:space:]]*([A-Z][A-Z0-9_]*)=(.*)$ ]] || continue
        key=${BASH_REMATCH[1]}; value=${BASH_REMATCH[2]}
        [ -z "$value" ] && continue   # KEY= empty: not set
        [[ -v $key ]] && continue
        while [[ $value =~ \$\{([A-Z][A-Z0-9_]*)\} ]]; do
            name=${BASH_REMATCH[1]}
            value=${value//"\${$name}"/${!name:-}}
        done
        [[ $value == "~/"* ]] && value=$HOME/${value:2}
        export "$key=$value"
    done < "$file"
}

MIMIC_CONF_DIR=$(_mimic_conf_dir)
if [ -z "$MIMIC_CONF_DIR" ]; then
    echo "mimic-agent.sh: run it from within your project" >&2
    exit 3
fi
_mimic_conf_load "$MIMIC_CONF_DIR/PROJECT.conf"
# everything from PROJECT.conf, in one work folder, BUILD_HOST_ROOT; exported, so it wins over
# vendor/bmw/build.local.env (a machine's own file, not used here)
if [ -n "${MIMIC_REPO:-}" ]; then
    export BUILD_HOST=${BUILD_HOST-}
    export BUILD_HOST_ROOT=${BUILD_HOST_ROOT:-$HOME/bmw-build}
    _r=$BUILD_HOST_ROOT
    export BMW_OUT=${BMW_OUT:-$_r/out} BUILD_LOG_DIR=${BUILD_LOG_DIR:-$_r/logs}
    export BMW_PACKAGE=${BMW_PACKAGE:-$_r/inputs/conan_package.tzst}
    export MIMIC_GUEST_BIN=${MIMIC_GUEST_BIN:-$_r/inputs/mimic-guest}
    export QNX_SDP_EXTRA=${QNX_SDP_EXTRA:-$_r/sdp-extra} CAMERA_VIDEO_DIR=${CAMERA_VIDEO_DIR:-$_r/videos}
    export HUB_DIR=${HUB_DIR:-$_r/hub} MIMIC=${MIMIC:-$MIMIC_REPO/build/debug/bin/mimic}
    # PROJECT.conf's: empty until set there
    export QNX_SDP=${QNX_SDP-} QNX_APK_ROOT=${QNX_APK_ROOT-} QC_CAMERA_DIR=${QC_CAMERA_DIR-}
    export HYP_SDP=${HYP_SDP:-$QNX_SDP}
fi
# the rest (commands, hosts, versions): mimic's vendor/bmw/build.env
if [ -f "${MIMIC_REPO:-}/vendor/bmw/scripts/lib/build-env.sh" ]; then
    # shellcheck disable=SC1091
    . "$MIMIC_REPO/vendor/bmw/scripts/lib/build-env.sh"
    build_env_load "$MIMIC_REPO/vendor/bmw"
fi
MIMIC_REPO=${MIMIC_REPO:-}
MIMIC=${MIMIC:-${MIMIC_REPO:+$MIMIC_REPO/build/debug/bin/mimic}}
QEMU_BIN=${MIMIC_REPO:+$MIMIC_REPO/build/debug/qemu-install/bin/qemu-system-aarch64}
[ -n "${QEMU_TREE:-}" ] && QEMU_BIN=$QEMU_TREE/build-opt/qemu-system-aarch64
QEMU_TREE=${QEMU_TREE:-}
# IMAGE: a packed image (NAME.mimic, a ZIP) or an unpacked image directory;
# IMAGE_DIR: the directory (a packed image unpacks next to it, into NAME/)
IMAGE=${IMAGE:-}
if [ -f "$IMAGE" ]; then IMAGE_DIR=${IMAGE%.*}; else IMAGE_DIR=$IMAGE; fi

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    echo "PROJECT         $MIMIC_CONF_DIR/PROJECT.conf"
    for v in MIMIC_REPO IMAGE IMAGE_DIR QNX_SDP QNX_APK_ROOT QC_CAMERA_DIR QEMU_TREE MIMIC QEMU_BIN BUILD_HOST_ROOT BMW_OUT BUILD_LOG_DIR BMW_PACKAGE MIMIC_GUEST_BIN; do
        val=${!v:-}
        if [ -z "$val" ]; then s=unset; elif [ -e "$val" ]; then s=ok; else s=missing; fi
        printf "%-15s %-8s %s\n" "$v" "$s" "$val"
    done
fi
