#!/bin/bash
# devin-bridge: watches ~/devin.cmd , anything Devin writes there gets
# executed in THIS session (full permissions), output to ~/devin.out.
cd "$HOME" || exit 1
echo "devin-bridge: listening for commands..."
while :; do
  if [ -s ~/devin.cmd ]; then
    bash ~/devin.cmd > ~/devin.out 2>&1
    rm -f ~/devin.cmd
    echo "--- done $(date +%T) ---" >> ~/devin.out
  fi
  sleep 0.5
done
