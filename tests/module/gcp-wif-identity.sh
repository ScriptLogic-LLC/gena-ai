#!/usr/bin/env bash
# Contract suite wrapper: gcp/wif-identity (see tests/lib/run_module.sh for the checks).
set -euo pipefail
exec "$(dirname "${BASH_SOURCE[0]}")/../lib/run_module.sh" "gcp" "wif-identity"