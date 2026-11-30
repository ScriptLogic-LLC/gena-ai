#!/usr/bin/env bash
# tests/docs_counts.sh — single source of truth for inventory counts, plus a
# drift check so docs cannot silently disagree with the filesystem.
#   bash tests/docs_counts.sh            # human-readable
#   bash tests/docs_counts.sh --shell    # MODULES=.. LEAFS=.. (for eval)
#   bash tests/docs_counts.sh --check    # exit 1 if any docs/*.md count is stale
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

MODULES="$(find "$ROOT/infra/modules" -mindepth 2 -maxdepth 2 -type d | wc -l | tr -d ' ')"
# Leaf = a terragrunt.hcl under envs/accounts, excluding Terragrunt's download
# cache (those are copies of module READMEs/configs, not leafs).
LEAFS="$(find "$ROOT/infra/envs" "$ROOT/infra/accounts" -name terragrunt.hcl -not -path '*/.terragrunt-cache/*' | wc -l | tr -d ' ')"
TFTEST_FILES="$(find "$ROOT/infra/modules" -name '*.tftest.hcl' -not -path '*/.terraform/*' | wc -l | tr -d ' ')"
TFTEST_RUNS="$(find "$ROOT/infra/modules" -name '*.tftest.hcl' -not -path '*/.terraform/*' -exec grep -h '^run "' {} + | wc -l | tr -d ' ')"

case "${1:-}" in
  --shell)
    printf 'MODULES=%s LEAFS=%s TFTEST_FILES=%s TFTEST_RUNS=%s\n' "$MODULES" "$LEAFS" "$TFTEST_FILES" "$TFTEST_RUNS"
    ;;
  --check)
    bad=0
    # Any "<N> modules" / "<N> leafs" / "leaf configs (<N>)" / "<N>/<N>" claim in
    # the docs must equal the filesystem count. Only inventory-sized claims
    # (N >= 10) are checked: small numbers are subsets ("all 4 FinOps budget
    # modules", "3 terratest tests"), not the inventory. Known limitation: a
    # stale claim that happens to be < 10 would not be caught.
    while IFS=: read -r file line num kind; do
      [[ "$num" -lt 10 ]] && continue
      want="$MODULES"; [[ "$kind" == leaf ]] && want="$LEAFS"
      if [[ "$num" != "$want" ]]; then
        printf 'STALE %s:%s claims %s %ss, filesystem has %s\n' "${file#"$ROOT"/}" "$line" "$num" "$kind" "$want" >&2
        bad=1
      fi
    done < <(
      grep -noE '\b[0-9]+ (validated )?modules\b' "$ROOT"/docs/*.md | sed -E 's/^([^:]+):([0-9]+):([0-9]+).*/\1:\2:\3:module/'
      grep -noE '\b[0-9]+ leafs?\b|leaf configs \([0-9]+\)|all leaves, [0-9]+/[0-9]+' "$ROOT"/docs/*.md \
        | sed -E 's/^([^:]+):([0-9]+):.*[^0-9]([0-9]+)(\/[0-9]+)?[^0-9]*$/\1:\2:\3:leaf/; s/^([^:]+):([0-9]+):([0-9]+) leafs?$/\1:\2:\3:leaf/'
    )
    if [[ "$bad" -eq 1 ]]; then exit 1; fi
    printf 'docs counts match filesystem: %s modules, %s leafs\n' "$MODULES" "$LEAFS"
    ;;
  *)
    printf 'modules=%s leafs=%s terraform-test files=%s runs=%s\n' "$MODULES" "$LEAFS" "$TFTEST_FILES" "$TFTEST_RUNS"
    ;;
esac
