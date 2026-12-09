#!/bin/zsh
# Root background service. When VPNIFY is connected and the switch file exists, only TikTok LIVE Studio uses the VPNIFY tunnel.
SB=/opt/homebrew/bin/sing-box; CFG=/opt/homebrew/etc/tiktok-vpnify-split.json; FLAG=/Users/Shared/tiktok-vpn-split.on
LOG=/tmp/tiktok-vpnify-split.log; CUR=""
stop() { pkill -f "sing-box run -c $CFG" 2>/dev/null; CUR=""; }
start() {
  local VPN="$1" LAN="$2"
  cat > "$CFG" <<JSON
{
  "log": {"level": "warn", "output": "$LOG"},
  "inbounds": [{"type": "tun", "tag": "tun-in", "address": ["172.19.0.1/30", "fdfe:dcba:9876::1/126"], "mtu": 1400, "auto_route": true, "strict_route": false, "stack": "system"}],
  "outbounds": [{"type": "direct", "tag": "direct", "bind_interface": "$LAN"}, {"type": "direct", "tag": "vpn", "bind_interface": "$VPN"}],
  "route": {"default_interface": "$LAN",
    "rules": [{"process_path_regex": [".*/TikTok LIVE Studio\\\\.app/.*"], "action": "route", "outbound": "vpn"}],
    "final": "direct"}
}
JSON
  "$SB" run -c "$CFG" >/tmp/tiktok-vpnify-split.out 2>&1 </dev/null &
  CUR="$VPN $LAN"
}
while true; do
  if [ -e "$FLAG" ] && /usr/sbin/scutil --nc list | grep -q "vpnify.*" && /usr/sbin/scutil --nc list | grep "com.free.vpn.hotspot.secure.vpnify" | grep -q "(Connected)"; then
    R=$(/usr/sbin/netstat -rn -f inet)
    VPN=$(echo "$R" | awk '$1=="default" && $2 ~ /^link#/ && $4 ~ /^utun/ && $4 != "utun_none" {print $4; exit}')
    LAN=$(echo "$R" | awk '$1=="default" && $2 !~ /^link#/ {print $4; exit}')
    if [ -n "$VPN" ] && [ -n "$LAN" ]; then
      if [ "$CUR" != "$VPN $LAN" ] || ! pgrep -f "sing-box run -c $CFG" >/dev/null; then stop; sleep 1; start "$VPN" "$LAN"; fi
    fi
  else
    [ -n "$CUR" ] && stop
  fi
  sleep 2
done
