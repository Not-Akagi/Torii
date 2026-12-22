#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

test_unavailable_dispatch() {
    for action in run native search info; do
        check 1 'unknown backend' "$cli" "$action" bogus argument
        check 1 ABSENT "$cli" "$action" debian argument
    done
    check 1 'unknown backend' "$cli" shell bogus
    check 1 ABSENT "$cli" shell debian
}

test_repair_dispatch() {
    mkdir -p "${TORII_PATH[debian]}"
    mock foxapt 17
    check 2 DEGRADED torii_health debian
    check 1 DEGRADED "$cli" run debian command
    check 1 DEGRADED "$cli" shell debian
    check 1 DEGRADED "$cli" native debian argument

    mock foxdeb 23
    check 2 DEGRADED torii_health debian
    check 23 $'foxdeb\n<command>\n<two words>\n<>' "$cli" run debian command 'two words' ''
    check 23 $'foxdeb\n</bin/bash>\n<-i>' "$cli" shell debian
    check 17 $'foxapt\n<--flag>\n<two words>\n<>' "$cli" native debian --flag 'two words' ''
    check 1 DEGRADED "$cli" search debian term

    database fedora
    mock foxfed 0
    check 2 DEGRADED torii_health fedora
    check 0 foxfed "$cli" run fedora command
    check 1 DEGRADED "$cli" native fedora argument
    check 1 DEGRADED "$cli" search fedora term

    database debian
    check 0 READY torii_health debian
}

test_host_dispatch() {
    mkdir -p "${TORII_PATH[arch]}"
    mock host-command 29
    check 29 $'host-command\n<two words>' "$cli" run arch host-command 'two words'
}
