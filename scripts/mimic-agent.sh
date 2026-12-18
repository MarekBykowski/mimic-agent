#!/bin/bash
# The mimic tool, like yoe: project setup, build, run, check.
#
#   mimic-agent.sh init DIR [--mimic-repo DIR] [--image IMAGE]
#                                                 create DIR: PROJECT.conf (generated), .claude/skills
#   mimic-agent.sh update [DIR]                   refresh DIR's skills, after a git pull here
#   mimic-agent.sh config [DIR]                   show the paths in effect
#   mimic-agent.sh list                           the skills in this repository
#   mimic-agent.sh unpack [--check]               IMAGE into the parts the image build needs
#   mimic-agent.sh worktree REPO COMMIT           a separate mimic tree with COMMIT, to test it
#   mimic-agent.sh build mimic|qemu|image [--qemu-opt] [--check]
#   mimic-agent.sh run [DESCRIPTOR] [--check] [-- MIMIC RUN OPTIONS]
#   mimic-agent.sh check [LOG] [--ref GOOD_LOG]   PASS / FAIL / CHECK / NOT FINISHED (LOG: newest run)
# DIR defaults to the current directory; build, run and check use the project
# of the current directory (its PROJECT.conf).

set -e

REPO=$(cd "$(dirname "$0")/.." && pwd)
LIB=$REPO/scripts/lib
SRC=$REPO/.claude/skills
CMD=${1:-}
DIR=${2:-.}

usage() { echo "usage: mimic-agent.sh init DIR [--mimic-repo DIR] [--image IMAGE] | update [DIR] | config [DIR] | list | unpack | worktree REPO COMMIT | build | run | check [LOG]" >&2; exit 2; }

# DIR must be a project: a folder with PROJECT.conf
need_project() {
    if [ ! -d "$1" ]; then
        echo "mimic-agent.sh: no such folder: $1 (run it inside the project, or give the project's path)" >&2; exit 1
    elif [ ! -f "$1/PROJECT.conf" ]; then
        echo "mimic-agent.sh: $(cd "$1" && pwd) is not a project (no PROJECT.conf)" >&2; exit 1
    fi
}

# mimic's own .claude/skills is a symlink to .github/skills: never write there
refuse_symlink() {
    if [ -L "$1/.claude/skills" ] || [ -L "$1/.claude" ]; then
        echo "mimic-agent.sh: $1/.claude/skills is a symlink; nothing written" >&2
        exit 1
    fi
}

claude_settings() {  # .claude/settings.json: CLAUDE_CODE_DISABLE_MOUSE=1 (terminal copy/paste); other settings kept
    local f=$1/.claude/settings.json
    python3 -I - "$f" <<'PY' || echo "mimic-agent.sh: $f is not valid JSON, left as is" >&2
import json, os, sys
f = sys.argv[1]
try:
    s = json.load(open(f)) if os.path.exists(f) else {}
except ValueError:
    sys.exit(1)
env = s.setdefault("env", {})
if "CLAUDE_CODE_DISABLE_MOUSE" not in env:
    env["CLAUDE_CODE_DISABLE_MOUSE"] = "1"
    open(f, "w").write(json.dumps(s, indent=2) + "\n")
    print("settings", f)
PY
    return 0
}

