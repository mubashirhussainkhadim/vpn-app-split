# vpn-app-split

A small **macOS and Windows** tool that lets **one app use your VPN while the rest of the Mac stays on the normal connection**, even when the VPN app has no per-app mode of its own. The shipped setup sends only **TikTok LIVE Studio** through **VPNIFY**; both are one-line settings (see *Customising*).

<p align="center"><img src="macos/app/icon1024.png" width="160" alt="icon"></p>

## How it works

1. A root LaunchDaemon watches for the VPN to be `Connected` (via `scutil --nc list`).
2. When it is, it starts [sing-box](https://github.com/SagerNet/sing-box) with a TUN inbound and two outbounds, both plain `direct` but **bound to a specific interface**:
   * `vpn` bound to the VPN's `utun` interface
   * `direct` bound to your normal interface (e.g. `en0`)
3. One routing rule, `process_path_regex`, sends the chosen app (and all its helper processes) to `vpn`; everything else goes to `direct`.
4. The tunnel also gets an IPv6 address, otherwise IPv6 traffic would bypass sing-box and leave through the VPN.
5. When the VPN disconnects, or the switch is turned off, sing-box is stopped and the Mac is back to normal.

A SwiftUI window app (`TikTok VPN Split.app`) is the on/off switch and status panel. It needs no password: it only creates or removes `/Users/Shared/tiktok-vpn-split.on`.

## macOS

### Requirements

* Apple silicon Mac, macOS 14+
* [Homebrew](https://brew.sh) and `brew install sing-box`
* Xcode command line tools (`xcode-select --install`) to build the app
* A VPN that exposes a normal `utun` interface (tested with VPNIFY)

### Install

```bash
brew install sing-box
git clone https://github.com/mubashirhussainkhadim/vpn-app-split.git
cd vpn-app-split

# 1. build the app and put it in /Applications
./macos/app/build.sh && cp -R "macos/app/TikTok VPN Split.app" /Applications/

# 2. install the background service (asks for your password once, in the terminal)
sudo cp macos/service/tiktok-vpn-split-daemon.sh macos/service/com.mubashir.tiktokvpnsplit.plist \
        macos/service/tiktok-vpn-split-install.sh macos/service/tiktok-vpn-split-uninstall.sh /opt/homebrew/etc/
sudo chmod 755 /opt/homebrew/etc/tiktok-vpn-split-*.sh
sudo /opt/homebrew/etc/tiktok-vpn-split-install.sh
```

The files are copied to `/opt/homebrew/etc` because a root process started by launchd cannot read `~/Documents` and similar protected folders.

Then turn your VPN on, open **TikTok VPN Split**, and restart the target app.

### Uninstall

```bash
sudo /opt/homebrew/etc/tiktok-vpn-split-uninstall.sh
```

### Customising

Edit `macos/service/tiktok-vpn-split-daemon.sh` before installing:

| What | Where |
| --- | --- |
| App to send through the VPN | `process_path_regex` in the generated config, default `.*/TikTok LIVE Studio\.app/.*` |
| VPN to watch | the bundle id `com.free.vpn.hotspot.secure.vpnify` in the `scutil --nc list` check |

Find your VPN's id with `scutil --nc list`. The same strings appear in `macos/app/main.swift` (status panel).

## Windows (experimental)

Same idea, same engine (sing-box with a TUN inbound, interface-bound outbounds and a `process_path_regex` rule). **This port was written without access to a Windows machine and has not been run yet**; please open an issue with the log if something fails.

* A SYSTEM scheduled task (`VPN App Split`) runs `daemon.ps1` at startup. It looks for a VPN adapter that owns the IPv4 default route (`0.0.0.0/0` or the `0.0.0.0/1` + `128.0.0.0/1` pair) and a normal adapter with a real gateway, then starts sing-box.
* `app.ps1` is the window app (WinForms): switch, status, country of the rest of the PC vs the app through the VPN, and a button that restarts the app. It only creates or deletes `C:\ProgramData\vpn-app-split\on`, so it needs no admin rights.
* `install.ps1` / `uninstall.ps1` ask for administrator rights themselves (UAC). No password is typed anywhere else.

### Install

1. Download this repo (or `git clone` it).
2. Right-click `windows\install.ps1` → **Run with PowerShell**, accept the UAC prompt. It copies the files to `C:\ProgramData\vpn-app-split`, installs sing-box with `winget` if missing, registers the task and creates a **VPN App Split** shortcut with the icon.
3. Turn your VPN on, open **VPN App Split**, restart the target app.

If sing-box complains about the TUN driver, put [`wintun.dll`](https://www.wintun.net/) next to `sing-box.exe`.

### Customising

Edit `windows\config.json` (before installing, or in `C:\ProgramData\vpn-app-split` afterwards):

| Key | Meaning |
| --- | --- |
| `appPathRegex` | Regex on the full exe path; default matches anything under a `TikTok LIVE Studio` folder |
| `appProcessName` / `appExe` | Used by the window app's restart button |
| `vpnAdapterPattern` | Regex matched against the adapter name/description to recognise the VPN adapter |
| `singBoxPath` | Optional full path to `sing-box.exe` |

### Uninstall

Right-click `windows\uninstall.ps1` → **Run with PowerShell**.

## Known limits

* Only the **IPv4 default route through a `utun` interface** is auto-detected as the VPN. VPNs that do not add a default route will not be detected.
* Connections that were already open when the split started can keep using the VPN until they are closed. Restart the target app (the window has a button for it), and restart other apps if you need them to switch at once.
* Tested only with VPNIFY and TikTok LIVE Studio. Live-stream quality over the VPN, and whether the IPv6 fix fully removes the leak for browsers, were still being verified when this was published.
* Respect the VPN's and the target service's terms of use. This tool only chooses which app uses the tunnel; it does not hide anything.

## Licence

MIT
