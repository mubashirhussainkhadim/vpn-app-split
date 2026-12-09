# Runs as SYSTEM (Scheduled Task, at startup). When a VPN adapter holds the default route and the switch file exists,
# starts sing-box so that only the chosen app uses the VPN; everything else keeps the normal connection.
$ErrorActionPreference = 'Continue'
$Dir   = 'C:\ProgramData\vpn-app-split'
$Flag  = Join-Path $Dir 'on'
$Conf  = Get-Content (Join-Path $Dir 'config.json') -Raw | ConvertFrom-Json
$Cfg   = Join-Path $Dir 'sing-box.json'
$Log   = Join-Path $Dir 'sing-box.log'
$State = Join-Path $Dir 'state.json'     # read by the window app
$SB = if ($Conf.singBoxPath) { $Conf.singBoxPath } else { (Get-Command sing-box.exe -ErrorAction SilentlyContinue).Source }
if (-not $SB) { $SB = "$env:ProgramFiles\sing-box\sing-box.exe" }
$TunName = 'vpn-app-split'
$script:Cur = ''; $script:Proc = $null

function Stop-Split { if ($script:Proc -and -not $script:Proc.HasExited) { $script:Proc.Kill() }
  Get-Process sing-box -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $SB } | Stop-Process -Force -ErrorAction SilentlyContinue
  $script:Proc = $null; $script:Cur = '' }

function Get-Routes {
  # Returns @{ Vpn = alias; Lan = alias } or $null
  $routes = Get-NetRoute -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object { $_.DestinationPrefix -in '0.0.0.0/0','0.0.0.0/1','128.0.0.0/1' -and $_.InterfaceAlias -ne $TunName } |
    ForEach-Object { $a = Get-NetAdapter -InterfaceIndex $_.InterfaceIndex -ErrorAction SilentlyContinue
      [pscustomobject]@{ Alias=$_.InterfaceAlias; Desc=$a.InterfaceDescription; Up=($a.Status -eq 'Up'); Hop=$_.NextHop; Metric=$_.RouteMetric + (Get-NetIPInterface -InterfaceIndex $_.InterfaceIndex -AddressFamily IPv4).InterfaceMetric; Pfx=$_.DestinationPrefix } }
  $vpn = $routes | Where-Object { $_.Up -and ($_.Alias -match $Conf.vpnAdapterPattern -or $_.Desc -match $Conf.vpnAdapterPattern) } | Sort-Object Metric | Select-Object -First 1
  $lan = $routes | Where-Object { $_.Up -and $_.Pfx -eq '0.0.0.0/0' -and $_.Hop -ne '0.0.0.0' -and $_.Alias -ne $vpn.Alias -and $_.Alias -notmatch $Conf.vpnAdapterPattern -and $_.Desc -notmatch $Conf.vpnAdapterPattern } | Sort-Object Metric | Select-Object -First 1
  if ($vpn -and $lan) { return @{ Vpn=$vpn.Alias; Lan=$lan.Alias } }
  return $null
}

function Start-Split($vpn, $lan) {
  $cfg = [ordered]@{
    log = @{ level='warn'; output=$Log }
    inbounds = @(@{ type='tun'; tag='tun-in'; interface_name=$TunName; address=@('172.19.0.1/30','fdfe:dcba:9876::1/126'); mtu=1400; auto_route=$true; strict_route=$false; stack='system' })
    outbounds = @(@{ type='direct'; tag='direct'; bind_interface=$lan }, @{ type='direct'; tag='vpn'; bind_interface=$vpn })
    route = @{ default_interface=$lan; rules=@(@{ process_path_regex=@($Conf.appPathRegex); action='route'; outbound='vpn' }); final='direct' }
  }
  $cfg | ConvertTo-Json -Depth 8 | Set-Content -Path $Cfg -Encoding ascii
  $script:Proc = Start-Process -FilePath $SB -ArgumentList @('run','-c',"`"$Cfg`"") -WindowStyle Hidden -PassThru
  $script:Cur = "$vpn|$lan"
}

while ($true) {
  $r = if (Test-Path $Flag) { Get-Routes } else { $null }
  if ($r) {
    $key = "$($r.Vpn)|$($r.Lan)"
    $alive = $script:Proc -and -not $script:Proc.HasExited
    if ($script:Cur -ne $key -or -not $alive) { Stop-Split; Start-Sleep 1; Start-Split $r.Vpn $r.Lan }
  } elseif ($script:Cur) { Stop-Split }
  $active = [bool]($script:Proc -and -not $script:Proc.HasExited)
  @{ vpn = if ($r) { $r.Vpn } else { $null }; lan = if ($r) { $r.Lan } else { $null }; active = $active; time = (Get-Date).ToString('s') } |
    ConvertTo-Json | Set-Content -Path $State -Encoding ascii
  Start-Sleep 2
}
