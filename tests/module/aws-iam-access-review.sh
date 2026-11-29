#!/usr/bin/env bash
# Contract suite wrapper: aws/iam-access-review (see tests/lib/run_module.sh for the checks).
set -euo pipefail
exec "$(dirname "${BASH_SOURCE[0]}")/../lib/run_module.sh" "aws" "iam-access-review"
