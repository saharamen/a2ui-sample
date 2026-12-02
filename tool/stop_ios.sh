#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
PID_FILE=".dart_tool/flutter_run.pid"
if [[ -f "$PID_FILE" ]]; then
  PID="$(cat "$PID_FILE")"
  if kill -0 "$PID" 2>/dev/null; then
    kill -INT "$PID" 2>/dev/null || true
    sleep 1
    kill -TERM "$PID" 2>/dev/null || true
  fi
  rm -f "$PID_FILE" .dart_tool/flutter_dev_session.json
  echo "Stopped flutter run (PID $PID)"
else
  pkill -f "flutter run.*a2ui-sample" 2>/dev/null || true
  echo "No PID file; attempted pkill"
fi