# Googlebook Linux Devin Desktop

A background command channel that lets the Devin Desktop agent work inside the Googlebook's Linux Terminal
environment without popping terminal windows onto the screen, plus a matching channel inside the second,
separate Linux environment that the Terminal app provides. It started as a workaround for a real annoyance:
every action the agent needed in the real session had to be typed into a visible terminal.

## The problem

Devin Desktop does not come from the Apps Lab either. Like Firefox, it was installed on my Googlebook by
hand, and once installed it runs inside its own isolated copy of the Linux environment. From inside that sandbox, the system folders are read-only, the agent cannot see the processes of
the real terminal session, and there is no way to request that a command run on my side. Working with
the agent meant a loop of "run this in your terminal for me", with windows opening and closing on the desktop
all day.

## What I found first

Before building the channel, I checked every way out of the sandbox, so the design rests on what is actually
true about this system:

- The agent's home directory is the same home directory as my session, and it is writable from both
  sides. `/usr/local` and the Apps Lab's app metadata folder are also visible from the sandbox and reflect writes
  made on my side.
- Mounting a read-only folder read-write is refused, entering my session's processes is impossible
  because they live in a separate namespace, the sandbox's own command queue only runs commands inside the same
  isolated copy, and the desktop portal service exposes no way to inject input or take a screenshot.
- Commands run in my session context do get real passwordless `sudo`, and installing packages only
  works there, through `linuxd-install-runner` or `linuxd-deb-install`.

## How the channel works

Two pieces, one per environment.

**Inside the main Linux environment** (the one the Apps Lab manages), the `devin-agent` package installs a
small daemon as a real application. Its desktop entry has `Terminal=false`, so launching it opens no window at
all, and the Apps Lab generates its bridge app automatically the same way it does for every registered app. The
daemon watches `~/devin.cmd` for a command file, runs the command in my real session where `sudo`
works, and writes the result to `~/devin.out`. A lock file keeps it to a single instance, and every command
gets a ten-minute limit.

Starting it needs no terminal: the bridge app's launcher activity starts it straight from Android, for example
over Wireless debugging:

```
adb shell am start -n com.google.android.linuxhub.bridge.devin_agent/com.google.android.linuxhub.bridge.BridgeLauncherActivity
```

**Inside the Terminal app's own Debian environment** (the separate `droid@debian` virtual machine), the same
daemon runs as a systemd user service. That environment shares `/mnt/shared/Documents` with Android, so the
service watches `droid.cmd` and writes `droid.out` there instead. `droid-agent-setup.sh` installs the service
once, and `loginctl enable-linger` keeps it alive between sessions and across reboots.

`devin-bridge.sh` is the earlier, manual version of the same idea, kept as a fallback: run it in any visible
terminal and it watches the same files. It dies with its terminal, which is exactly the problem the daemon
solves.

## What the agent can do through it

- Run any command in the real Linux session, including package installs, without a window appearing.
- Drive the Android side over the paired adb connection: read the screen's accessibility tree, tap and type,
  launch apps, and pull screenshots for verification.
- Reach the second Linux environment through the shared Documents folder.

## Install it

You need a Googlebook, its Linux Terminal, and passwordless `sudo`.

Main environment:

```
bash build-deb.sh
sudo linuxd-deb-install devin-agent_1.0_all.deb
```

Then start it once through the Apps Lab entry (menu, then Open) or with the adb line above.

Second environment, run once in the Terminal app:

```
bash /mnt/shared/Documents/droid-agent-setup.sh
```

(or copy `droid-agent-setup.sh` to that location first if it is not already there).

## Files

| File | What it is |
|---|---|
| `devin-agent-pkg/` | Debian package source for the main-environment daemon |
| `devin-agent-pkg/usr/local/bin/devin-agent` | The daemon itself |
| `devin-agent-pkg/usr/share/applications/devin-agent.desktop` | The desktop entry, `Terminal=false` |
| `devin-agent-pkg/usr/share/metainfo/devin-agent.metainfo.xml` | The AppStream metadata |
| `devin-agent-pkg/DEBIAN/control` | The package metadata |
| `build-deb.sh` | Builds the `.deb`, supplying the icon at build time |
| `droid-agent-setup.sh` | One-time installer for the second environment's systemd service |
| `devin-bridge.sh` | The manual fallback channel |

## Limitations

- The channel gives an agent the same rights as a terminal command, which includes `sudo`. Only run it if you
  are comfortable with that, and know that anything that can write `~/devin.cmd` can use it.
- After a full Linux reset everything inside the environment is gone. Keep the package in Android Documents,
  which survives, and reinstall.
- The bridge app that starts the daemon without a window is generated by the Apps Lab, so the package must be
  installed through `linuxd-deb-install` for it to appear.

## Dead stop protection (stop guard)

Devin Desktop has a rare failure mode where a single oversized response ends the
turn before anything is applied, and the session then sits silently waiting for
instructions even though the work is unfinished. Compression does not help there
because compression handles long conversations, not single responses.

The stop guard closes that hole. It registers a Stop hook in
`~/.config/devin/config.json`. When a turn ends while work is flagged in
progress (the flag file `~/.devin-work-in-progress`), the hook blocks the stop
once and tells the agent to continue, so a cut off turn can never leave the
session dead. The guard can never loop because it only blocks once per turn.

The companion script `stopguard-verify.sh` makes the protection update proof.
It runs from `.bashrc` and desktop autostart, and it reinstalls the hook script
and re-registers the hook in the configuration if an update ever wipes either
one. The logic is the same self healing pattern I use for the Firefox fix and
the screen keep daemon.

### Files for the stop guard

| Path | What it is |
|---|---|
| `stop-guard.sh` | The Stop hook itself. Installed to `~/.config/devin/hooks/stop-guard.sh` with a copy in `~/bin`. |
| `stopguard-verify.sh` | The self healing verifier. Runs at every shell login and desktop autostart. |

## Disclaimer and license

MIT License, see [LICENSE](LICENSE). This is an independent, unofficial project. It is not affiliated with,
endorsed by, or sponsored by Google, Lenovo, Cognition or any other company named here. All product names
belong to their owners.
