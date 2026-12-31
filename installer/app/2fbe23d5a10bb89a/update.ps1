# Updates a Cobblemon League pack to the newest one on the website. It changes only the files in the list, keeps a copy of everything it changes, and never touches your settings, keybinds, shaders, maps or worlds.
# -Find lists the packs on this PC and -Window says how far it is: both are for window.ps1. Without them it's a plain console installer, for a PC where the window can't open.
param([string]$List = "", [string]$Folder = "", [string]$Cache = "", [switch]$Quiet, [switch]$Find, [switch]$Window)
$ErrorActionPreference = "Stop"; $ProgressPreference = "SilentlyContinue"; $here = Split-Path -Parent $MyInvocation.MyCommand.Path; . (Join-Path $here "lib.ps1")
if ($Find -or $Window) { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) }
function Say($t, $c = "Gray") { if (-not $Find) { Write-Host $t -ForegroundColor $c } }
function Step($n) { if ($Window) { Write-Host "@$([int]$n)" } }
function Finish($code) { if (-not $Quiet) { Write-Host ""; Read-Host "Press Enter to close" | Out-Null }; exit $code }
if (-not $List -or -not (Test-Path -LiteralPath $List)) { Say "I can't reach joeyscobblemonleague.com, so I don't know what's new. Check your internet connection and open the installer again." "Red"; Finish 3 }
$u = Read-List $List; if (-not $Cache) { $Cache = Join-Path ([IO.Path]::GetTempPath()) "Cobblemon League Installer" }
function Get-Says($p) {          # what a settings file says, without its line endings, blank lines and comments
    $t = (([IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) -replace "`r", "") -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith("#") }) -join "`n"
    $h = [Security.Cryptography.SHA256]::Create(); -join ($h.ComputeHash([Text.Encoding]::UTF8.GetBytes($t)) | ForEach-Object { $_.ToString("x2") })
}
function Get-Jars($p) { @(Get-ChildItem -LiteralPath (Join-Path $p "mods") -Filter "jcl_core-*.jar" -ErrorAction SilentlyContinue) }
function Test-Pack($p) { (Test-Path -LiteralPath (Join-Path $p "mods")) -and (Get-Jars $p).Count -gt 0 }
function Get-Version($sha) { $v = $u.cores.PSObject.Properties[$sha]; if ($v) { $v.Value } else { "" } }
# What has to change in a pack: the files that aren't the newest ones. A setting the player changed themselves is left alone.
function Get-Need($p) {
    $need = @(); $kept = @()
    foreach ($a in $u.files) {
        $q = Join-Path $p $a.path; $there = Test-Path -LiteralPath $q; if ($there -and (Get-Item -LiteralPath $q).Length -eq [long]$a.size -and (Get-Sha $q) -eq $a.sha256) { continue }
        if ($a.own -and $there -and (@($a.was) -notcontains (Get-Says $q))) { $kept += $a.path } else { $need += $a }
    }
    @{ need = $need; kept = $kept; gone = @($u.remove | Where-Object { Test-Path -LiteralPath (Join-Path $p $_) }) }
}
# new: nothing to do. old: can be updated. other: not a version this list knows
function Get-State($p) {
    try { $h = @(Get-Jars $p | ForEach-Object { Get-Sha $_.FullName }) } catch { return "old|" }                         # Minecraft is open and holds it: Update says so
    $v = @($h | ForEach-Object { Get-Version $_ } | Where-Object { $_ })[0]; if (-not $v) { return "other|" }; if ($v -ne $u.version) { return "old|$v" }
    try { $n = Get-Need $p; if ($n.need.Count -eq 0 -and $n.gone.Count -eq 0 -and $h.Count -eq 1) { "new|$v" } else { "old|$v" } } catch { "old|$v" }
}
function Pick-Folder {
    Add-Type -AssemblyName System.Windows.Forms; $d = New-Object System.Windows.Forms.FolderBrowserDialog; $d.Description = "Pick the Cobblemon League folder (the one with 'mods' in it)"
    if ($d.ShowDialog() -ne "OK" -or -not (Test-Pack $d.SelectedPath)) { Say "That folder doesn't have the Cobblemon League pack in it. Nothing was changed." "Red"; Finish 3 }; $d.SelectedPath
}
# Where the launchers keep their packs. Their own files are only read: Prism's folder can be moved, and CurseForge has a list of its packs.
function Get-Packs {
    $roots = @(); foreach ($r in "$env:USERPROFILE\curseforge\minecraft\Instances", "$env:USERPROFILE\Documents\curseforge\minecraft\Instances") { $roots += , @("CurseForge", $r) }
    foreach ($r in "$env:APPDATA\ModrinthApp\profiles", "$env:APPDATA\com.modrinth.theseus\profiles") { $roots += , @("Modrinth App", $r) }
    $pd = "$env:APPDATA\PrismLauncher"; $pi = "instances"; try { $l = @(Get-Content -LiteralPath "$pd\prismlauncher.cfg" -Encoding UTF8 -ErrorAction Stop | Where-Object { $_ -match '^InstanceDir=(.+)$' })[0]; if ($l -match '^InstanceDir=(.+)$') { $pi = $Matches[1].Trim().Trim('"') -replace '/', '\' } } catch { }
    $roots += , @("Prism Launcher", $(if ([IO.Path]::IsPathRooted($pi)) { $pi } else { Join-Path $pd $pi })); $roots += , @("ATLauncher", "$env:APPDATA\ATLauncher\instances"); $roots += , @("GDLauncher", "$env:APPDATA\gdlauncher_carbon\data\instances")
    $out = @(); $seen = @{}
    function Add-One($who, $p) { $k = $p.TrimEnd('\').ToLower(); if (-not $seen[$k] -and (Test-Pack $p)) { $seen[$k] = 1; , @($who, $p.TrimEnd('\')) } }
    foreach ($r in $roots) { if (Test-Path -LiteralPath $r[1]) { foreach ($d in Get-ChildItem -LiteralPath $r[1] -Directory -ErrorAction SilentlyContinue) { foreach ($s in "", "minecraft", ".minecraft", "instance") { $p = if ($s) { Join-Path $d.FullName $s } else { $d.FullName }; $o = Add-One $r[0] $p; if ($o) { $out += , $o } } } } }
    try { foreach ($m in [regex]::Matches([IO.File]::ReadAllText("$env:APPDATA\CurseForge\agent\GameInstances\MinecraftGameInstance.json"), '"installPath"\s*:\s*"((?:[^"\\]|\\.)*)"')) { $o = Add-One "CurseForge" ([regex]::Unescape($m.Groups[1].Value)); if ($o) { $out += , $o } } } catch { }
    , $out
}

if ($Find) { if ($Folder) { if (Test-Pack $Folder) { Write-Host "$(Get-State $Folder)|Your folder|$Folder" } } else { $found = Get-Packs; foreach ($o in $found) { Write-Host "$(Get-State $o[1])|$($o[0])|$($o[1])" } }; exit 0 }
Say ""; Say "  Cobblemon League $($u.version) installer" "Cyan"; Say "  Your settings, keybinds, shaders, maps and worlds stay as they are."; Say ""
if ($Folder) { if (Test-Pack $Folder) { $pack = $Folder } else { Say "There's no Cobblemon League pack in $Folder." "Red"; Finish 3 } }
else {
    $found = Get-Packs
    if ($found.Count -eq 0) { Say "I couldn't find the pack on this PC. Pick its folder: the one that has a 'mods' folder in it." "Yellow"; Say "Don't have it yet? Get it at joeyscobblemonleague.com."; $pack = Pick-Folder }
    else {
        for ($i = 0; $i -lt $found.Count; $i++) { Say "  $($i + 1). $($found[$i][0]): $($found[$i][1])" }; $n = 0; $a = Read-Host "Type the number of the one to update, or F for another folder"
        if ($a -match '^\s*[fF]') { $pack = Pick-Folder } elseif ([int]::TryParse($a, [ref]$n) -and $n -ge 1 -and $n -le $found.Count) { $pack = $found[$n - 1][1] } else { Say "Nothing was changed." "Red"; Finish 3 }
    }
}
Say "Pack: $pack"
if ((Get-State $pack) -like "other*") { Say "I don't know this version of the pack, so I can't update it." "Red"; Say "Install the new one next to it instead. Nothing was changed."; Finish 3 }
foreach ($j in Get-ChildItem -LiteralPath (Join-Path $pack "mods") -Filter "jcl_core-*.jar") { try { $f = [IO.File]::Open($j.FullName, "Open", "ReadWrite", "None"); $f.Close() } catch { Say "Minecraft is still open. Close the game and start this again. Nothing was changed." "Red"; Finish 3 } }

$back = Join-Path $pack "JCL backup before $($u.version)"; $k = 2; while (Test-Path -LiteralPath $back) { $back = Join-Path $pack "JCL backup before $($u.version) ($k)"; $k++ }
$undo = New-Object System.Collections.ArrayList; $did = 0
function Save-Old($rel) { $p = Join-Path $pack $rel; if (Test-Path -LiteralPath $p) { $b = Join-Path $back $rel; New-Item -ItemType Directory -Force -Path (Split-Path -Parent $b) | Out-Null; Move-Item -LiteralPath $p -Destination $b -Force; [void]$undo.Add(@($rel, $true)) } else { [void]$undo.Add(@($rel, $false)) } }
try {
    # everything new is fetched and checked before anything is touched
    Step 2; $n = Get-Need $pack; $kept = $n.kept; $new = @{}; $total = [double]1; foreach ($a in $n.need) { $total += [long]$a.size }; $before = [double]0; $script:last = -1
    foreach ($a in $n.need) {
        $leaf = Split-Path -Leaf $a.path; Say "Downloading $leaf..."; $tell = { param($b) $q = [int](5 + 80 * ($before + $b) / $total); if ($q -ne $script:last) { $script:last = $q; Step $q; if ($Window) { Write-Host "Got|$([Math]::Floor(($before + $b) / 1MB))|$([Math]::Ceiling($total / 1MB))" } } }
        $new[$a.path] = Get-File $a $Cache "$($a.sha256.Substring(0, 12))-$leaf" $tell | Select-Object -Last 1; $before += [long]$a.size
    }
    Step 87
    foreach ($r in $u.remove) { if (Test-Path -LiteralPath (Join-Path $pack $r)) { Save-Old $r; $did++; Say "Removed $(Split-Path -Leaf $r)" } }
    foreach ($j in Get-ChildItem -LiteralPath (Join-Path $pack "mods") -Filter "jcl_core-*.jar") { $rel = "mods/" + $j.Name; if ($new.ContainsKey($u.core)) { if ($rel -ne $u.core) { Save-Old $rel } } }
    $i = 0; foreach ($p in $new.Keys) { Step (89 + 10 * $i / $new.Count); $i++; Save-Old $p; $to = Join-Path $pack $p; New-Item -ItemType Directory -Force -Path (Split-Path -Parent $to) | Out-Null; Copy-Item -LiteralPath $new[$p] -Destination $to -Force; $did++; Say "Updated $(Split-Path -Leaf $p)" }
} catch {
    Say ""; Say "Something went wrong: $($_.Exception.Message)" "Red"; $stuck = @()
    for ($i = $undo.Count - 1; $i -ge 0; $i--) { $rel = $undo[$i][0]; try { $p = Join-Path $pack $rel; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force }; if ($undo[$i][1]) { Move-Item -LiteralPath (Join-Path $back $rel) -Destination $p -Force } } catch { $stuck += $rel } }
    if ($stuck.Count -gt 0) { Say "I couldn't put these back, because another program is using them: $($stuck -join ', ')" "Red"; Say "Your old files are safe in: $back"; Say "Restart the PC, then copy what's in there back into the pack's folder."; Finish 3 }
    if (Test-Path -LiteralPath $back) { Remove-Item -LiteralPath $back -Recurse -Force }; Say "Everything is back the way it was." "Yellow"; Finish 3
}
if (Test-Path -LiteralPath $Cache) { Remove-Item -LiteralPath $Cache -Recurse -Force -ErrorAction SilentlyContinue }          # all of it is in the pack now
Step 100; Say ""; if ($did -eq 0) { Say "You already have $($u.version). There was nothing to do." "Green" } else { Say "Done! You're on $($u.version). Start the pack like you always do." "Green"; Say "The old files are in '$(Split-Path -Leaf $back)', in the pack's folder. You can delete it once everything works." }
if ($kept.Count -gt 0) { Say "Left alone, because these settings are your own now: $($kept -join ', ')" }
Finish 0
