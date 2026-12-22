#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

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

mock_all_backends() {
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
}
