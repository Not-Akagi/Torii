#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

declare -A TORII_DATABASE=(
    [arch]="/var/lib/pacman/local"
    [debian]="/var/lib/dpkg/status"
    [fedora]="/usr/lib/sysimage/rpm"
    [gentoo]="/var/db/pkg"
    [void]="/var/db/xbps/pkgdb-0.38.plist"
    [alpine]="/lib/apk/db/installed"
    [nix]="/nix/var/nix/profiles"
    [opensuse]="/usr/lib/sysimage/rpm/Packages.db"
    [slackware]="/var/lib/pkgtools/packages"
)

torii_health() {
    local backend="$1"
    local root="${TORII_PATH[$backend]}"
    local manager="${TORII_MANAGER[$backend]}"
    local runner="${TORII_RUNNER[$backend]}"
    local database="${TORII_DATABASE[$backend]}"

    if [[ ! -d "$root" ]]; then
        printf 'ABSENT\n'
        return 1
    fi

    if ! type -P "$manager" >/dev/null 2>&1; then
        printf 'DEGRADED\n'
        return 2
    fi

    if [[ -n "$runner" ]] &&
       ! type -P "$runner" >/dev/null 2>&1; then
        printf 'DEGRADED\n'
        return 2
    fi

    if [[ ! -e "${root%/}${database}" ]] ||
       [[ ! -r "${root%/}${database}" ]]; then
        printf 'DEGRADED\n'
        return 2
    fi

    printf 'READY\n'
    return 0
}
