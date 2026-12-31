#!/bin/bash
# Build devin-agent_1.0_all.deb from the devin-agent-pkg/ source tree.
# The icon is copied from the installed Devin Desktop package (or a generated
# fallback) at build time, so no binary image lives in this repository.
set -e
cd "$(dirname "$0")"
B=$(mktemp -d)
cp -r devin-agent-pkg/* "$B/"
mkdir -p "$B/usr/share/pixmaps"
if [ -f /usr/share/pixmaps/devin-desktop.png ]; then
  cp /usr/share/pixmaps/devin-desktop.png "$B/usr/share/pixmaps/devin-agent.png"
else
  python3 - "$B/usr/share/pixmaps/devin-agent.png" <<'PY'
import struct,zlib,sys
W=H=128
def px(x,y):
    dx,dy=x-W/2,y-H/2
    if dx*dx+dy*dy<(W/2-4)**2: return (60,100,220,255)   # blue disc
    return (0,0,0,0)
raw=b''.join(b'\x00'+b''.join(struct.pack('4B',*px(x,y)) for x in range(W)) for y in range(H))
def chunk(t,d): return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
png=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',W,H,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(raw))+chunk(b'IEND',b'')
open(sys.argv[1],'wb').write(png)
PY
fi
dpkg-deb --root-owner-group --build "$B" devin-agent_1.0_all.deb
rm -rf "$B"
echo "Built devin-agent_1.0_all.deb"
