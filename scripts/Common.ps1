Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'

function Get-WorkPackageCache {
    Join-Path $env:USERPROFILE 'AppData\Local\Packages\OpenAI.Codex_2p2nqsd0c76g0\LocalCache'
}
function Get-WorkRoot {
    $path = Get-WorkPackageCache
    $item = Get-Item -LiteralPath $path -Force
    Assert-WorkDirectory $item.Parent.FullName
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        if ($item.LinkType -ne 'Junction' -or !$TrustedCacheTarget) { throw 'REDIRECT' }
        $dest = [string](@($item.Target)[0])
        if ($dest -notmatch '^[A-Za-z]:\\' -or $dest -ne $TrustedCacheTarget -or (Split-Path $dest -Leaf) -ne 'LocalCache') { throw 'REDIRECT' }
        Assert-WorkDirectory $dest
        return $dest
    }
    if ($TrustedCacheTarget) { throw 'REDIRECT' }
    return $path
}
function Test-WorkRunning {
    # Enumerate instead of treating a failed process query as an empty list.
    $processes = @(Get-Process -ErrorAction Stop)
    $apps = @($processes | Where-Object { $_.ProcessName -in @('ChatGPT','Codex') })
    if ($apps.Count) { return $true }
    if (!($processes | Where-Object { $_.ProcessName -eq 'explorer' -and $_.SessionId -eq [Diagnostics.Process]::GetCurrentProcess().SessionId })) { return 'Unknown' }
    return $false
}
function Assert-WorkDirectory([string]$Path) {
    $item = Get-Item -LiteralPath $Path -Force
    if (!$item.PSIsContainer) { throw 'LAYOUT' }
    while ($null -ne $item) {
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'REDIRECT' }
        $item = $item.Parent
    }
}
function Get-WorkLayout {
    $root = Get-WorkRoot
    $dir = Join-Path $root 'Roaming\Codex\web\Codex'
    $logs = Join-Path $root 'Local\Codex\Logs'
    Assert-WorkDirectory $dir
    Assert-WorkDirectory $logs
    [pscustomobject]@{Dir=$dir; Logs=$logs; Name='.codex-tpp-local-executor-installation-id'}
}
function Get-WorkEntry($Layout) {
    $entry = @(Get-ChildItem -LiteralPath $Layout.Dir -Force | Where-Object Name -eq $Layout.Name)
    if (!$entry.Count) { return 'Missing' }
    $f = $entry[0]
    if ($entry.Count -ne 1 -or $f.PSIsContainer -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $f.Length -gt 128) { return 'Unexpected' }
    $value = [IO.File]::ReadAllText($f.FullName).Trim()
    if ($value -match '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$') { return 'UUID' }
    return 'Unexpected'
}
function Get-WorkReport {
    $layout = Get-WorkLayout
    $state = Get-WorkEntry $layout
    $created = $null
    if ($state -eq 'UUID') { $created = [IO.File]::GetCreationTimeUtc((Join-Path $layout.Dir $layout.Name)) }
    $count = 0; $hits = 0; $after = 0; $latest = $null; $cut = [DateTime]::UtcNow.AddDays(-7)
    $today = [DateTime]::UtcNow.Date
    foreach ($offset in 0..8) {
        $day = $today.AddDays(-$offset)
        $folder = Join-Path $layout.Logs ($day.ToString('yyyy\\MM\\dd',[Globalization.CultureInfo]::InvariantCulture))
        if (!(Test-Path -LiteralPath $folder)) { continue }
        Assert-WorkDirectory $folder
        foreach ($file in (Get-ChildItem -LiteralPath $folder -Force -File -Filter 'codex-desktop*.log')) {
            if ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'REDIRECT' }
            $count++
            $handle = [IO.File]::Open($file.FullName,'Open','Read','ReadWrite, Delete')
            try {
              $reader = [IO.StreamReader]::new($handle)
              try {
               while ($null -ne ($line = $reader.ReadLine())) {
                if (!$line.Contains($layout.Name) -or !$line.Contains('Failed to persist local Work executor installation id') -or $line -notmatch '\bEXDEV\b') { continue }
                if ($line -notmatch '^(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d{1,7})?Z)\s') { throw 'TIMESTAMP' }
                $time = [DateTimeOffset]::Parse($Matches[1],[Globalization.CultureInfo]::InvariantCulture).UtcDateTime
                if ($time -lt $cut -or $time -gt [DateTime]::UtcNow) { continue }
                $hits++
                if ($created -and $time -ge $created) { $after++ }
                if (!$latest -or $time -gt $latest) { $latest = $time }
               }
              } finally { $reader.Dispose() }
            } finally { $handle.Dispose() }
        }
    }
    [pscustomobject]@{
        Identity=$state; CreatedUtc=$created; LogsRead=$count; MatchingLines7d=$hits
        LatestMatchUtc=$latest; MatchesSinceCreationInWindow=$(if ($created) { $after } else { $null })
        ClientVisible=(Test-WorkRunning)
    }
}
function New-WorkIdentity([string]$Target) {
    $bytes = [Text.Encoding]::ASCII.GetBytes([guid]::NewGuid().ToString('D') + [char]10)
    $stream = [IO.File]::Open($Target,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
    try { $stream.Write($bytes,0,$bytes.Length); $stream.Flush($true) }
    finally { $stream.Dispose() }
}
function Invoke-WorkRepair {
    [CmdletBinding(SupportsShouldProcess=$true,ConfirmImpact='High')]
    param()
    $report = Get-WorkReport
    if ($report.Identity -eq 'UUID') { return 'AlreadyPresent' }
    if ($report.Identity -ne 'Missing') { return 'UnexpectedEntry' }
    if (!$report.MatchingLines7d) { return 'NoEvidence' }
    if ('Unknown' -eq $report.ClientVisible) { return 'UnknownSession' }
    if ($report.ClientVisible) { return 'CloseClient' }
    if (!$PSCmdlet.ShouldProcess('Current Windows profile / ChatGPT Work','Create one new installation identity')) { return 'NoChange' }
    $layout = Get-WorkLayout
    if ((Get-WorkEntry $layout) -ne 'Missing') { return 'EntryChanged' }
    if (Test-WorkRunning) { return 'CloseClient' }
    New-WorkIdentity (Join-Path $layout.Dir $layout.Name)
    if ((Get-WorkEntry $layout) -ne 'UUID') { throw 'VERIFY' }
    return 'Created'
}

