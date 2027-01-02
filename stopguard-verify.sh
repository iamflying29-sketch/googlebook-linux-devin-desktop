#!/bin/bash
# Self-healing verifier for the stop-guard hook. Runs from bashrc/autostart.
# Reinstalls the hook script and re-registers it in config.json if either is missing.
HOOK=~/.config/devin/hooks/stop-guard.sh
SRC=~/bin/stop-guard.sh
mkdir -p ~/.config/devin/hooks
[ ! -s "$HOOK" ] && [ -s "$SRC" ] && cp "$SRC" "$HOOK" && chmod +x "$HOOK"
[ ! -s "$HOOK" ] && exit 0
python3 - <<'PYEOF' 2>/dev/null
import json, os
p = os.path.expanduser('~/.config/devin/config.json')
try:
    d = json.load(open(p))
except Exception:
    d = {"version": 1}
hooks = d.setdefault('hooks', {})
stop = hooks.get('Stop', [])
cmd = 'bash ~/.config/devin/hooks/stop-guard.sh'
found = False
for entry in stop:
    for h in entry.get('hooks', []):
        if 'stop-guard' in h.get('command', ''):
            found = True
if not found:
    stop.append({"matcher": "", "hooks": [{"type": "command", "command": cmd}]})
    hooks['Stop'] = stop
    json.dump(d, open(p, 'w'), indent=2)
PYEOF
