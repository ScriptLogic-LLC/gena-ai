#!/usr/bin/env bash
# Contract suite wrapper: cloudflare/access-baseline (see tests/lib/run_module.sh for the checks).
set -euo pipefail
exec "$(dirname "${BASH_SOURCE[0]}")/../lib/run_module.sh" "cloudflare" "access-baseline"
