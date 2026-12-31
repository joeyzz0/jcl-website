# What update.ps1 and get.ps1 share: reading the list of the newest pack, and downloads that go on where they stopped.
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
function Read-List($p) { (Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json).pack }
function Get-Sha($p, $kind = "SHA256") { (Get-FileHash -LiteralPath $p -Algorithm $kind).Hash.ToLower() }
$known = '^https://(github\.com/joeyzz0/jcl-website/releases/download/|cdn\.modrinth\.com/|edge\.forgecdn\.net/|mediafilez\.forgecdn\.net/)'
# Brings one file, checks it, and returns where it is. $tell gets the bytes so far. A problem comes out as a sentence for the player.
function Get-File($f, $folder, $name, $tell) {
    if ($f.url -notmatch $known) { throw "An address in the update isn't one I know." }; New-Item -ItemType Directory -Force -Path $folder | Out-Null; $file = Join-Path $folder $name; $part = "$file.part"; $size = [long]$f.size
    if ((Test-Path -LiteralPath $file) -and (Get-Item -LiteralPath $file).Length -eq $size -and (Get-Sha $file) -eq $f.sha256) { & $tell $size; return $file }
    if ((Test-Path -LiteralPath $part) -and (Get-Item -LiteralPath $part).Length -gt $size) { Remove-Item -LiteralPath $part -Force }
    $free = $null; try { $free = (New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($folder))).AvailableFreeSpace } catch { }; if ($null -ne $free -and $free -lt $size + 200MB) { throw "There isn't enough room on this drive. The download needs $([Math]::Ceiling(($size + 200MB) / 1MB)) MB." }
    $tries = 0; $buf = New-Object byte[] 262144
    while ($true) {
        $have = if (Test-Path -LiteralPath $part) { (Get-Item -LiteralPath $part).Length } else { [long]0 }; if ($have -ge $size) { break }; $r = $null; $o = $null; $why = ""
        try {
            $q = [Net.HttpWebRequest]::Create($f.url); $q.UserAgent = "Cobblemon-League-Installer"; $q.Timeout = 30000; $q.ReadWriteTimeout = 30000; if ($have -gt 0) { $q.AddRange($have) }
            $r = $q.GetResponse(); if ($have -gt 0 -and [int]$r.StatusCode -ne 206) { $have = [long]0 }; $in = $r.GetResponseStream(); $mode = if ($have -gt 0) { "Append" } else { "Create" }; $o = [IO.File]::Open($part, $mode, "Write", "Read")
            while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) { $o.Write($buf, 0, $n); $have += $n; $tries = 0; if ($have -gt $size) { $why = "The file on the website is a different one. Close the installer and open it again."; break }; & $tell $have }
            if (-not $why -and $have -lt $size) { throw "cut off" }                       # closed early without an error: without this it would ask again forever
        } catch {
            $x = $_.Exception; while ($x.InnerException) { $x = $x.InnerException }; $code = if ($x -is [Net.WebException] -and $x.Response) { [int]$x.Response.StatusCode } else { 0 }
            if ($code -eq 404) { $why = "$name isn't on the website yet. Try again later, or ask on our Discord." } elseif ($x -is [IO.IOException] -and $x.HResult -eq -2147024784) { $why = "The drive is full." }
            else { $tries++; if ($tries -ge 5) { $why = "The download keeps stopping. Check your internet connection and try again. It goes on where it stopped." } else { Write-Host "Wait|The connection dropped. Trying again..." } }
        } finally { if ($o) { $o.Close() }; if ($r) { $r.Close() } }
        if ($why) { throw $why }; if ($tries -gt 0) { Start-Sleep -Seconds (2 * $tries) }
    }
    Write-Host "Wait|Checking $name..."; if ((Get-Sha $part) -ne $f.sha256) { Remove-Item -LiteralPath $part -Force; throw "The download came out damaged, so I threw it away. Try again." }
    Move-Item -LiteralPath $part -Destination $file -Force; $file
}
