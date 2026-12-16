#!/usr/bin/env bash
#
# nxc_sweep.sh — try one set of creds against multiple protocols with netexec
#
set -uo pipefail

# Matches netexec's own valid protocol choices
DEFAULT_PROTOS="ftp rdp ldap mssql wmi winrm ssh nfs smb vnc"
TIMEOUT="${NXC_TIMEOUT:-15}"
VERBOSE=0

C_CYAN=$'\033[1;36m'
C_GREEN=$'\033[1;32m'
C_YELLOW=$'\033[1;33m'
C_DIM=$'\033[2m'
C_RESET=$'\033[0m'

center_line() {
    local text="$1" color="${2:-}"
    local cols
    cols=$(tput cols 2>/dev/null) || cols=80
    local pad=$(( (cols - ${#text}) / 2 ))
    (( pad < 0 )) && pad=0
    if [[ -n "$color" ]]; then
        printf '%*s%s%s%s\n' "$pad" "" "$color" "$text" "$C_RESET"
    else
        printf '%*s%s\n' "$pad" "" "$text"
    fi
}

banner() {
    # skip the banner entirely if stdout isn't a terminal (e.g. piped to a file)
    [[ -t 1 ]] || return 0
    # Straight (non-slanted) block font — the slant row-shift wrecked
    # legibility, so keeping this upright version. Rows verified equal
    # width in Python before being pasted in here.
    local art_lines=(
        '█   █ █   █  ████      ████ █   █ █████ █████ ████ '
        '██  █  █ █  █         █     █   █ █     █     █   █'
        '█ █ █   █   █          ███  █ █ █ ████  ████  ████ '
        '█  ██   █   █             █ █ █ █ █     █     █    '
        '█   █  █ █  █             █ ██ ██ █     █     █    '
        '█   █ █   █  ████     ████  █   █ █████ █████ █    '
    )
    for l in "${art_lines[@]}"; do
        center_line "$l" "$C_GREEN"
    done
    center_line "multi-protocol credential sweep via netexec" "$C_DIM"
    center_line "by: Amine Hanafi (Gh0s1h)" "$C_DIM"
    echo
}

usage() {
    banner
    cat <<EOF >&2
${C_YELLOW}Usage:${C_RESET}
  $0 <target> -u <user> (-p <pass> | -H <hash>) [options] [-- extra netexec args]

${C_YELLOW}Required:${C_RESET}
  <target>          IP address or hostname
  -u <user>         Username
  -p <pass>         Password
  -H <hash>         NT hash, not required if password provided 

${C_YELLOW}Options:${C_RESET}
  -P "<protocol>"   Space-separated protocol list to try
                    (default: $DEFAULT_PROTOS)
  -v                Verbose: show full netexec output per protocol
  -h                Show this help
  -- <args>         Everything after -- is passed straight through to
                    netexec on every protocol call, e.g. -- -x whoami

${C_YELLOW}Environment:${C_RESET}
  NXC_TIMEOUT=<sec> Per-protocol timeout before killing the attempt
                    (default: 15)

${C_YELLOW}Examples:${C_RESET}
  $0 <target> -u <user> -p <password>
  $0 <target> -u <user> -H <NT hash>
  $0 <target> -u <user> -p <password> -P "smb winrm mssql"
  $0 <target> -u <user> -p <password> -v
  $0 <target> -u <user> -p <password> -- -x whoami
  NXC_TIMEOUT=30 $0 <target> -u <user> -p <password>
EOF
    exit 1
}

[[ $# -ge 1 ]] || usage
TARGET="$1"
shift

USER_=""
PASS=""
HASH=""
PROTOS="$DEFAULT_PROTOS"

while getopts "u:p:H:P:vh" opt; do
    case "$opt" in
        u) USER_="$OPTARG" ;;
        p) PASS="$OPTARG" ;;
        H) HASH="$OPTARG" ;;
        P) PROTOS="$OPTARG" ;;
        v) VERBOSE=1 ;;
        h) usage ;;
        *) usage ;;
    esac
done
shift $((OPTIND - 1))
EXTRA_ARGS=("$@")   # anything after the recognized flags (use `--` before extra netexec args)

[[ -z "$TARGET" || -z "$USER_" ]] && usage
[[ -z "$PASS" && -z "$HASH" ]] && usage

CRED_ARGS=(-u "$USER_")
if [[ -n "$HASH" ]]; then
    CRED_ARGS+=(-H "$HASH")
else
    CRED_ARGS+=(-p "$PASS")
fi

banner
printf "${C_DIM}target:${C_RESET} %s   ${C_DIM}user:${C_RESET} %s   ${C_DIM}protocols:${C_RESET} %s\n\n" \
    "$TARGET" "$USER_" "$PROTOS"

for proto in $PROTOS; do
    cmd_str=$(printf '%q ' timeout -k 5s "${TIMEOUT}s" netexec "$proto" "$TARGET" "${CRED_ARGS[@]}" "${EXTRA_ARGS[@]}")
    out="$(script -qec "$cmd_str" /dev/null 2>&1)"
    rc=$?

    if [[ $VERBOSE -eq 1 ]]; then
        printf "${C_CYAN}=== %s ===${C_RESET}\n" "$proto"
        echo "$out"
        [[ $rc -eq 124 || $rc -eq 137 ]] && printf "${C_DIM}(timed out after %ss)${C_RESET}\n" "$TIMEOUT"
        echo
    else
        hits="$(echo "$out" | grep -F '[+]')"
        if [[ -n "$hits" ]]; then
            echo "$hits"
        fi
    fi
done
