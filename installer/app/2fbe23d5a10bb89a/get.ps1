# Downloads the whole pack for a launcher, into the Downloads folder.
param([string]$List, [string]$Kind = "zip", [string]$To = "")
$ErrorActionPreference = "Stop"; [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false); $here = Split-Path -Parent $MyInvocation.MyCommand.Path; . (Join-Path $here "lib.ps1")
$f = (Read-List $List).$Kind; if (-not $To) { $To = (New-Object -ComObject Shell.Application).Namespace('shell:Downloads').Self.Path }; $script:said = -1; $size = [long]$f.size
try { $p = Get-File $f $To $f.save { param($n) $mb = [int][Math]::Floor($n / 1MB); if ($mb -ne $script:said) { $script:said = $mb; Write-Host "@$([int][Math]::Floor(99 * $n / $size))"; Write-Host "MB|$mb" } } | Select-Object -Last 1; Write-Host "@100"; Write-Host "File|$p"; exit 0 }
catch { Write-Host $_.Exception.Message; exit 3 }
