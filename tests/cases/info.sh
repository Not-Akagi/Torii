#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

test_info_adapters() {
    check 0 $'pacman\n<-Si>\n<term>' "$cli" info arch term
    check 0 $'foxdeb\n<env>\n<PAGER=cat>\n</usr/bin/apt>\n<show>\n<two words>' "$cli" info debian 'two words'
    check 0 $'foxdnf\n<info>\n<term>' "$cli" info fedora term
    check 0 $'foxemerge\n<--info>\n<term>' "$cli" info gentoo term
    check 0 $'foxvoid\n<xbps-query>\n<-RS>\n<term>' "$cli" info void term
    check 0 $'foxapk\n<info>\n<term>' "$cli" info alpine term
    check 0 $'foxnix-run\n<nix>\n<--extra-experimental-features>\n<nix-command flakes>\n<eval>\n<nixpkgs#python3Packages.requests.meta>' "$cli" info nix python3Packages.requests
    check 0 $'foxzypper\n<info>\n<term>' "$cli" info opensuse term
    check 0 $'foxslackpkg\n<info>\n<term>' "$cli" info slackware term
    check 1 'requires a simple nixpkgs attribute path' "$cli" info nix 'nixpkgs#term'
}
