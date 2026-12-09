# Right-click -> "Run with PowerShell" (it asks for administrator rights itself).
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""; exit
}
$ErrorActionPreference = 'Stop'
$Src = Split-Path -Parent $PSCommandPath
$Dst = 'C:\ProgramData\vpn-app-split'
New-Item -ItemType Directory -Force $Dst | Out-Null
Copy-Item "$Src\daemon.ps1","$Src\app.ps1","$Src\config.json","$Src\assets\icon.ico" $Dst -Force
# everyone may flip the switch (create/delete the 'on' file) but only admins can change the scripts
icacls $Dst /grant "*S-1-5-32-545:(OI)(CI)M" /T | Out-Null
icacls "$Dst\daemon.ps1" /inheritance:r /grant "*S-1-5-18:(F)" "*S-1-5-32-544:(F)" "*S-1-5-32-545:(RX)" | Out-Null
icacls "$Dst\config.json" /inheritance:r /grant "*S-1-5-18:(F)" "*S-1-5-32-544:(F)" "*S-1-5-32-545:(RX)" | Out-Null

if (-not (Get-Command sing-box.exe -ErrorAction SilentlyContinue) -and -not (Test-Path "$env:ProgramFiles\sing-box\sing-box.exe")) {
  Write-Host 'Installing sing-box with winget...'
  winget install --id SagerNet.sing-box -e --accept-package-agreements --accept-source-agreements
}

$act = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Dst\daemon.ps1`""
$trg = New-ScheduledTaskTrigger -AtStartup
$set = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -RestartCount 99 -RestartInterval (New-TimeSpan -Minutes 1) -ExecutionTimeLimit ([TimeSpan]::Zero)
Register-ScheduledTask -TaskName 'VPN App Split' -Action $act -Trigger $trg -Settings $set -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
New-Item -ItemType File -Force "$Dst\on" | Out-Null
Start-ScheduledTask -TaskName 'VPN App Split'

# shortcut with icon for the window app
$ws = New-Object -ComObject WScript.Shell
foreach ($p in @("$([Environment]::GetFolderPath('CommonDesktopDirectory'))\VPN App Split.lnk", "$([Environment]::GetFolderPath('CommonPrograms'))\VPN App Split.lnk")) {
  $s = $ws.CreateShortcut($p); $s.TargetPath = 'powershell.exe'
  $s.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Dst\app.ps1`""; $s.IconLocation = "$Dst\icon.ico"; $s.Save()
}
Write-Host 'Done. Turn your VPN on, open "VPN App Split" and restart the target app.'
Read-Host 'Press Enter to close'
