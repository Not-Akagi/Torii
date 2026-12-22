#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

torii_require_backend() {
    local backend="${1:-}"
    local candidate state

    for candidate in "${TORII_BACKENDS[@]}"; do
        if [[ "$candidate" == "$backend" ]]; then
            state=$(torii_health "$backend")

            if [[ "$state" != "READY" ]]; then
                printf 'torii: %s is %s\n' \
                    "$backend" "$state" >&2
                return 1
            fi

            return 0
        fi
    done

    printf 'torii: unknown backend: %s\n' "$backend" >&2
    return 1
}

torii_native() {
    if (( $# < 2 )); then
        printf 'Usage: torii native BACKEND ARGUMENTS...\n' >&2
        return 1
    fi

    local backend="$1"
    shift

    torii_require_backend "$backend" || return 1

    exec "${TORII_MANAGER[$backend]}" "$@"
}

torii_run() {
    if (( $# < 2 )); then
        printf 'Usage: torii run BACKEND COMMAND...\n' >&2
        return 1
    fi

    local backend="$1"
    shift

    torii_require_backend "$backend" || return 1

    if [[ "$backend" == "arch" ]]; then
        exec "$@"
    else
        exec "${TORII_RUNNER[$backend]}" "$@"
    fi
}
torii_shell() {
    if (( $# != 1 )); then
        printf 'Usage: torii shell BACKEND\n' >&2
        return 1
    fi

    local backend="$1"

    torii_require_backend "$backend" || return 1

    local shell="${TORII_SHELL[$backend]}"

    printf '\033[31m[TORII]\033[0m Entering %s\n' \
        "${backend^^}"

    torii_run "$backend" "$shell" -i
}
