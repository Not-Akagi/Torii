#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

test_initial_health() {
    check 3 UNKNOWN torii_health
    check 3 UNKNOWN torii_health ''
    check 3 UNKNOWN torii_health 'bad[backend]'
    check 1 ABSENT torii_health debian
}
