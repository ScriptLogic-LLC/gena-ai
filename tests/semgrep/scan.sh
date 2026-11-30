#!/usr/bin/env bash
# tests/semgrep/scan.sh — the Semgrep judge: scan infra/ with this repo's custom rules AND the
# registry Terraform ruleset, write SARIF to reports/semgrep-results.sarif, and exit 1 if
# anything was found. ADVISORY: the pipelines swallow the exit code; the count is the signal.
#
#   bash tests/semgrep/scan.sh
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
# shellcheck source=tests/semgrep/lib.sh
source "$HERE/lib.sh"

if ! sg_available; then
  echo "SKIP: neither semgrep nor a running docker daemon is available. Nothing scanned."
  exit 0
fi

mkdir -p "$ROOT/reports"
OUT="$ROOT/reports/semgrep-results.sarif"

echo "## Semgrep ${SEMGREP_VERSION}: custom rules + p/terraform over infra/"
# stdout is the SARIF document; keep stderr (progress, errors) out of it.
sg "$ROOT" --config "$RULES_REL" --config p/terraform --sarif --quiet infra >"$OUT"

if ! command -v jq >/dev/null 2>&1; then
  echo "scan complete; jq not installed so findings were not counted (see $OUT)"
  exit 0
fi

n="$(jq '[.runs[].results[]?] | length' "$OUT")"
echo "findings: $n  (SARIF: reports/semgrep-results.sarif)"
if [[ "$n" -gt 0 ]]; then
  jq -r '.runs[].results[]? | "  \(.ruleId | split(".") | last)  \(.locations[0].physicalLocation.artifactLocation.uri):\(.locations[0].physicalLocation.region.startLine)"' "$OUT" | head -40
  exit 1
fi
