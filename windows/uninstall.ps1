if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""; exit
}
Stop-ScheduledTask -TaskName 'VPN App Split' -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName 'VPN App Split' -Confirm:$false -ErrorAction SilentlyContinue
Get-Process sing-box -ErrorAction SilentlyContinue | Stop-Process -Force
Remove-Item 'C:\ProgramData\vpn-app-split' -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item "$([Environment]::GetFolderPath('CommonDesktopDirectory'))\VPN App Split.lnk","$([Environment]::GetFolderPath('CommonPrograms'))\VPN App Split.lnk" -ErrorAction SilentlyContinue
Write-Host 'Removed. Everything is back to normal.'; Read-Host 'Press Enter to close'
