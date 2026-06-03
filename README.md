# v2start

Install v2ray as a macOS LaunchAgent with one script. Includes `v2start`, `v2stop`, and `v2status` commands.

## Requirements

- macOS (Apple Silicon or Intel)
- v2ray config files accessible on disk (iCloud Drive or custom path)

## Install

```bash
git clone https://github.com/revectores/v2start.git
cd v2start
bash install.sh
```

The script will:
1. Download v2ray binary + geo data to `/usr/local/opt/v2ray/`
2. Create a symlink from `/usr/local/opt/v2ray/config` → your config directory (iCloud or custom)
3. Install `~/Library/LaunchAgents/com.rex.v2ray.plist` (runs at login, auto-restarts on crash)
4. Put `v2start`, `v2stop`, `v2status` in `/usr/local/bin/`

To pin a specific v2ray version:

```bash
V2RAY_VERSION=5.47.0 bash install.sh
```

## Usage

```bash
v2start    # load and start the LaunchAgent
v2stop     # stop and unload the LaunchAgent
v2status   # show running state + last 10 log lines
```

## Config layout

Your config directory should contain `.json` files:

```
configurations/v2ray/
├── aws-osaka.json
├── gcp-osaka.json
└── us.json
```

The install script asks which file to use as the startup config.  
To change it later, edit the plist:

```bash
nano ~/Library/LaunchAgents/com.rex.v2ray.plist
# update the -config argument, then:
v2stop && v2start
```

## Uninstall

```bash
bash uninstall.sh
```

Removes the plist, control scripts, and optionally the install directory.  
Config files in iCloud are never touched.
