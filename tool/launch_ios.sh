#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
FLUTTER="$("$ROOT/tool/flutter_bin.sh")"
mkdir -p .dart_tool

if [[ -f .dart_tool/flutter_run.pid ]] && kill -0 "$(cat .dart_tool/flutter_run.pid)" 2>/dev/null; then
  echo "flutter run already active (PID $(cat .dart_tool/flutter_run.pid))"
  exit 0
fi

DEVICE_NAME="${FLUTTER_IOS_DEVICE_NAME:-iPhone 18 Pro}"
DEVICE_ID="$("$FLUTTER" devices --machine 2>/dev/null | python3 -c "
import json, sys
name = sys.argv[1]
devices = json.load(sys.stdin)
for d in devices:
    if d.get('name') == name and d.get('targetPlatform') == 'ios':
        print(d['id'])
        sys.exit(0)
for d in devices:
    if d.get('targetPlatform') == 'ios' and d.get('emulator') is True:
        print(d['id'])
        sys.exit(0)
sys.exit(1)
" "$DEVICE_NAME" 2>/dev/null || true)"

if [[ -z "${DEVICE_ID:-}" ]]; then
  echo "No iOS simulator found. Open Simulator and retry." >&2
  exit 1
fi

LOG=".dart_tool/flutter_run.log"
: > "$LOG"
rm -f .dart_tool/flutter_dev_session.json

nohup "$FLUTTER" run -d "$DEVICE_ID" >>"$LOG" 2>&1 &
echo $! >.dart_tool/flutter_run.pid

for _ in $(seq 1 90); do
  if grep -q "Dart VM Service" "$LOG"; then
    VM_HTTP="$(grep -oE 'http://127\.0\.0\.1:[0-9]+/[^[:space:]]+/' "$LOG" | head -1)"
    VM_WS="$(grep -oE 'ws://127\.0\.0\.1:[0-9]+/[^[:space:]]+/ws' "$LOG" | head -1)"
    python3 -c "
import json
print(json.dumps({
  'vmServiceHttp': '$VM_HTTP',
  'vmServiceWs': '$VM_WS',
  'deviceId': '$DEVICE_ID',
  'deviceName': '$DEVICE_NAME',
  'runPid': int(open('.dart_tool/flutter_run.pid').read().strip()),
}, indent=2))
" >.dart_tool/flutter_dev_session.json
    echo "Launched on $DEVICE_NAME ($DEVICE_ID)"
    echo "VM: $VM_HTTP"
    exit 0
  fi
  if ! kill -0 "$(cat .dart_tool/flutter_run.pid)" 2>/dev/null; then
    echo "flutter run exited early. Log:" >&2
    tail -30 "$LOG" >&2
    exit 1
  fi
  sleep 2
done

echo "Timed out waiting for VM Service. See $LOG" >&2
exit 1