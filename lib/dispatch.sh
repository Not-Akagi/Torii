#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

torii_require_backend() {
    local backend="$1"
    local rc

    if torii_validate_backend "$backend" "$2"; then
        return 0
    else
        rc=$?
    fi

    if (( rc == 3 )); then
        printf 'torii: unknown backend: %s\n' "$backend" >&2
    else
        printf 'torii: %s is %s\n' "$backend" "$(torii_backend_state "$rc")" >&2
    fi
    return 1
}

torii_exec_manager() {
    local backend="$1"
    shift
    exec "${TORII_MANAGER[$backend]}" "$@"
}

torii_exec_run() {
    local backend="$1"
    shift

    if [[ -n "${TORII_RUNNER[$backend]}" ]]; then
        exec "${TORII_RUNNER[$backend]}" "$@"
    else
        exec "$@"
    fi
}

torii_native() {
    if (( $# < 2 )); then
        printf 'Usage: torii native BACKEND ARGUMENTS...\n' >&2
        return 1
    fi

    local backend="$1"
    shift

    torii_require_backend "$backend" manager || return 1

    torii_exec_manager "$backend" "$@"
}

torii_run() {
    if (( $# < 2 )); then
        printf 'Usage: torii run BACKEND COMMAND...\n' >&2
        return 1
    fi

    local backend="$1"
    shift

    torii_require_backend "$backend" accessible || return 1

    torii_exec_run "$backend" "$@"
}

torii_shell() {
    if (( $# != 1 )); then
        printf 'Usage: torii shell BACKEND\n' >&2
        return 1
    fi

    local backend="$1"

    torii_require_backend "$backend" accessible || return 1

    local shell="${TORII_SHELL[$backend]}"

    printf '\033[31m[TORII]\033[0m Entering %s\n' \
        "${backend^^}"

    torii_exec_run "$backend" "$shell" -i
}
