#!/usr/bin/env bash
# Contract suite wrapper: azure/rbac-identity (see tests/lib/run_module.sh for the checks).
set -euo pipefail
exec "$(dirname "${BASH_SOURCE[0]}")/../lib/run_module.sh" "azure" "rbac-identity"