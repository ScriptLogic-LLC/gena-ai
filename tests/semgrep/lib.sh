#!/usr/bin/env bash
# tests/semgrep/lib.sh — shared helpers, sourced by run.sh and scan.sh.
#
# sg <dir> <semgrep args...> runs Semgrep with <dir> as the working directory, using a local
# `semgrep` binary if there is one (SEMGREP=/path overrides), otherwise the pinned official
# image via docker. Returns 127 when neither is available.
#
# The image tag is immutable on Docker Hub (X.Y.Z tags cannot be re-pushed), so pinning the
# tag is a real pin. Keep it equal to the version the rules were verified against.

SEMGREP_VERSION="1.187.0"
SEMGREP_IMAGE="${SEMGREP_IMAGE:-semgrep/semgrep:${SEMGREP_VERSION}}"
SEMGREP_BIN="${SEMGREP:-$(command -v semgrep || true)}"

# Rules path RELATIVE to the scan root. Relative is required: the rules' `paths.include`
# globs (infra/modules/**/*.tf) are matched against repo-relative paths, and a relative path
# also resolves identically inside the docker container.
RULES_REL="infra/.semgrep/rules/controls-as-code.yaml"

sg() {
  local dir="$1"; shift
  export SEMGREP_SEND_METRICS=off
  if [[ -n "$SEMGREP_BIN" ]]; then
    (cd "$dir" && "$SEMGREP_BIN" --metrics=off --disable-version-check "$@" </dev/null)
  elif command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    docker run --rm -v "$dir:/src" -w /src "$SEMGREP_IMAGE" \
      semgrep --metrics=off --disable-version-check "$@" </dev/null
  else
    return 127
  fi
}

sg_available() { [[ -n "$SEMGREP_BIN" ]] || { command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; }; }
