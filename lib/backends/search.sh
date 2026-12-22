#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

torii_search_broad() {
    local backend="$1"
    local package="$2"

    case "$backend" in
        arch)
            torii_exec_manager arch -Ss "$package"
            ;;
        debian)
            torii_exec_run debian env PAGER=cat /usr/bin/apt search "$package"
            ;;
        fedora)
            torii_exec_manager fedora search "$package"
            ;;
        gentoo)
            torii_exec_manager gentoo --search "$package"
            ;;
        void)
            torii_search_show_results torii_exec_run void xbps-query -Rs "$package"
            ;;
        alpine)
            torii_search_show_results torii_exec_manager alpine search "$package"
            ;;
        nix)
            torii_nix_discovery search nixpkgs "$package"
            ;;
        opensuse)
            torii_exec_manager opensuse search "$package"
            ;;
        slackware)
            torii_exec_manager slackware search "$package"
            ;;
    esac
}

# APK and XBPS searches can succeed with an empty result on stdout.
torii_search_show_results() {
    local output rc=0
    output=$("$@") || rc=$?
    if [[ -n "$output" ]]; then
        printf '%s\n' "$output"
    elif (( rc == 0 )); then
        printf 'No matching packages.\n'
    fi
    return "$rc"
}

torii_nix_discovery() {
    torii_exec_run nix nix --extra-experimental-features 'nix-command flakes' "$@"
}

torii_regex_literal() {
    local value="$1" escaped='' char i
    for ((i=0; i<${#value}; i++)); do
        char="${value:i:1}"
        case "$char" in
            '.'|'['|']'|'('|')'|'{'|'}'|'*'|'+'|'?'|'^'|'$'|'|'|'\')
                escaped+="\\" ;;
        esac
        escaped+="$char"
    done
    printf '%s' "$escaped"
}

# These adapters use documented list formats. Filter names in Bash so native
# wildcard, capability and description matches cannot become exact results.
torii_filter_packages() {
    local format="$1" exact="$2" package="$3"
    shift 3
    local output line name version second rest found=0
    local gentoo_version='^(.+)-[0-9][0-9.a-z_]*(-r[0-9]+)?$'

    local rc=0
    output=$("$@") || rc=$?
    if (( rc != 0 )); then
        if [[ -n "$output" ]]; then
            printf '%s\n' "$output"
        fi
        return "$rc"
    fi
    while IFS= read -r line; do
	line="${line%$'\r'}"
        [[ -n "$line" ]] || continue
        read -r name second rest <<< "$line"
        case "$format" in
            pacman-repo) name="$second" ;;
            dpkg)
                [[ "$name" == installed ]] || continue
                name="$second"
                line="$second $rest"
                ;;
            gentoo)
                [[ "$name" =~ $gentoo_version ]] || continue
                name="${BASH_REMATCH[1]}"
                [[ "$package" == */* ]] || name="${name#*/}"
                ;;
            xbps)
                [[ "$name" == '[-]' || "$name" == '[*]' ]] || continue
                name="${second%-*}"
                ;;
            xbps-local)
                # The local list uses state codes, unlike repository search.
                [[ "$name" == ii ]] || continue
                name="${second%-*}"
                ;;
            slackware)
                version="${name%-*}"       # build
                version="${version%-*}"    # architecture
                name="${version%-*}"       # version
                ;;
        esac
        if [[ "$name" == "$package" ]] ||
           { (( ! exact )) && [[ "$name" == *"$package"* ]]; }; then
            printf '%s\n' "$line"
            found=1
        fi
    done <<< "$output"
    if (( ! found )); then
        printf 'No matching packages.\n'
    fi
}

torii_slackware_records() (
    local root="${TORII_PATH[slackware]}"
    local database="${root%/}${TORII_DATABASE[slackware]}"
    local record
if [[ ! -d "$database" || ! -r "$database" || ! -x "$database" ]]; then
        printf 'torii: cannot list Slackware package records in %s\n' "$database" >&2
        return 1
    fi
    shopt -s nullglob
    for record in "$database"/*; do
        if [[ -f "$record" ]]; then
            printf '%s\n' "${record##*/}"
        fi
    done
)

