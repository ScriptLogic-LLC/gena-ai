#!/usr/bin/env bash
# Contract suite wrapper: azure/policy-baseline (see tests/lib/run_module.sh for the checks).
set -euo pipefail
exec "$(dirname "${BASH_SOURCE[0]}")/../lib/run_module.sh" "azure" "policy-baseline"
