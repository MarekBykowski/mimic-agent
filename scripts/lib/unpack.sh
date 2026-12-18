#!/bin/bash
# mimic-agent.sh unpack: unpacks IMAGE (a downloaded image) into the parts the image build needs.
# IMAGE is a packed image (NAME.mimic, a ZIP; unpacked once next to it, into NAME/) or an
# unpacked image directory.
#
#   IMAGE/package/             -> BMW_PACKAGE       tar + zstd
#   IMAGE/kernel/qcboot.ifs    -> MIMIC_GUEST_BIN   dumpifs
#                              -> QNX_SDP_EXTRA     dumpifs: the files our SDP lacks
#                              -> QNX_SDP_EXTRA/bin dumpifs: the camera stack (/opt/qcvirt), as built
#                                                   from a QC workspace (QC_CAMERA_DIR)
#   IMAGE/video/camera-*.mp4   -> CAMERA_VIDEO_DIR  links
#   vendor/bmw/hub/bmw.mimic   -> HUB_DIR
#   add --check: show what would be made, make nothing
#
# An input that exists is kept. No network: the QNX SDP and QNX_APK_ROOT are requirements.

set -u
# shellcheck disable=SC1091
. "$(dirname "$0")/conf.sh"
echo "config   $MIMIC_CONF_DIR/PROJECT.conf"

check=0
for a in "$@"; do
    case $a in
        --check) check=1 ;;
        *) echo "usage: mimic-agent.sh unpack [--check]" >&2; exit 2 ;;
    esac
done

img=${IMAGE:-}
if [ -z "$img" ] || [ ! -e "$img" ]; then
    echo "MISSING  IMAGE: ${img:-unset}  (NAME.mimic or an image directory; set IMAGE in $MIMIC_CONF_DIR/PROJECT.conf)"
    exit 3
fi
echo "ok       IMAGE: $img"
if [ -f "$img" ]; then
    if [ -d "$IMAGE_DIR" ]; then
        echo "keep     IMAGE unpacked: $IMAGE_DIR"
    else
        echo "make     IMAGE unpacked: $IMAGE_DIR  <- $img"
        if [ $check = 0 ]; then
            # a ZIP; keeps the file modes and symbolic links; written under .part, then renamed
            python3 -I - "$img" "$IMAGE_DIR" << 'PY' || { echo "FAILED   unpack $img"; exit 1; }
import os, shutil, stat, sys, zipfile
src, dst = sys.argv[1], sys.argv[2]
tmp = dst + ".part"
shutil.rmtree(tmp, ignore_errors=True)
with zipfile.ZipFile(src) as z:
    for i in z.infolist():
        p = z.extract(i, tmp)
        mode = i.external_attr >> 16
        if stat.S_ISLNK(mode):
            target = open(p).read()
            os.remove(p)
            os.symlink(target, p)
        elif mode & 0o777 and not i.is_dir():
            os.chmod(p, mode & 0o777)
os.rename(tmp, dst)
PY
        fi
    fi
    img=$IMAGE_DIR
fi

# files our SDP lacks, from the image's qcboot.ifs (proc/boot), as in prepare-local-inputs.sh
SDP_EXTRA_FILES="cam-disk.so devb-virtio devc-serpl011 devc-virtio devs-vtnet_mmio.so fs-dos.so
fs-qnx6.so ifconfig io-blk.so io-sock ksh ldqnx-64.so.2 libWFD.so.1 libWFDdummy.so libc++.so.2
libc.so.6 libcam.so.2 libcrypto.so.3 libexpat.so.2 libfdt.so.1 libfsnotify.so.1 libgcc_s.so.1
libiconv.so.1 libjail.so.1 libjpeg.so.10 libm.so.3 libmemobj.so.1 libpci.so.3.0 libpng16.so.16
libqcrypto.so.1.0 libqh.so.1 libscreen.so.1 libscrmem.so.1 libsecpol-gen.so.1 libsecpol.so.1
libslog2.so.1 libslog2parse.so.1 libsocket.so.4 libswblit.so libwfdcfg-dummy.so libwfdcfg.so.0
libz.so.2 mods-fdt.so mount ping qcrypto-openssl-3.so random route screen screen-stdbuf.so
screen-sw.so secpolgenerate secpolpush slog2info slogger2 toybox umount"

rc=0
# VAR TARGET SOURCE: report whether TARGET is kept or would be made; 0 when it must be made
todo() {
    if [ -z "$2" ]; then echo "skip     $1: unset"; return 1; fi
    if [ -e "$2" ]; then echo "keep     $1: $2"; return 1; fi
    echo "make     $1: $2  <- $3"
    [ $check = 1 ] && return 1
    return 0
}
fail() { echo "FAILED   $*"; rc=1; }

