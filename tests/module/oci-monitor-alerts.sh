#!/usr/bin/env bash
# Contract suite wrapper: oci/monitor-alerts (see tests/lib/run_module.sh for the checks).
set -euo pipefail
exec "$(dirname "${BASH_SOURCE[0]}")/../lib/run_module.sh" "oci" "monitor-alerts"
