#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

# Return 1 for an absent root, 2 for a degraded backend, or 3 for
# an unregistered backend. Local database queries can use the runner
# without requiring the package manager wrapper.
torii_validate_backend() {
    local backend="${1-}"
    local requirement="$2"
    local candidate
    local registered=0

    for candidate in "${TORII_BACKENDS[@]}"; do
        if [[ "$candidate" == "$backend" ]]; then
            registered=1
            break
        fi
    done

    (( registered )) || return 3
    [[ "$requirement" != registered ]] || return 0

    local root="${TORII_PATH[$backend]}"
    local runner="${TORII_RUNNER[$backend]}"

    [[ -d "$root" ]] || return 1
    if [[ -n "$runner" ]] && ! type -P "$runner" >/dev/null; then
        return 2
    fi
    [[ "$requirement" != accessible ]] || return 0

    if [[ "$requirement" != local-db || -z "$runner" ]]; then
        type -P "${TORII_MANAGER[$backend]}" >/dev/null || return 2
        [[ "$requirement" != manager ]] || return 0
    fi

    [[ -r "${root%/}${TORII_DATABASE[$backend]}" ]] || return 2
}

torii_backend_state() {
    case "$1" in
        0) printf 'READY\n' ;;
        1) printf 'ABSENT\n' ;;
        2) printf 'DEGRADED\n' ;;
        3) printf 'UNKNOWN\n' ;;
    esac
}

torii_health() {
    local rc=0
    torii_validate_backend "${1-}" ready || rc=$?
    torii_backend_state "$rc"
    return "$rc"
}
