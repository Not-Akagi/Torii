#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

TORII_ROOT="/var/lib/foxos/roots"

TORII_BACKENDS=(
    arch
    debian
    fedora
    gentoo
    void
    alpine
    nix
    opensuse
    slackware
)

declare -A TORII_MANAGER=(
    [arch]="pacman"
    [debian]="foxapt"
    [fedora]="foxdnf"
    [gentoo]="foxemerge"
    [void]="foxxbps"
    [alpine]="foxapk"
    [nix]="foxnix"
    [opensuse]="foxzypper"
    [slackware]="foxslackpkg"
)

declare -A TORII_RUNNER=(
    [arch]=""
    [debian]="foxdeb"
    [fedora]="foxfed"
    [gentoo]="foxgent"
    [void]="foxvoid"
    [alpine]="foxalpine"
    [nix]="foxnix-run"
    [opensuse]="foxsuse"
    [slackware]="foxslack"
)

declare -A TORII_PATH=(
    [arch]="/"
    [debian]="$TORII_ROOT/debian"
    [fedora]="$TORII_ROOT/fedora"
    [gentoo]="$TORII_ROOT/gentoo"
    [void]="$TORII_ROOT/void"
    [alpine]="$TORII_ROOT/alpine"
    [nix]="$TORII_ROOT/nix"
    [opensuse]="$TORII_ROOT/opensuse"
    [slackware]="$TORII_ROOT/slackware"
)
declare -A TORII_SHELL=(
    [arch]="/bin/zsh"
    [debian]="/bin/bash"
    [fedora]="/bin/bash"
    [gentoo]="/bin/bash"
    [void]="/bin/bash"
    [alpine]="/bin/ash"
    [nix]="/bin/bash"
    [opensuse]="/bin/bash"
    [slackware]="/bin/bash"
)
