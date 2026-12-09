# vpn-app-split

A small macOS tool that lets **one app use your VPN while the rest of the Mac stays on the normal connection**, even when the VPN app has no per-app mode of its own. The shipped setup sends only **TikTok LIVE Studio** through **VPNIFY**; both are one-line settings (see *Customising*).

<p align="center"><img src="app/icon1024.png" width="160" alt="icon"></p>

## How it works

1. A root LaunchDaemon watches for the VPN to be `Connected` (via `scutil --nc list`).
2. When it is, it starts [sing-box](https://github.com/SagerNet/sing-box) with a TUN inbound and two outbounds, both plain `direct` but **bound to a specific interface**:
   * `vpn` bound to the VPN's `utun` interface
   * `direct` bound to your normal interface (e.g. `en0`)
3. One routing rule, `process_path_regex`, sends the chosen app (and all its helper processes) to `vpn`; everything else goes to `direct`.
4. The tunnel also gets an IPv6 address, otherwise IPv6 traffic would bypass sing-box and leave through the VPN.
5. When the VPN disconnects, or the switch is turned off, sing-box is stopped and the Mac is back to normal.

A SwiftUI window app (`TikTok VPN Split.app`) is the on/off switch and status panel. It needs no password: it only creates or removes `/Users/Shared/tiktok-vpn-split.on`.

## Requirements

* Apple silicon Mac, macOS 14+
* [Homebrew](https://brew.sh) and `brew install sing-box`
* Xcode command line tools (`xcode-select --install`) to build the app
* A VPN that exposes a normal `utun` interface (tested with VPNIFY)

## Install

```bash
brew install sing-box
git clone https://github.com/mubashirhussainkhadim/vpn-app-split.git
cd vpn-app-split

# 1. build the app and put it in /Applications
./app/build.sh && cp -R "app/TikTok VPN Split.app" /Applications/

# 2. install the background service (asks for your password once, in the terminal)
sudo cp service/tiktok-vpn-split-daemon.sh service/com.mubashir.tiktokvpnsplit.plist \
        service/tiktok-vpn-split-install.sh service/tiktok-vpn-split-uninstall.sh /opt/homebrew/etc/
sudo chmod 755 /opt/homebrew/etc/tiktok-vpn-split-*.sh
sudo /opt/homebrew/etc/tiktok-vpn-split-install.sh
```

The files are copied to `/opt/homebrew/etc` because a root process started by launchd cannot read `~/Documents` and similar protected folders.

Then turn your VPN on, open **TikTok VPN Split**, and restart the target app.

## Uninstall

```bash
sudo /opt/homebrew/etc/tiktok-vpn-split-uninstall.sh
```

## Customising

Edit `service/tiktok-vpn-split-daemon.sh` before installing:

| What | Where |
| --- | --- |
| App to send through the VPN | `process_path_regex` in the generated config, default `.*/TikTok LIVE Studio\.app/.*` |
| VPN to watch | the bundle id `com.free.vpn.hotspot.secure.vpnify` in the `scutil --nc list` check |

Find your VPN's id with `scutil --nc list`. The same strings appear in `app/main.swift` (status panel).

## Known limits

* Only the **IPv4 default route through a `utun` interface** is auto-detected as the VPN. VPNs that do not add a default route will not be detected.
* Connections that were already open when the split started can keep using the VPN until they are closed. Restart the target app (the window has a button for it), and restart other apps if you need them to switch at once.
* Tested only with VPNIFY and TikTok LIVE Studio. Live-stream quality over the VPN, and whether the IPv6 fix fully removes the leak for browsers, were still being verified when this was published.
* Respect the VPN's and the target service's terms of use. This tool only chooses which app uses the tunnel; it does not hide anything.

## Licence

MIT
