#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

test_base_arguments() {
    check 0 $'arch\ndebian\nfedora\ngentoo\nvoid\nalpine\nnix\nopensuse\nslackware' "$cli" list
    check 0 'shell BACKEND' "$cli"
    for command in list help --help -h version --version -v; do
        check 1 Usage "$cli" "$command" ''
    done
    check 1 Usage "$cli" status ''
    check 1 Usage "$cli" status --count extra
    check 1 Usage "$cli" shell
    check 1 Usage "$cli" native debian
    check 1 Usage "$cli" run debian
    check 1 Usage "$cli" search debian
    check 1 'invalid search term' "$cli" search debian --flag
    check 1 'unknown command' "$cli" ''
}

test_discovery_arguments() {
    check 1 Usage "$cli" search --unknown pkg
    check 1 Usage "$cli" search arch --all pkg
    check 1 Usage "$cli" search --all --exact --exact pkg
    check 1 Usage "$cli" search arch --installed --exact --installed pkg
    check 1 Usage "$cli" search arch --unknown --installed pkg
    check 1 'invalid search term' "$cli" search arch --exact
    check 1 'invalid search term' "$cli" search arch --exact ''
    check 1 Usage "$cli" search arch pkg --exact
    check 1 Usage "$cli" info --all --installed pkg
    check 1 Usage "$cli" info arch
    check 1 'invalid info term' "$cli" info arch --exact
    check 1 'unknown backend' "$cli" search bogus --installed --exact pkg
}