copy_skills() {
    local dest=$1/.claude/skills name
    mkdir -p "$dest"
    for d in "$SRC"/*/; do
        name=$(basename "$d")
        rm -rf "${dest:?}/$name"
        cp -r "$d" "$dest/$name"
        echo "skill    $dest/$name"
    done
    return 0
}

case $CMD in
init)
    [ -n "${2:-}" ] || usage
    shift 2
    repo= image=
    while [ $# -gt 0 ]; do
        case $1 in
            --mimic-repo) [ -n "${2:-}" ] || usage; repo=$2; shift 2 ;;
            --image)      [ -n "${2:-}" ] || usage; image=$2; shift 2 ;;
            *) usage ;;
        esac
    done
    refuse_symlink "$DIR"
    mkdir -p "$DIR"
    if [ -f "$DIR/PROJECT.conf" ]; then
        echo "keep     $DIR/PROJECT.conf"
    else
        if [ -d "$repo" ]; then repo=$(cd "$repo" && pwd); fi
        if [ -d "$image" ]; then image=$(cd "$image" && pwd)
        elif [ -f "$image" ]; then image=$(cd "$(dirname "$image")" && pwd)/$(basename "$image"); fi
        {
            echo "MIMIC_REPO=$repo"
            echo "# packed image"
            echo "IMAGE=$image"
            echo "# QNX SDP 8.0, required; its licence activated (~/.qnx/license)"
            echo "QNX_SDP="
        } > "$DIR/PROJECT.conf"
        echo "create   $DIR/PROJECT.conf"
        if [ -z "$repo" ]; then echo "MISSING  MIMIC_REPO: set it in $DIR/PROJECT.conf or run init with --mimic-repo"; fi
        if [ -z "$image" ]; then echo "MISSING  IMAGE: set it in $DIR/PROJECT.conf or run init with --image"; fi
        echo "MISSING  QNX_SDP: set it in $DIR/PROJECT.conf (QNX SDP 8.0 with its licence)"
    fi
    copy_skills "$DIR"
    claude_settings "$DIR"
    ;;
update)
    if [ -z "${2:-}" ]; then
        # no DIR: the project of the current directory, found upwards
        DIR=$PWD
        while [ ! -f "$DIR/PROJECT.conf" ] && [ "$DIR" != / ]; do DIR=$(dirname "$DIR"); done
        [ -f "$DIR/PROJECT.conf" ] || { echo "mimic-agent.sh: run it from within your project" >&2; exit 3; }
    fi
    need_project "$DIR"
    refuse_symlink "$DIR"
    copy_skills "$DIR"
    claude_settings "$DIR"
    ;;
config)
    [ "$DIR" = . ] || need_project "$DIR"
    cd "$DIR" && exec "$LIB/conf.sh"
    ;;
unpack) shift; exec "$LIB/unpack.sh" "$@" ;;
worktree) shift; exec "$LIB/worktree.sh" "$@" ;;
build) shift; exec "$LIB/build.sh" "$@" ;;
run)   shift; exec "$LIB/run.sh" "$@" ;;
check) shift; exec "$LIB/check.sh" "$@" ;;
list)
    # the skills of the project around PWD (else the tool's), by category
    src=$SRC dir=$PWD
    while [ ! -f "$dir/PROJECT.conf" ] && [ "$dir" != / ]; do dir=$(dirname "$dir"); done
    [ -f "$dir/PROJECT.conf" ] && [ -d "$dir/.claude/skills" ] && src=$dir/.claude/skills
    echo "skills   $src"
    order="Navigation|Build & Boot Debugging|Code Review & Testing|Image & Machine Configuration|Development|Security & Maintenance|Documentation & Learning"
    for f in "$src"/*/SKILL.md; do
        c=$(sed -n "s/^category: //p" "$f")
        printf "%s\t/%s\t%s\n" "${c:-Other}" "$(basename "$(dirname "$f")")" "$(sed -n "s/^description: //p" "$f")"
    done | awk -F'\t' -v order="$order" 'BEGIN { n = split(order, o, "|"); for (i = 1; i <= n; i++) rank[o[i]] = i }
        { printf "%02d\t%s\t%s\t%s\n", ($1 in rank) ? rank[$1] : 99, $1, $2, $3 }' |
        sort -t "$(printf '\t')" -k1,1 -k3,3 |
        awk -F'\t' '$2 != last { printf "\n%s\n", $2; last = $2 } { printf "  %-24s %s\n", $3, $4 }'
    ;;
*) usage ;;
esac
