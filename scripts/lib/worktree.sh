#!/bin/bash
# mimic-agent.sh worktree REPO COMMIT: a separate mimic tree with COMMIT in it, to test it.
#
#   REPO    MIMIC_REPO or MIMIC_REPO/vendor/bmw
#   COMMIT  a commit in REPO, on a branch or at HEAD there
#
# The tree is BUILD_HOST_ROOT/test-tree: a local clone of MIMIC_REPO, its submodules cloned
# from MIMIC_REPO's (no network). MIMIC_REPO is only read. A commit in vendor/bmw goes on top
# of MIMIC_REPO's HEAD. Prints the tree, the changed files and the environment to use.

set -u
# shellcheck disable=SC1091
. "$(dirname "$0")/conf.sh"

repo=${1:-} commit=${2:-}
if [ -z "$repo" ] || [ -z "$commit" ]; then
    echo "usage: mimic-agent.sh worktree REPO COMMIT" >&2; exit 2
fi
m=$(cd "${MIMIC_REPO:-/nonexistent}" 2>/dev/null && pwd) || { echo "MISSING  MIMIC_REPO: ${MIMIC_REPO:-unset}"; exit 3; }
r=$(cd "$repo" 2>/dev/null && pwd) || { echo "MISSING  REPO: $repo"; exit 3; }
case $r in
    "$m")            part=mimic ;;
    "$m/vendor/bmw") part=vendor/bmw ;;
    *) echo "REPO is neither MIMIC_REPO nor its vendor/bmw: $r"; exit 2 ;;
esac
sha=$(git -C "$r" rev-parse --verify -q "$commit^{commit}") || { echo "no commit $commit in $r"; exit 3; }
echo "commit   $part $(git -C "$r" log -1 --format='%h %s' "$sha")"

tree=${BUILD_HOST_ROOT:?BUILD_HOST_ROOT unset}/test-tree
fetch() {  # DIR: every branch and HEAD of its origin
    git -C "$1" fetch -q origin '+refs/heads/*:refs/remotes/origin/*' '+HEAD:refs/remotes/origin/source-HEAD'
}
if [ ! -d "$tree/.git" ]; then
    echo "clone    $m -> $tree"
    git clone -q --no-checkout "$m" "$tree" || { echo "FAILED   clone"; exit 1; }
fi
fetch "$tree" || { echo "FAILED   fetch $m"; exit 1; }

if [ $part = mimic ]; then base=$sha; else base=$(git -C "$m" rev-parse HEAD); fi
git -C "$tree" -c advice.detachedHead=false checkout -q --detach "$base" || { echo "FAILED   checkout $base"; exit 1; }
git -C "$tree" config submodule.third_party/qemu.url "$m/third_party/qemu"
git -C "$tree" config submodule.vendor/bmw.url "$m/vendor/bmw"
# the sources are MIMIC_REPO's own submodules: allow the local (file) transport for them
git -C "$tree" -c protocol.file.allow=always submodule update -q --init --no-recommend-shallow third_party/qemu vendor/bmw ||
    { echo "FAILED   submodules"; exit 1; }
if [ $part = vendor/bmw ]; then
    fetch "$tree/vendor/bmw" || { echo "FAILED   fetch $m/vendor/bmw"; exit 1; }
    git -C "$tree/vendor/bmw" -c advice.detachedHead=false checkout -q --detach "$sha" ||
        { echo "FAILED   checkout vendor/bmw $sha"; exit 1; }
fi
# not checked in: the build host's paths

echo "tree     $tree (mimic $(git -C "$tree" rev-parse --short HEAD), vendor/bmw $(git -C "$tree/vendor/bmw" rev-parse --short HEAD))"
git -C "$r" show --format= --stat "$sha" | sed 's/^/changed /'
if [ $part = vendor/bmw ]; then
    mimic=$m/build/debug/bin/mimic
    echo "mimic    unchanged by this commit: $mimic"
else
    mimic=$tree/build/debug/bin/mimic
    [ -d "$tree/build/debug" ] || echo "note     first build in this tree: (cd $tree && scripts/build.sh debug), long"
fi
echo "env      export MIMIC_REPO=$tree MIMIC=$mimic BMW_OUT=$BUILD_HOST_ROOT/out-test"
