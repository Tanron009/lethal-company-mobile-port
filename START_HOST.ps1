param([switch]$SkipDns)
# Hosts Lethal Company (your normal Steam copy) for your partner on the Android port.
# 1) refreshes your DuckDNS address  2) puts the tiny LAN-host helper into BepInEx for this run only
# 3) launches the game in host mode  4) removes the helper again when the game closes (normal Steam play is untouched).
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$cfg = @{}; Get-Content (Join-Path $root 'connect.txt') | ForEach-Object { if ($_ -match '^\s*(\w+)\s*=\s*(.*)$') { $cfg[$matches[1]] = $matches[2].Trim() } }
$dd = @{};  Get-Content (Join-Path $root 'duckdns.txt') | ForEach-Object { if ($_ -match '^\s*(\w+)\s*=\s*(.*)$') { $dd[$matches[1]] = $matches[2].Trim() } }
if (-not $SkipDns -and $dd.domain -and $dd.token) {
  try { $r = Invoke-RestMethod "https://www.duckdns.org/update?domains=$($dd.domain)&token=$($dd.token)&ip="; Write-Host "DuckDNS update for $($dd.domain).duckdns.org: $r" } catch { Write-Host "DuckDNS update failed: $_" }
}
$code = if ($cfg.code) { $cfg.code } else { '4242' }
$gameDir = 'C:\Program Files (x86)\Steam\steamapps\common\Lethal Company'
$gameExe = Join-Path $gameDir 'Lethal Company.exe'
$dll = Join-Path $root 'plugin\out\LCPortHost.dll'
if ((Test-Path $gameExe) -and (Test-Path $dll)) {
  if (Get-Process -Name 'Lethal Company' -ErrorAction SilentlyContinue) { Write-Host "Lethal Company is already running - close it first, then run this again."; Read-Host "Press Enter"; exit }
  $plug = Join-Path $gameDir 'BepInEx\plugins\LCPortHost'
  New-Item -ItemType Directory -Force $plug | Out-Null
  Copy-Item $dll (Join-Path $plug 'LCPortHost.dll') -Force
  Write-Host "Starting your Steam copy as host (join code $code) ..."
  Start-Process -FilePath $gameExe -WorkingDirectory $gameDir -ArgumentList @('-lcporthost','-lccode',$code) -Wait
  Remove-Item $plug -Recurse -Force -ErrorAction SilentlyContinue
  Write-Host "Game closed. Done."
} else { Write-Host "Lethal Company (Steam) or the helper plugin was not found." }
