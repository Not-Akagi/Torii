#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only

set -euo pipefail

tests_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$tests_dir/lib/harness.sh"
source "$tests_dir/lib/assertions.sh"
source "$tests_dir/lib/fixtures.sh"
source "$tests_dir/cases/health.sh"
source "$tests_dir/cases/dispatch.sh"
source "$tests_dir/cases/arguments.sh"
source "$tests_dir/cases/search-broad.sh"
source "$tests_dir/cases/search-exact.sh"
source "$tests_dir/cases/search-installed.sh"
source "$tests_dir/cases/info.sh"
source "$tests_dir/cases/global.sh"

# These checks build up a partially ready fixture one backend at a time.
test_initial_health
test_unavailable_dispatch
test_repair_dispatch
test_debian_broad_failure
test_global_all_failed
test_void_broad
test_global_partial_readiness
test_nix_broad
test_host_dispatch
test_base_arguments
test_degraded_exact
test_local_database_validation

# Global cases reuse the mocks installed by the preceding adapter cases.
mock_all_backends
test_broad_adapters
test_global_broad
test_info_adapters
test_global_info
test_exact_adapters
test_global_exact
test_installed_adapters
test_global_installed
test_broad_no_matches
test_global_query_failures
test_discovery_arguments
test_alpine_exact_crlf
test_gentoo_installed_crlf

printf 'Torii regression tests passed.\n'
