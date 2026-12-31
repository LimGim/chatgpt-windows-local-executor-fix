#Requires -Version 5.1
[CmdletBinding()]param([string]$TrustedCacheTarget)
try {
    . "$PSScriptRoot\Common.ps1"
    $r = Get-WorkReport
    $r
    if ($r.Identity -ne 'UUID' -or !$r.LogsRead -or $r.MatchesSinceCreationInWindow) {
        Write-Warning 'Check identity and log coverage. Do not replace the file.'
        exit 2
    }
    Write-Output 'Local checks passed. Reopen the same conversation after restart and check a local directory.'
    exit 0
} catch { Write-Warning 'Inconclusive. Check Windows package layout and read permissions.'; exit 3 }
