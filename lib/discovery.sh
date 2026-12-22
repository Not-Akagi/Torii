#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

torii_discovery_usage() {
    if [[ "$1" == search ]]; then
        printf 'Usage: torii search BACKEND|-a|--all [--exact] [--installed] PACKAGE\n' >&2
    else
        printf 'Usage: torii info BACKEND|-a|--all PACKAGE\n' >&2
    fi
    return 1
}

torii_discover() {
    local operation="$1"
    shift
    if (( $# < 2 )); then
        torii_discovery_usage "$operation"
        return 1
    fi

    local backend="$1" exact=0 installed=0
    shift
    while [[ "$operation" == search ]] && (( $# > 1 )); do
        case "$1" in
            --exact) (( ! exact )) || break; exact=1 ;;
            --installed) (( ! installed )) || break; installed=1 ;;
            *) break ;;
        esac
        shift
    done
    if (( $# != 1 )); then
        torii_discovery_usage "$operation"
        return 1
    fi
    local package="$1"
    if [[ -z "$package" || "$package" == -* ]]; then
        printf 'torii: invalid %s term\n' "$operation" >&2
        return 1
    fi

    local rc requirement=ready
    local attempted=0 successful=0
    local past='Searched' plural='searches' label='Search'
    if (( installed )); then
        requirement=local-db
    fi
    if [[ "$operation" == info ]]; then
        past='Queried' plural='information queries' label='Information query'
    fi

    case "$backend" in
        -a|--all)
            for backend in "${TORII_BACKENDS[@]}"; do
                printf '\n\033[31m=== %s ===\033[0m\n' "${backend^^}"
                if torii_validate_backend "$backend" "$requirement"; then
                    torii_discovery_supported "$backend" "$exact" "$installed" "$package" || continue
                else
                    rc=$?
                    printf 'Skipped: %s\n' "$(torii_backend_state "$rc")"
                    continue
                fi
                ((attempted+=1))
                if (torii_discovery_backend "$operation" "$backend" "$package" "$exact" "$installed"); then
                    ((successful+=1))
                else
                    rc=$?
                    if [[ "$backend" == opensuse ]] && (( rc == 104 )); then
                        printf 'No matching packages (exit status 104).\n'
                    else
                        printf '%s returned exit status %d\n' "$label" "$rc"
                    fi
                fi
            done
            printf '\n%s %d/%d backends.\n' "$past" "$attempted" "${#TORII_BACKENDS[@]}"
            printf '%d %s returned successfully.\n' "$successful" "$plural"
            (( successful > 0 ))
            ;;
        -*)
            torii_discovery_usage "$operation"
            ;;
        *)
            torii_require_backend "$backend" "$requirement" || return 1
            torii_discovery_supported "$backend" "$exact" "$installed" "$package" || return 2
            torii_discovery_backend "$operation" "$backend" "$package" "$exact" "$installed"
            ;;
    esac
}
