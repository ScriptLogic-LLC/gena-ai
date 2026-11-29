#!/usr/bin/env bash
# Contract suite wrapper: aws/s3-public-access (see tests/lib/run_module.sh for the checks).
set -euo pipefail
exec "$(dirname "${BASH_SOURCE[0]}")/../lib/run_module.sh" "aws" "s3-public-access"
