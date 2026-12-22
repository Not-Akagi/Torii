#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

test_global_all_failed() {
    check 1 '0 searches returned successfully.' "$cli" search -a term
}

test_global_partial_readiness() {
    check 0 'Search returned exit status 23' "$cli" search --all term
    check 0 'Skipped: DEGRADED' "$cli" search --all term
    check 0 'Searched 2/9 backends.' "$cli" search --all term
    check 0 '1 searches returned successfully.' "$cli" search --all term
    check 0 '2' "$cli" status --count
}

test_global_broad() {
    check 0 '9 searches returned successfully.' "$cli" search -a term
}

test_global_info() {
    check 0 'Queried 9/9 backends.' "$cli" info --all term
    mock foxdnf 42
    check 42 foxdnf "$cli" info fedora term
    check 0 'Information query returned exit status 42' "$cli" info -a term
    check 0 '8 information queries returned successfully.' "$cli" info -a term
}

test_global_exact() {
    expect_query foxemerge 'a+b' --search '%(?-i:^a\+b$)'
    expect_query foxdeb 'a+b - result' env PAGER=cat /usr/bin/apt-cache --names-only search '^a\+b$'
    check 0 '7 searches returned successfully.' "$cli" search --all --exact 'a+b'
    check 0 'Unsupported: Slackpkg' "$cli" search -a --exact 'a+b'
}

test_global_installed() {
    check 0 '8 searches returned successfully.' "$cli" search --all --installed --exact 'a+b'
    check 0 '8 searches returned successfully.' "$cli" search --all --installed 'a+b'
    check 0 'No matching packages.' "$cli" search --all --installed --exact 'a.*'
}

test_global_query_failures() {
    mock foxzypper 104
    check 104 foxzypper "$cli" search opensuse absent
    check 0 'No matching packages (exit status 104).' "$cli" search --all absent
    cat > "$fixture/mock/foxdeb" <<'SCRIPT'
#!/bin/bash
printf 'query stdout diagnostic\n'
printf 'query stderr diagnostic\n' >&2
exit 43
SCRIPT
    chmod +x "$fixture/mock/foxdeb"
    check 43 'query stdout diagnostic' "$cli" search debian --installed term
    check 43 'query stderr diagnostic' "$cli" search debian --exact term
    check 0 'Search returned exit status 43' "$cli" search --all --installed 'a+b'
}
