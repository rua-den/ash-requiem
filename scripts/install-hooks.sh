#!/bin/sh
set -eu

ROOT_DIR="$(git rev-parse --show-toplevel)"
cd "$ROOT_DIR"

git config core.hooksPath .githooks
chmod +x .githooks/pre-commit .githooks/commit-msg .githooks/pre-push scripts/*.py scripts/*.sh 2>/dev/null || true

PYTHON_BIN="${PYTHON_BIN:-python3}"
if ! command -v "$PYTHON_BIN" >/dev/null 2>&1; then
  PYTHON_BIN="python"
fi

"$PYTHON_BIN" scripts/validate_project.py --all

printf '%s\n' \
  "Installed ASH REQUIEM hooks via core.hooksPath=.githooks" \
  "pre-commit: governance/status/provenance" \
  "commit-msg: feature-scoped conventional message" \
  "pre-push: full available checks"
