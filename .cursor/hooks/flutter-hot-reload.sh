#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
input="$(cat)"
file_path="$(printf '%s' "$input" | python3 -c "import json,sys; d=json.load(sys.stdin); print(d.get('file_path',''))" 2>/dev/null || true)"

if [[ ! "$file_path" =~ ^lib/.*\.dart$ ]]; then
  exit 0
fi

SESSION="$ROOT/.dart_tool/flutter_dev_session.json"
if [[ ! -f "$SESSION" ]]; then
  exit 0
fi

FLUTTER="$("$ROOT/tool/flutter_bin.sh")"
DART="${FLUTTER%flutter}dart"

if ! "$DART" "$ROOT/tool/hot_reload.dart" 2>/dev/null; then
  exit 0
fi
exit 0