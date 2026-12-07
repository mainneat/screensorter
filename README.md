# screensorter

Stop screenshots from piling up on your Mac's Desktop.

screensorter is a tiny macOS utility. It tells macOS to save screenshots and screen recordings into `~/Screenshots` instead of the Desktop, then automatically sorts every new capture into dated subfolders. A **Screenshots** shortcut is added to your Desktop so the folder is always one click away:

```
~/Screenshots/
├── 2026-11/
│   ├── 2026-11-28/
│   └── 2026-11-30/
└── 2026-12/
    ├── 2026-12-06/
    └── 2026-12-07/
        ├── Screenshot 2026-12-07 at 14.46.00.png
        └── Screen Recording 2026-12-07 at 14.52.11.mov
```

- **One command to install, one to uninstall.** No app, no dependencies, nothing to keep running yourself.
- **Native only.** Uses tools that ship with macOS: `defaults`, `launchd`, `bash`, `stat`, `date`.
- **Works in any system language.** Files are sorted by creation date, not by name, so « Capture d'écran… », « Bildschirmfoto… » and friends are sorted too.
- **Safe.** Never overwrites a file, never touches anything outside `~/Screenshots`, and uninstalling leaves your files where they are.

## Requirements

- macOS (uses `launchctl bootstrap`, so macOS 10.11 El Capitan or later; tested target is recent macOS)
- A user account where you can open Terminal. No admin password needed: everything is installed in your home folder.

## Install

Open **Terminal** (Applications → Utilities → Terminal) and paste:

```bash
curl -fsSL https://raw.githubusercontent.com/mainneat/screensorter/main/install.sh | bash
```

Or, if you prefer to read the script before running it (recommended):

```bash
git clone https://github.com/mainneat/screensorter.git
cd screensorter
bash install.sh
```

You should see:

```
screensorter installed. Screenshots now go to /Users/<you>/Screenshots (shortcut on your Desktop), sorted by date.
```

macOS may ask whether **Terminal** can access your Desktop folder: click **OK** so the installer can add the shortcut.

### Check that it works

1. Take a screenshot with **Cmd+Shift+4** (or Cmd+Shift+3).
2. Open the **Screenshots** shortcut on your Desktop.
3. Within a few seconds the file appears in `YYYY-MM/YYYY-MM-DD/`.

Tip: you can also drag it into the Finder sidebar.

> **Why does it take ~5 seconds?** After a capture, macOS shows a floating thumbnail in the corner and only writes the file once it disappears. That delay comes from macOS, not from screensorter. To turn it off: press **Cmd+Shift+5** → **Options** → uncheck **Show Floating Thumbnail**.

## Uninstall

From the cloned folder:

```bash
bash install.sh --uninstall
```

Or, if you installed with curl:

```bash
curl -fsSL https://raw.githubusercontent.com/mainneat/screensorter/main/install.sh | bash -s -- --uninstall
```

Screenshots go back to the Desktop and the Desktop shortcut is removed. Everything already in `~/Screenshots` stays where it is.

## How it works

The installer does three things:

1. **Changes the save location.** `defaults write com.apple.screencapture location ~/Screenshots` tells macOS to save every capture there: screenshots and screen recordings, whether taken with the keyboard shortcuts or with Cmd+Shift+5.
2. **Installs a LaunchAgent** at `~/Library/LaunchAgents/com.local.screensorter.plist`. It uses `WatchPaths` on `~/Screenshots`, so macOS runs the sorter only when that folder changes. No polling, no process running between captures.
3. **Installs the sorter** at `~/.screensorter/sort.sh`. It moves every file at the root of `~/Screenshots` into `YYYY-MM/YYYY-MM-DD/`, based on the file's creation date. It skips hidden temp files (macOS writes `.Screenshot…` first, then renames it) and adds ` (2)`, ` (3)`… if a file with the same name already exists.
4. **Adds a shortcut** `~/Desktop/Screenshots` pointing to `~/Screenshots`. If something named `Screenshots` is already on your Desktop, it is left alone and no shortcut is added.

Files installed:

| Path | What it is |
| --- | --- |
| `~/Screenshots/` | Where your captures go (created if missing) |
| `~/.screensorter/sort.sh` | The sorter script |
| `~/Library/LaunchAgents/com.local.screensorter.plist` | The background agent that runs the sorter |
| `~/Desktop/Screenshots` | Shortcut (symbolic link) to `~/Screenshots` |

Running the installer again is safe: it rewrites these files and reloads the agent.

## FAQ

**My old screenshots on the Desktop weren't moved.**
That's on purpose: screensorter never touches files outside `~/Screenshots`. Drag them into `~/Screenshots` and they'll be sorted right away.

**I changed the save location in Cmd+Shift+5 → Options and sorting stopped.**
The agent only watches `~/Screenshots`. Pick **Other Location…** → `~/Screenshots` again, or simply re-run the installer.

**Why is the real folder in `~/Screenshots` and not directly on the Desktop?**
`~/Desktop`, `~/Documents` and `~/Pictures` are protected by macOS privacy permissions (TCC). A background agent writing there can be blocked silently, and sorting would stop without any error. So the files live in `~/Screenshots`, and the Desktop only holds a shortcut to it.

**I deleted the Desktop shortcut by mistake.**
Re-run the installer, or recreate it yourself: `ln -s ~/Screenshots ~/Desktop/Screenshots`.

**Screenshots aren't being sorted. How do I debug it?**
Check that the agent is loaded:

```bash
launchctl print gui/$(id -u)/com.local.screensorter | head -20
```

Run the sorter by hand and look for errors:

```bash
bash -x ~/.screensorter/sort.sh
```

Check where macOS currently saves captures (it should print your `~/Screenshots` path):

```bash
defaults read com.apple.screencapture location
```

If anything looks off, re-run the installer.

**Does it need Full Disk Access or admin rights?**
No. Everything lives in your home folder and runs as your user.

## Roadmap

- `--split`: separate `Photos/` and `Videos/` inside each day folder.
- Configurable base folder and folder format (`SS_DIR`, `SS_FORMAT="%Y/%m/%d"`).
- `--sort-desktop`: sweep existing Desktop screenshots into the sorted structure once.
- Homebrew tap.
- Optional notification after each sort.

## License

[MIT](LICENSE)
