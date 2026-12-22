#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

torii_search_backend() {
    local backend="$1"
    local package="$2"

    torii_require_backend "$backend" || return 1

    case "$backend" in
        arch)
            torii_native arch -Ss "$package"
            ;;
        debian)
            torii_native debian search "$package"
            ;;
        fedora)
            torii_native fedora search "$package"
            ;;
        gentoo)
            torii_native gentoo --search "$package"
            ;;
        void)
            torii_run void xbps-query -Rs "$package"
            ;;
        alpine)
            torii_native alpine search "$package"
            ;;
        nix)
            torii_native nix -qaP "$package"
            ;;
        opensuse)
            torii_native opensuse search "$package"
            ;;
        slackware)
            torii_native slackware search "$package"
            ;;
    esac
}

torii_search() {
    if (( $# != 2 )); then
        printf 'Usage: torii search BACKEND|-a|--all PACKAGE\n' >&2
        return 1
    fi

    local backend="$1"
    local package="$2"
    local state rc
    local searched=0
    local successful=0

    if [[ -z "$package" || "$package" == -* ]]; then
        printf 'torii: invalid search term\n' >&2
        return 1
    fi

    case "$backend" in
        -a|--all)
            for backend in "${TORII_BACKENDS[@]}"; do
                state=$(torii_health "$backend")

                printf '\n\033[31m=== %s ===\033[0m\n' \
                    "${backend^^}"

                if [[ "$state" != "READY" ]]; then
                    printf 'Skipped: %s\n' "$state"
                    continue
                fi

                ((searched+=1))

                if (torii_search_backend "$backend" "$package"); then
                    ((successful+=1))
                else
                    rc=$?
                    printf 'Search returned exit status %d\n' "$rc"
                fi
            done

            printf '\nSearched %d/%d backends.\n' \
                "$searched" "${#TORII_BACKENDS[@]}"

            printf '%d searches returned successfully.\n' \
                "$successful"

            (( successful > 0 ))
            ;;
        *)
            torii_search_backend "$backend" "$package"
            ;;
    esac
}
