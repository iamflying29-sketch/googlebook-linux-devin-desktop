#!/bin/bash
# Stop guard: if the turn ends while long-running work is flagged in progress,
# force one continuation instead of letting the session die silently.
# The flag file ~/.devin-work-in-progress is written by the agent during long
# autonomous work and cleared when the work is genuinely finished.
# stop_hook_active prevents loops: we only ever block once per turn.
INPUT=$(cat)
echo "$(date +%H:%M:%S) stop-hook fired: $INPUT" >> ~/.devin-stop-hook-log 2>/dev/null
ACTIVE=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('stop_hook_active', False))" 2>/dev/null)
if [ "$ACTIVE" = "True" ]; then
  exit 0
fi
FLAG=~/.devin-work-in-progress
if [ -f "$FLAG" ]; then
  # only honor a fresh flag (written within the last 3 hours)
  NOW=$(date +%s)
  MTIME=$(stat -c %Y "$FLAG" 2>/dev/null || echo 0)
  AGE=$(( NOW - MTIME ))
  if [ "$AGE" -lt 10800 ]; then
    echo '{"decision": "block", "reason": "Your turn ended but work is still flagged in progress. Continue the work now: check your last actions, finish the pending task, and keep narrating to the user in small steps. If the work is genuinely complete, delete ~/.devin-work-in-progress first, then stop."}'
    exit 0
  fi
fi
exit 0
