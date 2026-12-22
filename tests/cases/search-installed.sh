#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

test_local_database_validation() {
    mkdir -p "${TORII_PATH[alpine]}"
    mock foxalpine 0
    check 1 DEGRADED "$cli" search alpine --installed term
    expect_query foxfed 'term 2-1.x86_64' rpm -qa --queryformat '%{NAME}\t%{VERSION}-%{RELEASE}.%{ARCH}\n'
    check_output 'term 2-1.x86_64' "$cli" search fedora --installed term
}

test_installed_adapters() {
    expect_query pacman $'a+b 1\na+b-extra 2\naaab 3' -Q
    check_output $'a+b 1\na+b-extra 2' "$cli" search arch --installed 'a+b'
    check_output 'a+b 1' "$cli" search arch --installed --exact 'a+b'
    expect_query foxdeb $'installed\ta+b\t1\nconfig-files\ta+b\t0\ninstalled\ta+b-extra\t2' \
        dpkg-query -W '-f=${db:Status-Status}\t${Package}\t${Version}\n'
    check_output 'a+b 1' "$cli" search debian --exact --installed 'a+b'
    expect_query foxfed $'a+b 2-1.x86_64\na+b-extra 1-2.noarch' rpm -qa --queryformat '%{NAME}\t%{VERSION}-%{RELEASE}.%{ARCH}\n'
    expect_query foxsuse $'a+b 2-1.x86_64\na+b-extra 1-2.noarch' rpm -qa --queryformat '%{NAME}\t%{VERSION}-%{RELEASE}.%{ARCH}\n'
    check_output 'a+b 2-1.x86_64' "$cli" search fedora --installed --exact 'a+b'
    check_output 'a+b 2-1.x86_64' "$cli" search opensuse --installed --exact 'a+b'
    expect_query foxgent $'app-test/a+b-1.2_p3-r4\napp-test/a+b-extra-1\nother/aaab-3' portageq match / ''
    check_output 'app-test/a+b-1.2_p3-r4' "$cli" search gentoo --installed --exact 'app-test/a+b'
    expect_query foxvoid $'ii a+b-1_1 installed\nuu a+b-2_1 unpacked\nii a+b-extra-1_1 installed' xbps-query -l
    check_output 'ii a+b-1_1 installed' "$cli" search void --installed --exact 'a+b'
    expect_query foxalpine $'a+b\na+b-extra' apk --no-network info
    check_output 'a+b' "$cli" search alpine --installed --exact 'a+b'
    slack_db="${TORII_PATH[slackware]}${TORII_DATABASE[slackware]}"
    : > "$slack_db/a+b-1.2-x86_64-1"
    : > "$slack_db/a+b-extra-2.0-noarch-2"
    check_output 'a+b-1.2-x86_64-1' "$cli" search slackware --installed --exact 'a+b'
}

test_gentoo_installed_crlf() {
    expect_query foxgent $'app-editors/nano-9.3\r' portageq match / ''
    check_output 'app-editors/nano-9.3' "$cli" search gentoo --installed --exact nano
}