ifs=
ifs_dir() {  # unpack IMAGE/kernel/qcboot.ifs once, into a temporary folder
    [ -n "$ifs" ] && return 0
    local env=${QNX_SDP:-}/qnxsdp-env.sh
    [ -n "${QNX_SDP:-}" ] && [ -f "$env" ] || { fail "QNX_SDP: no ${QNX_SDP:-unset}/qnxsdp-env.sh (dumpifs)"; return 1; }
    # shellcheck disable=SC1090
    source "$env" > /dev/null
    ifs=$(mktemp -d)
    trap 'rm -rf "$ifs"' EXIT
    (cd "$ifs" && dumpifs -x "$img/kernel/qcboot.ifs" > /dev/null 2>&1) || true
    [ -d "$ifs/proc/boot" ] || { fail "dumpifs $img/kernel/qcboot.ifs"; return 1; }
}

if todo BMW_PACKAGE "${BMW_PACKAGE:-}" "IMAGE/package/"; then
    mkdir -p "$(dirname "$BMW_PACKAGE")"
    tar -C "$img/package" -cf - . | zstd -q -f -T0 -o "$BMW_PACKAGE" || fail "BMW_PACKAGE"
fi

if todo MIMIC_GUEST_BIN "${MIMIC_GUEST_BIN:-}" "IMAGE/kernel/qcboot.ifs"; then
    if ifs_dir; then
        g=$(find "$ifs" -name mimic-guest -type f | head -1)
        if [ -n "$g" ]; then
            mkdir -p "$(dirname "$MIMIC_GUEST_BIN")"
            cp "$g" "$MIMIC_GUEST_BIN" && chmod +x "$MIMIC_GUEST_BIN"
        else
            fail "MIMIC_GUEST_BIN: no mimic-guest in qcboot.ifs"
        fi
    fi
fi

if todo QNX_SDP_EXTRA "${QNX_SDP_EXTRA:-}" "IMAGE/kernel/qcboot.ifs"; then
    if ifs_dir; then
        e=$QNX_SDP_EXTRA/lib d=$QNX_SDP_EXTRA/usr/lib/graphics/dummy
        mkdir -p "$e" "$d"
        for f in $SDP_EXTRA_FILES; do cp "$ifs/proc/boot/$f" "$e/" || fail "QNX_SDP_EXTRA: $f"; done
        cp "$ifs/etc/passwd" "$ifs/etc/group" "$e/" || fail "QNX_SDP_EXTRA: passwd, group"
        cp "$ifs/proc/boot/libWFDdummy.so" "$ifs/proc/boot/libwfdcfg-dummy.so" "$d/" || fail "QNX_SDP_EXTRA: dummy"
    fi
fi

# the camera stack, built: make-image.sh builds it only with QC_CAMERA_DIR; without it mkifs finds
# it here (QNX_SDP_EXTRA/bin is on its search path, after make-image's own work/compat)
if todo "camera stack" "${QNX_SDP_EXTRA:+$QNX_SDP_EXTRA/bin/qcvirt}" "IMAGE/kernel/qcboot.ifs: /opt/qcvirt"; then
    if ifs_dir; then
        q=$QNX_SDP_EXTRA/bin/qcvirt
        if [ -x "$ifs/opt/qcvirt/qcx_virtual_server" ]; then
            mkdir -p "$q"
            find "$ifs/opt/qcvirt" "$ifs/opt/qcvirt/lib" -maxdepth 1 -type f -exec cp {} "$q/" \;
            cp "$ifs/proc/boot/mimic-i2c_service" "$QNX_SDP_EXTRA/bin/" 2> /dev/null || true
        else
            fail "camera stack: no /opt/qcvirt in qcboot.ifs"
        fi
    fi
fi

if todo CAMERA_VIDEO_DIR "${CAMERA_VIDEO_DIR:-}" "IMAGE/video/camera-*.mp4"; then
    mkdir -p "$CAMERA_VIDEO_DIR"
    for c in front rear left right; do
        [ -f "$img/video/camera-$c.mp4" ] || { fail "CAMERA_VIDEO_DIR: no $img/video/camera-$c.mp4"; continue; }
        ln -sfn "$img/video/camera-$c.mp4" "$CAMERA_VIDEO_DIR/$c.mp4"
    done
fi

if todo HUB_DIR "${HUB_DIR:+$HUB_DIR/bmw.mimic}" "vendor/bmw/hub/bmw.mimic"; then
    mkdir -p "$HUB_DIR"
    cp "$MIMIC_REPO/vendor/bmw/hub/bmw.mimic" "$HUB_DIR/" || fail "HUB_DIR"
fi

[ $check = 1 ] && { echo "check only: nothing made"; exit 0; }
[ $rc = 0 ] && echo "next     mimic-agent.sh build image"
exit $rc
