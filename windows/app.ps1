# Window app: on/off switch and status (no admin needed).
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$Dir = 'C:\ProgramData\vpn-app-split'; $Flag = "$Dir\on"
$Conf = Get-Content "$Dir\config.json" -Raw | ConvertFrom-Json

$f = New-Object Windows.Forms.Form
$f.Text = 'VPN App Split'; $f.Size = New-Object Drawing.Size(460, 400); $f.StartPosition = 'CenterScreen'
$f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.Font = New-Object Drawing.Font('Segoe UI', 10)
if (Test-Path "$Dir\icon.ico") { $f.Icon = New-Object Drawing.Icon("$Dir\icon.ico") }

function Add-Label($text, $x, $y, $w = 400, $bold = $false) {
  $l = New-Object Windows.Forms.Label; $l.Text = $text; $l.Location = New-Object Drawing.Point($x, $y); $l.Size = New-Object Drawing.Size($w, 24)
  if ($bold) { $l.Font = New-Object Drawing.Font('Segoe UI', 10, [Drawing.FontStyle]::Bold) }; $f.Controls.Add($l); return $l }

$null = Add-Label 'VPN App Split' 20 14 400 $true
$d = Add-Label "Only $($Conf.appProcessName) uses your VPN. The rest of the PC stays normal." 20 40 410; $d.Size = New-Object Drawing.Size(410, 44)
$sw = New-Object Windows.Forms.CheckBox; $sw.Text = 'Split ON'; $sw.Location = New-Object Drawing.Point(20, 90); $sw.Size = New-Object Drawing.Size(200, 28)
$sw.Font = New-Object Drawing.Font('Segoe UI', 11, [Drawing.FontStyle]::Bold); $f.Controls.Add($sw)
$rows = @{}
$y = 135
foreach ($k in 'Service','VPN','App uses VPN','Rest of PC country','App country (VPN)') {
  $null = Add-Label $k 20 $y 220; $rows[$k] = Add-Label '...' 250 $y 180 $true; $y += 30 }
$btn = New-Object Windows.Forms.Button; $btn.Text = "Restart $($Conf.appProcessName)"; $btn.Location = New-Object Drawing.Point(20, 305); $btn.Size = New-Object Drawing.Size(250, 32); $f.Controls.Add($btn)
$ref = New-Object Windows.Forms.Button; $ref.Text = 'Refresh'; $ref.Location = New-Object Drawing.Point(330, 305); $ref.Size = New-Object Drawing.Size(100, 32); $f.Controls.Add($ref)

$script:busy = $false
$sw.Add_Click({ if ($sw.Checked) { New-Item -ItemType File -Force $Flag | Out-Null } else { Remove-Item $Flag -Force -ErrorAction SilentlyContinue } })
$btn.Add_Click({
  Get-Process -Name $Conf.appProcessName -ErrorAction SilentlyContinue | ForEach-Object { $path = $_.Path; $_.CloseMainWindow() | Out-Null; Start-Sleep 3; if (-not $_.HasExited) { $_.Kill() }; $script:lastPath = $path }
  if ($script:lastPath) { Start-Process $script:lastPath } })

function Get-Country($ip) {
  $a = @('-s', '--max-time', '6', 'https://ipinfo.io/country'); if ($ip) { $a = @('-s', '--max-time', '6', '--interface', $ip, 'https://ipinfo.io/country') }
  $o = (& curl.exe @a 2>$null); if ($o) { $o.Trim() } else { '?' } }

function Refresh-Status {
  if ($script:busy) { return }; $script:busy = $true
  try {
    $task = Get-ScheduledTask -TaskName 'VPN App Split' -ErrorAction SilentlyContinue
    $rows['Service'].Text = if ($task) { 'Installed' } else { 'Not installed' }
    $sw.Checked = Test-Path $Flag; $sw.Enabled = [bool]$task
    $st = $null; if (Test-Path "$Dir\state.json") { try { $st = Get-Content "$Dir\state.json" -Raw | ConvertFrom-Json } catch {} }
    $rows['VPN'].Text = if ($st -and $st.vpn) { "Connected ($($st.vpn))" } else { 'Off' }
    $rows['App uses VPN'].Text = if ($st -and $st.active) { 'Yes' } else { 'No' }
    $rows['Rest of PC country'].Text = Get-Country $null
    $vpnIp = $null; if ($st -and $st.vpn) { $vpnIp = (Get-NetIPAddress -InterfaceAlias $st.vpn -AddressFamily IPv4 -ErrorAction SilentlyContinue | Select-Object -First 1).IPAddress }
    $rows['App country (VPN)'].Text = if ($vpnIp) { Get-Country $vpnIp } else { '-' }
  } finally { $script:busy = $false } }

$ref.Add_Click({ Refresh-Status })
$t = New-Object Windows.Forms.Timer; $t.Interval = 5000; $t.Add_Tick({ Refresh-Status }); $t.Start()
$f.Add_Shown({ Refresh-Status })
[void]$f.ShowDialog()
