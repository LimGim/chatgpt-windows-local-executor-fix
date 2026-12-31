#Requires -Version 5.1
[CmdletBinding()]param([string]$TrustedCacheTarget)
try {
    . "$PSScriptRoot\Common.ps1"
    Get-WorkReport
    exit 0
} catch { Write-Warning 'Inconclusive. Check Windows package layout and read permissions.'; exit 3 }
