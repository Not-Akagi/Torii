#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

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

check_output() {
    local expected="$1" output
    shift
    output=$("$@") || exit 1
    if [[ "$output" != "$expected" ]]; then
        printf 'FAIL %s\nExpected %q\nGot %q\n' "$*" "$expected" "$output" >&2
        exit 1
    fi
}
