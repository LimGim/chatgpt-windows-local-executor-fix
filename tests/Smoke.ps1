#Requires -Version 5.1
[CmdletBinding()]param()
$ErrorActionPreference = 'Stop'
$base = Join-Path $PSScriptRoot ('work-fixture-' + [guid]::NewGuid().ToString('N'))
$null = [IO.Directory]::CreateDirectory($base)
try {
    $scripts = Join-Path (Split-Path $PSScriptRoot) 'scripts'
    . (Join-Path $scripts 'Common.ps1')
    $TrustedCacheTarget = ''
    $mockRunning = $false
    function Get-WorkPackageCache { return $base }
    function Test-WorkRunning { return $mockRunning }
    function Assert-Case($Actual,$Expected,$Case) {
        if ($Actual -ne $Expected) { throw "Failed $Case" }
        Write-Output "PASS $Case"
    }
    $blocked = $false
    try { $null = Get-WorkLayout } catch { $blocked = $true }
    Assert-Case $blocked $true 'unknown-layout'
    $now = [datetime]::UtcNow
    $day = $now.ToString('yyyy\\MM\\dd',[Globalization.CultureInfo]::InvariantCulture)
    $dir = Join-Path $base 'Roaming\Codex\web\Codex'
    $logDir = Join-Path $base "Local\Codex\Logs\$day"
    foreach ($folder in @($dir,$logDir)) { $null = [IO.Directory]::CreateDirectory($folder) }
    $layout = Get-WorkLayout
    $target = Join-Path $dir $layout.Name
    if (![IO.Path]::GetFullPath($target).StartsWith($base + '\')) { throw 'Fixture isolation failed' }
    $log = Join-Path $logDir 'codex-desktop-test.log'
    $stamp = $now.ToString('o')
    $msg = ' Failed to persist local Work executor installation id EXDEV ' + $layout.Name
    Assert-Case (Invoke-WorkRepair -Confirm:$false) NoEvidence 'no-log'
    [IO.File]::WriteAllText($log,"$stamp Statsig EXDEV")
    Assert-Case (Invoke-WorkRepair -Confirm:$false) NoEvidence 'unrelated-error'
    [IO.File]::WriteAllText($log,$now.AddDays(-10).ToString('o') + $msg)
    Assert-Case (Invoke-WorkRepair -Confirm:$false) NoEvidence 'stale'
    [IO.File]::WriteAllText($log,$stamp+$msg)
    $mockRunning = 'Unknown'
    Assert-Case (Invoke-WorkRepair -Confirm:$false) UnknownSession 'hidden-processes'
    $mockRunning = $true
    Assert-Case (Invoke-WorkRepair -Confirm:$false) CloseClient 'running'
    $mockRunning = $false
    Assert-Case (Invoke-WorkRepair -WhatIf) NoChange 'what-if'
    Assert-Case ([IO.File]::Exists($target)) $false 'no-write'
    $lock = [IO.File]::Open($log,'Open','Read','None')
    $blocked = $false
    try { $null = Invoke-WorkRepair -Confirm:$false } catch { $blocked = $true } finally { $lock.Dispose() }
    Assert-Case $blocked $true 'unreadable-log'
    Assert-Case (Invoke-WorkRepair -Confirm:$false) Created 'create'
    $original = [IO.File]::ReadAllText($target)
    Assert-Case ($original -cmatch '^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}\n\z') $true 'uuid-v4-lf'
    Assert-Case (Invoke-WorkRepair -Confirm:$false) AlreadyPresent 'repeat'
    $blocked = $false
    try { New-WorkIdentity $target } catch { $blocked = $true }
    Assert-Case $blocked $true 'exclusive-create'
    Assert-Case ([IO.File]::ReadAllText($target)) $original 'unchanged'
    [IO.File]::WriteAllText($target,'malformed')
    Assert-Case (Invoke-WorkRepair -Confirm:$false) UnexpectedEntry 'invalid'
    Assert-Case ([IO.File]::ReadAllText($target)) 'malformed' 'preserved'
    $TrustedCacheTarget = 'X:\wrong\LocalCache'
    $blocked = $false
    try { $null = Get-WorkLayout } catch { $blocked = $true }
    Assert-Case $blocked $true 'wrong-target'
} finally {
    $actual = (Resolve-Path -LiteralPath $base).ProviderPath
    if ($actual -eq $base -and (Split-Path $actual -Leaf) -match '^work-fixture-[0-9a-f]{32}$' -and
        (Split-Path $actual) -eq $PSScriptRoot) {
        Remove-Item -LiteralPath $actual -Force -Recurse
    }
}

