#!/bin/bash
# One-time setup: persistent devin-agent command channel in the droid VM.
set -e
mkdir -p "$HOME/.local/bin" "$HOME/.config/systemd/user"
cat > "$HOME/.local/bin/devin-agent" <<'AGENT'
#!/bin/bash
CMD=/mnt/shared/Documents/droid.cmd
OUT=/mnt/shared/Documents/droid.out
exec 9>"$HOME/devin-agent.lock" 2>/dev/null
flock -n 9 || exit 0
while :; do
  if [ -s "$CMD" ]; then
    sleep 0.2
    timeout 600 bash -lc "$(cat "$CMD")" >"$OUT" 2>&1
    echo "rc=$?" >>"$OUT"
    rm -f "$CMD"
  else
    sleep 0.5
  fi
done
AGENT
chmod +x "$HOME/.local/bin/devin-agent"
cat > "$HOME/.config/systemd/user/devin-agent.service" <<'UNIT'
[Unit]
Description=Devin agent command channel
[Service]
ExecStart=%h/.local/bin/devin-agent
Restart=always
RestartSec=3
[Install]
WantedBy=default.target
UNIT
systemctl --user daemon-reload
systemctl --user enable --now devin-agent.service
loginctl enable-linger "$USER" 2>/dev/null || true
echo "devin-agent installed and running"
