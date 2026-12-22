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
for action in run native search; do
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

printf 'Torii regression tests passed.\n'
