#!/bin/zsh
# Run once with sudo.
set -e
pkill -f "sing-box run -c" 2>/dev/null || true
install -m 755 /opt/homebrew/etc/tiktok-vpn-split-daemon.sh /opt/homebrew/etc/tiktok-vpn-split-daemon.sh 2>/dev/null || true
install -o root -g wheel -m 644 /opt/homebrew/etc/com.mubashir.tiktokvpnsplit.plist /Library/LaunchDaemons/com.mubashir.tiktokvpnsplit.plist
touch /Users/Shared/tiktok-vpn-split.on; chmod 666 /Users/Shared/tiktok-vpn-split.on
launchctl bootout system/com.mubashir.tiktokvpnsplit 2>/dev/null || true
launchctl bootstrap system /Library/LaunchDaemons/com.mubashir.tiktokvpnsplit.plist
echo "Install ho gaya. VPNIFY on karte hi TikTok LIVE Studio alag VPN se chalega."
