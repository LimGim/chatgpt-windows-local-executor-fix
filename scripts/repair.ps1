#Requires -Version 5.1
[CmdletBinding(SupportsShouldProcess=$true,ConfirmImpact='High')]
param([string]$TrustedCacheTarget)
try {
    . "$PSScriptRoot\Common.ps1"
    $forward = @{}
    foreach ($key in @('WhatIf','Confirm')) { if ($PSBoundParameters.ContainsKey($key)) { $forward[$key] = $PSBoundParameters[$key] } }
    $result = Invoke-WorkRepair @forward
    Write-Output $result
    if ($result -in @('Created','AlreadyPresent','NoChange')) { exit 0 }
    exit 2
} catch {
    Write-Warning 'Stopped. Check the layout, permissions, logs and file status. Never overwrite or delete an entry after a failed write.'
    exit 3
}
