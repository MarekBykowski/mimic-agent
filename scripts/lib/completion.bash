# Tab completion for mimic-agent.sh: source this file.
_mimic_agent_conf() {
    bash -c '. "$1" >/dev/null 2>&1; echo "${!2}"' _ "$_MIMIC_AGENT_LIB/conf.sh" "$1"
}
_mimic_agent() {
    local cur=${COMP_WORDS[COMP_CWORD]} cmd=${COMP_WORDS[1]} prev=${COMP_WORDS[COMP_CWORD-1]}
    if [ "$COMP_CWORD" -eq 1 ]; then
        COMPREPLY=($(compgen -W "init update config list unpack build run check" -- "$cur"))
        return
    fi
    case $cmd in
    init|update|config|worktree)
        COMPREPLY=($(compgen -d -- "$cur")) ;;
    unpack)
        COMPREPLY=($(compgen -W "--check" -- "$cur")) ;;
    build)
        if [ "$COMP_CWORD" -eq 2 ]; then
            COMPREPLY=($(compgen -W "mimic qemu image" -- "$cur"))
        else
            COMPREPLY=($(compgen -W "--qemu-opt --check" -- "$cur"))
        fi ;;
    run)
        local out images=
        out=$(_mimic_agent_conf BMW_OUT)
        [ "$COMP_CWORD" -eq 2 ] && [ -d "$out" ] && images=$(cd "$out" && ls *.mimic 2>/dev/null)
        COMPREPLY=($(compgen -W "$images --check" -- "$cur")) ;;
    check)
        if [ "$prev" = --ref ] || [ "$COMP_CWORD" -eq 2 ]; then
            local logs
            [ -z "$cur" ] && logs=$(_mimic_agent_conf BUILD_LOG_DIR) && [ -d "$logs" ] && cur=$logs/
            COMPREPLY=($(compgen -f -- "$cur"))
        else
            COMPREPLY=($(compgen -W "--ref" -- "$cur"))
        fi ;;
    esac
}
_MIMIC_AGENT_LIB=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
complete -o filenames -F _mimic_agent mimic-agent.sh
