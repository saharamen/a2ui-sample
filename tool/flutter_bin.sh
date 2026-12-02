#!/usr/bin/env bash
set -euo pipefail
if [[ -n "${FLUTTER_BIN:-}" ]]; then
  echo "$FLUTTER_BIN"
  exit 0
fi
if command -v asdf >/dev/null 2>&1; then
  ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  if [[ -f "$ROOT/.tool-versions" ]]; then
  (
    cd "$ROOT"
    echo "$(asdf which flutter)"
  )
    exit 0
  fi
fi
echo "${HOME}/.asdf/installs/flutter/3.50.1-stable/bin/flutter"