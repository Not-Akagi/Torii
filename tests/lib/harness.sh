#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

repo=$(cd -- "$tests_dir/.." && pwd)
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
