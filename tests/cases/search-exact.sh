#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

test_degraded_exact() {
    check 1 DEGRADED "$cli" search fedora --exact term
}

test_exact_adapters() {
    expect_query pacman $'core a+b 1\ncore aaab 2\nextra a+b-extra 3' -Sl
    check_output 'core a+b 1' "$cli" search arch --exact 'a+b'
    check_output 'No matching packages.' "$cli" search arch --exact 'a*'
    expect_query foxdeb $'a+b - result\nother - provides a+b\nA+B - case mismatch' \
        env PAGER=cat /usr/bin/apt-cache --names-only search '^a\+b$'
    check_output 'a+b - result' "$cli" search debian --exact 'a+b'
    expect_query foxdeb '' env PAGER=cat /usr/bin/apt-cache --names-only search '^a\+\[b\] \\c$'
    check_output 'No matching packages.' "$cli" search debian --exact 'a+[b] \c'
    expect_query foxdnf $'a+b 1-2.x86_64\r\na+b 1-2.i686\r\naaab 1-2.x86_64\r' \
        -q repoquery --queryformat '%{name} %{version}-%{release}.%{arch}\n' 'a+b'
    check_output $'a+b 1-2.x86_64\na+b 1-2.i686' "$cli" search fedora --exact 'a+b'
    expect_query foxemerge 'app-test/a+b' --search '%@(?-i:^app-test/a\+b$)'
    check_output 'app-test/a+b' "$cli" search gentoo --exact 'app-test/a+b'
    expect_query foxvoid $'[-] a+b-1_1 result\n[-] a+b-extra-1_1 a+b-description\n[*] other-2_1 a+b-description' \
        xbps-query -Rs --regex '^a\+b-'
    check_output '[-] a+b-1_1 result' "$cli" search void --exact 'a+b'
    expect_query foxapk $'a+b\naab' --quiet search --exact 'a+b'
    check_output 'a+b' "$cli" search alpine --exact 'a+b'
    expect_query foxzypper 'a+b' search --type package --case-sensitive '/^a\+b$/'
    check_output 'a+b' "$cli" search opensuse --exact 'a+b'
    check 2 'Unsupported:' "$cli" search nix --exact term
    check 2 'Unsupported:' "$cli" search nix --installed term
    check 2 'Unsupported:' "$cli" search nix --installed --exact term
    check 2 'Unsupported:' "$cli" search slackware --exact term
    check 2 'capability operators' "$cli" search opensuse --exact 'foo=bar'
}

test_alpine_exact_crlf() {
    # Container PTY output may use CRLF line endings.
    expect_query foxapk $'nano\r' --quiet search --exact nano
    check_output 'nano' "$cli" search alpine --exact nano
}
