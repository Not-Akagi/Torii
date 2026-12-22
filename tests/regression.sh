#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
export TORII_TEST_ROOT="$fixture/roots"
mkdir -p "$fixture/bin" "$fixture/mock" "$TORII_TEST_ROOT"
cp "$repo/bin/torii" "$fixture/bin/"
cp -R "$repo/lib" "$fixture/"
cat >> "$fixture/lib/registry.sh" <<'REGISTRY'

for backend in "${TORII_BACKENDS[@]}"; do
    TORII_PATH[$backend]="$TORII_TEST_ROOT/$backend"
done
REGISTRY

# Keep host managers and runners outside the fixture's command lookup.
for utility in cat chmod dirname mkdir readlink rm; do
    ln -s "$(type -P "$utility")" "$fixture/mock/$utility"
done
export PATH="$fixture/mock"
cli="$fixture/bin/torii"
source "$fixture/lib/registry.sh"
source "$fixture/lib/health.sh"

check() {
    local expected_status="$1" expected_output="$2"
    shift 2
    local output status=0
    output=$("$@" 2>&1) || status=$?
    if [[ "$status" != "$expected_status" || "$output" != *"$expected_output"* ]]; then
        printf 'FAIL %s\nExpected status %s and output containing %q\nGot status %s and output %q\n' \
            "$*" "$expected_status" "$expected_output" "$status" "$output" >&2
        exit 1
    fi
}

mock() {
    local name="$1" status="$2"
    cat > "$fixture/mock/$name" <<SCRIPT
#!/bin/bash
printf '%s\\n' '$name'
printf '<%s>\\n' "\$@"
exit $status
SCRIPT
    chmod +x "$fixture/mock/$name"
}

database() {
    local path="${TORII_PATH[$1]}${TORII_DATABASE[$1]}"
    mkdir -p "${path%/*}"
    : > "$path"
}

check 3 UNKNOWN torii_health
check 3 UNKNOWN torii_health ''
check 3 UNKNOWN torii_health 'bad[backend]'
check 1 ABSENT torii_health debian
for action in run native search info; do
    check 1 'unknown backend' "$cli" "$action" bogus argument
    check 1 ABSENT "$cli" "$action" debian argument
done
check 1 'unknown backend' "$cli" shell bogus
check 1 ABSENT "$cli" shell debian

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
check 23 $'foxdeb\n<env>\n<PAGER=cat>\n</usr/bin/apt>\n<search>\n<two words>' "$cli" search debian 'two words'
check 1 '0 searches returned successfully.' "$cli" search -a term

database void
mock foxvoid 0
mock foxxbps 99
check 0 $'foxvoid\n<xbps-query>\n<-Rs>\n<two words>' "$cli" search void 'two words'
check 0 'Search returned exit status 23' "$cli" search --all term
check 0 'Skipped: DEGRADED' "$cli" search --all term
check 0 'Searched 2/9 backends.' "$cli" search --all term
check 0 '1 searches returned successfully.' "$cli" search --all term
check 0 '2' "$cli" status --count
database nix
mock foxnix 99
mock foxnix-run 0

check 0 READY torii_health nix

check 0 $'foxnix-run\n<nix>\n<--extra-experimental-features>\n<nix-command flakes>\n<search>\n<nixpkgs>\n<two words>' "$cli" search nix 'two words'



mkdir -p "${TORII_PATH[arch]}"
mock host-command 29
check 29 $'host-command\n<two words>' "$cli" run arch host-command 'two words'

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


expect_query() {
    local executable="$1" result="$2"
    shift 2
    {
        printf '#!/bin/bash\nexpected=('
        printf ' %q' "$@"
        printf ' )\n'
        cat <<'SCRIPT'
if (( "$#" != "${#expected[@]}" )); then
    printf 'Wrong argument count for %s: %s\n' "$0" "$*" >&2
    exit 97
fi
for argument in "$@"; do
    if [[ "$argument" != "${expected[0]}" ]]; then
        printf 'Wrong argument for %s: got %q, expected %q\n' "$0" "$argument" "${expected[0]}" >&2
        exit 97
    fi
    expected=("${expected[@]:1}")
done
SCRIPT
        printf 'printf %q %q\n' '%s\n' "$result"
    } > "$fixture/mock/$executable"
    chmod +x "$fixture/mock/$executable"
}

