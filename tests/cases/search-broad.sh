#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

test_debian_broad_failure() {
    check 23 $'foxdeb\n<env>\n<PAGER=cat>\n</usr/bin/apt>\n<search>\n<two words>' "$cli" search debian 'two words'
}

test_void_broad() {
    database void
    mock foxvoid 0
    mock foxxbps 99
    check 0 $'foxvoid\n<xbps-query>\n<-Rs>\n<two words>' "$cli" search void 'two words'
}

test_nix_broad() {
    database nix
    mock foxnix 99
    mock foxnix-run 0

    check 0 READY torii_health nix

    check 0 $'foxnix-run\n<nix>\n<--extra-experimental-features>\n<nix-command flakes>\n<search>\n<nixpkgs>\n<two words>' "$cli" search nix 'two words'
}

test_broad_adapters() {
    check 0 $'pacman\n<-Ss>\n<two words>' "$cli" search arch 'two words'
    check 0 $'foxdeb\n<env>\n<PAGER=cat>\n</usr/bin/apt>\n<search>\n<two words>' "$cli" search debian 'two words'
    check 0 $'foxdnf\n<search>\n<two words>' "$cli" search fedora 'two words'
    check 0 $'foxemerge\n<--search>\n<two words>' "$cli" search gentoo 'two words'
    check 0 $'foxvoid\n<xbps-query>\n<-Rs>\n<two words>' "$cli" search void 'two words'
    check 0 $'foxapk\n<search>\n<two words>' "$cli" search alpine 'two words'
    check 0 $'foxnix-run\n<nix>\n<--extra-experimental-features>\n<nix-command flakes>\n<search>\n<nixpkgs>\n<two words>' "$cli" search nix 'two words'
    check 0 $'foxzypper\n<search>\n<two words>' "$cli" search opensuse 'two words'
    check 0 $'foxslackpkg\n<search>\n<two words>' "$cli" search slackware 'two words'
}

test_broad_no_matches() {
    expect_query foxvoid '' xbps-query -Rs absent
    expect_query foxapk '' search absent
    check_output 'No matching packages.' "$cli" search void absent
    check_output 'No matching packages.' "$cli" search alpine absent
}