torii_search_installed() {
    local backend="$1" exact="$2" package="$3"
    local rpm_format='%{NAME}\t%{VERSION}-%{RELEASE}.%{ARCH}\n'
    case "$backend" in
        arch)
            torii_filter_packages name "$exact" "$package" torii_exec_manager arch -Q
            ;;
        debian)
            torii_filter_packages dpkg "$exact" "$package" torii_exec_run debian \
                dpkg-query -W '-f=${db:Status-Status}\t${Package}\t${Version}\n'
            ;;
        fedora|opensuse)
            torii_filter_packages name "$exact" "$package" torii_exec_run "$backend" \
                rpm -qa --queryformat "$rpm_format"
            ;;
        gentoo)
            torii_filter_packages gentoo "$exact" "$package" torii_exec_run gentoo \
                portageq match / ''
            ;;
        void)
            torii_filter_packages xbps-local "$exact" "$package" torii_exec_run void xbps-query -l
            ;;
        alpine)
            torii_filter_packages name "$exact" "$package" torii_exec_run alpine apk --no-network info
            ;;
        slackware)
            torii_filter_packages slackware "$exact" "$package" torii_slackware_records
            ;;
    esac
}

torii_search_exact() {
    local backend="$1" package="$2"
    local pattern
    case "$backend" in
        arch)
            torii_filter_packages pacman-repo 1 "$package" torii_exec_manager arch -Sl
            ;;
        debian)
            pattern=$(torii_regex_literal "$package")
            torii_filter_packages name 1 "$package" torii_exec_run debian \
                env PAGER=cat /usr/bin/apt-cache --names-only search "^${pattern}\$"
            ;;
        fedora)
            torii_filter_packages name 1 "$package" torii_exec_manager fedora \
                -q repoquery --queryformat '%{name} %{version}-%{release}.%{arch}\n' "$package"
            ;;
        gentoo)
            pattern=$(torii_regex_literal "$package")
            if [[ "$package" == */* ]]; then
                torii_exec_manager gentoo --search "%@(?-i:^${pattern}\$)"
            else
                torii_exec_manager gentoo --search "%(?-i:^${pattern}\$)"
            fi
            ;;
        void)
            pattern=$(torii_regex_literal "$package")
            torii_filter_packages xbps 1 "$package" torii_exec_run void \
                xbps-query -Rs --regex "^${pattern}-"
            ;;
        alpine)
            torii_filter_packages name 1 "$package" torii_exec_manager alpine \
                --quiet search --exact "$package"
            ;;
        opensuse)
            pattern=$(torii_regex_literal "$package")
            torii_exec_manager opensuse search --type package --case-sensitive "/^${pattern}\$/"
            ;;
    esac
}

torii_info_backend() {
    local backend="$1" package="$2"
    case "$backend" in
        arch) torii_exec_manager arch -Si "$package" ;;
        debian) torii_exec_run debian env PAGER=cat /usr/bin/apt show "$package" ;;
        fedora) torii_exec_manager fedora info "$package" ;;
        gentoo) torii_exec_manager gentoo --info "$package" ;;
        void) torii_exec_run void xbps-query -RS "$package" ;;
        alpine) torii_exec_manager alpine info "$package" ;;
        nix)
            if [[ ! "$package" =~ ^[a-zA-Z_][a-zA-Z0-9_\'-]*([.][a-zA-Z_][a-zA-Z0-9_\'-]*)*$ ]]; then
                printf 'torii: Nix info requires a simple nixpkgs attribute path\n' >&2
                return 1
            fi
            torii_nix_discovery eval "nixpkgs#$package.meta"
            ;;
        opensuse) torii_exec_manager opensuse info "$package" ;;
        slackware) torii_exec_manager slackware info "$package" ;;
    esac
}

torii_discovery_backend() {
    local operation="$1" backend="$2" package="$3" exact="$4" installed="$5"
    if [[ "$operation" == info ]]; then
        torii_info_backend "$backend" "$package"
    elif (( installed )); then
        torii_search_installed "$backend" "$exact" "$package"
    elif (( exact )); then
        torii_search_exact "$backend" "$package"
    else
        torii_search_broad "$backend" "$package"
    fi
}

torii_discovery_supported() {
    local backend="$1" exact="$2" installed="$3" package="$4"
    if [[ "$backend" == nix ]]; then
        if (( installed )); then
            printf 'Unsupported: Nix installed search requires a profile selection.\n' >&2
            return 1
        elif (( exact )); then
            printf 'Unsupported: Nix search also matches attribute paths and descriptions.\n' >&2
            return 1
        fi
    elif [[ "$backend" == slackware ]] && (( exact && ! installed )); then
        printf 'Unsupported: Slackpkg has no verified exact repository search.\n' >&2
        return 1
    elif [[ "$backend" == opensuse && "$package" == *[\<\>\=]* ]] &&
         (( exact && ! installed )); then
        printf 'Unsupported: Zypper interprets <, >, and = as capability operators.\n' >&2
        return 1
    fi
}