check_output() {
    local expected="$1" output
    shift
    output=$("$@") || exit 1
    if [[ "$output" != "$expected" ]]; then
        printf 'FAIL %s\nExpected %q\nGot %q\n' "$*" "$expected" "$output" >&2
        exit 1
    fi
}

check 1 DEGRADED "$cli" search fedora --exact term
mkdir -p "${TORII_PATH[alpine]}"
mock foxalpine 0
check 1 DEGRADED "$cli" search alpine --installed term
expect_query foxfed 'term 2-1.x86_64' rpm -qa --queryformat '%{NAME}\t%{VERSION}-%{RELEASE}.%{ARCH}\n'
check_output 'term 2-1.x86_64' "$cli" search fedora --installed term

for backend in "${TORII_BACKENDS[@]}"; do
    if [[ "$backend" == slackware ]]; then
        mkdir -p "${TORII_PATH[$backend]}${TORII_DATABASE[$backend]}"
    else
        database "$backend"
    fi
    mock "${TORII_MANAGER[$backend]}" 0
    if [[ -n "${TORII_RUNNER[$backend]}" ]]; then
        mock "${TORII_RUNNER[$backend]}" 0
    fi
done

check 0 $'pacman\n<-Ss>\n<two words>' "$cli" search arch 'two words'
check 0 $'foxdeb\n<env>\n<PAGER=cat>\n</usr/bin/apt>\n<search>\n<two words>' "$cli" search debian 'two words'
check 0 $'foxdnf\n<search>\n<two words>' "$cli" search fedora 'two words'
check 0 $'foxemerge\n<--search>\n<two words>' "$cli" search gentoo 'two words'
check 0 $'foxvoid\n<xbps-query>\n<-Rs>\n<two words>' "$cli" search void 'two words'
check 0 $'foxapk\n<search>\n<two words>' "$cli" search alpine 'two words'
check 0 $'foxnix-run\n<nix>\n<--extra-experimental-features>\n<nix-command flakes>\n<search>\n<nixpkgs>\n<two words>' "$cli" search nix 'two words'
check 0 $'foxzypper\n<search>\n<two words>' "$cli" search opensuse 'two words'
check 0 $'foxslackpkg\n<search>\n<two words>' "$cli" search slackware 'two words'
check 0 '9 searches returned successfully.' "$cli" search -a term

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
check 0 'Queried 9/9 backends.' "$cli" info --all term
mock foxdnf 42
check 42 foxdnf "$cli" info fedora term
check 0 'Information query returned exit status 42' "$cli" info -a term
check 0 '8 information queries returned successfully.' "$cli" info -a term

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

expect_query foxemerge 'a+b' --search '%(?-i:^a\+b$)'
expect_query foxdeb 'a+b - result' env PAGER=cat /usr/bin/apt-cache --names-only search '^a\+b$'
check 0 '7 searches returned successfully.' "$cli" search --all --exact 'a+b'
check 0 'Unsupported: Slackpkg' "$cli" search -a --exact 'a+b'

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
check 0 '8 searches returned successfully.' "$cli" search --all --installed --exact 'a+b'
check 0 '8 searches returned successfully.' "$cli" search --all --installed 'a+b'
check 0 'No matching packages.' "$cli" search --all --installed --exact 'a.*'

expect_query foxvoid '' xbps-query -Rs absent
expect_query foxapk '' search absent
check_output 'No matching packages.' "$cli" search void absent
check_output 'No matching packages.' "$cli" search alpine absent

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

# Container PTY output may use CRLF line endings.
expect_query foxapk $'nano\r' --quiet search --exact nano
check_output 'nano' "$cli" search alpine --exact nano

expect_query foxgent $'app-editors/nano-9.3\r' portageq match / ''
check_output 'app-editors/nano-9.3' "$cli" search gentoo --installed --exact nano

printf 'Torii regression tests passed.\n'
