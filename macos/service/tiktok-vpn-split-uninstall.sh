#!/bin/zsh
launchctl bootout system/com.mubashir.tiktokvpnsplit 2>/dev/null; pkill -f "sing-box run -c" 2>/dev/null
rm -f /Library/LaunchDaemons/com.mubashir.tiktokvpnsplit.plist /Users/Shared/tiktok-vpn-split.on
echo "Hata diya. Sab pehle jaisa."
