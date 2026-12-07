#Requires -Version 5.1

<#
.SYNOPSIS
    Plans and, with -Apply, locks or unlocks one or more SharePoint sites (read-only, no access or unlocked).

.DESCRIPTION
    Use it to close sites that are no longer used without deleting them: ReadOnly keeps the content open for
    reading, NoAccess blocks the site.

    Without -Apply the script changes nothing. It reads the current lock state of each site, writes a plan CSV
    and shows it. Keep that CSV: it is your record of the old states if you need to set them back.

    With -Apply it writes the same plan, then asks you to confirm each site. Use -WhatIf with -Apply to see the
    steps without running them. To undo, run it again with -LockState Unlock.

    In PowerShell 7 the script loads the SharePoint Online Management Shell with -UseWindowsPowerShell itself.
    It signs in with Connect-SPOService unless you are already connected.

    Module : SharePoint Online Management Shell (Microsoft.Online.SharePoint.PowerShell)
    Role   : SharePoint Administrator

.PARAMETER AdminUrl
    SharePoint admin center URL, for example https://contoso-admin.sharepoint.com.
.PARAMETER SiteUrl
    One or more site URLs.
.PARAMETER LockState
    Unlock, ReadOnly or NoAccess.
.PARAMETER PlanPath
    Where to write the plan CSV. Defaults to SiteLockPlan-<yyyyMMdd-HHmm>.csv in the current folder.
.PARAMETER Apply
    Make the changes. Without it the script only writes the plan.

.EXAMPLE
    # Plan only: nothing changes
    .\Set-SiteLockState.ps1 -AdminUrl https://contoso-admin.sharepoint.com -SiteUrl https://contoso.sharepoint.com/sites/OldProject -LockState ReadOnly

.EXAMPLE
    # Make the site read-only, then unlock it again
    .\Set-SiteLockState.ps1 -AdminUrl https://contoso-admin.sharepoint.com -SiteUrl https://contoso.sharepoint.com/sites/OldProject -LockState ReadOnly -Apply
    .\Set-SiteLockState.ps1 -AdminUrl https://contoso-admin.sharepoint.com -SiteUrl https://contoso.sharepoint.com/sites/OldProject -LockState Unlock -Apply

.NOTES
    Author:      Adnan Amin (MSTechTalk.com)
    Module:      Microsoft.Online.SharePoint.PowerShell
    PowerShell:  5.1, or 7.x with -UseWindowsPowerShell
    Permissions: SharePoint Administrator
    Tested:      Plan mode (no -Apply) on 6 December 2026 on the author's demo tenant
.LINK
    https://mstechtalk.com/sharepoint-site-lifecycle-inactive-sites/
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [string]$AdminUrl,

    [Parameter(Mandatory)]
    [string[]]$SiteUrl,

    [Parameter(Mandatory)]
    [ValidateSet('Unlock', 'ReadOnly', 'NoAccess')]
    [string]$LockState,

    [string]$PlanPath = (Join-Path (Get-Location) ("SiteLockPlan-{0:yyyyMMdd-HHmm}.csv" -f (Get-Date))),

    [switch]$Apply
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Command Get-SPOSite -ErrorAction SilentlyContinue)) {
    if ($PSVersionTable.PSVersion.Major -ge 7) {
        Import-Module Microsoft.Online.SharePoint.PowerShell -UseWindowsPowerShell -WarningAction SilentlyContinue
    }
    else {
        Import-Module Microsoft.Online.SharePoint.PowerShell -DisableNameChecking
    }
}
try { $null = Get-SPOSite -Limit 1 -WarningAction SilentlyContinue }
catch { Connect-SPOService -Url $AdminUrl }

$plan = New-Object System.Collections.Generic.List[object]
foreach ($url in $SiteUrl) {
    $url = $url.TrimEnd('/')
    try {
        $site = Get-SPOSite -Identity $url
        $current = "$($site.LockState)"
        $plan.Add([PSCustomObject]@{
            SiteUrl             = $url
            Title               = $site.Title
            CurrentLockState    = $current
            NewLockState        = $LockState
            LastContentModified = $site.LastContentModifiedDate
            Action              = if ($current -eq $LockState) { 'No change' } else { 'Change' }
        })
    }
    catch {
        Write-Warning "Skipped ${url}: $($_.Exception.Message)"
    }
}

$plan | Export-Csv -Path $PlanPath -NoTypeInformation -Encoding UTF8
$plan | Format-Table SiteUrl, CurrentLockState, NewLockState, Action -AutoSize
Write-Host "Plan written to $PlanPath"

if (-not $Apply) {
    Write-Host 'Nothing was changed. Run again with -Apply to make the changes.'
    return
}

foreach ($row in $plan | Where-Object Action -eq 'Change') {
    if ($PSCmdlet.ShouldProcess($row.SiteUrl, "Set lock state from $($row.CurrentLockState) to $($row.NewLockState)")) {
        try {
            Set-SPOSite -Identity $row.SiteUrl -LockState $row.NewLockState
            Write-Host "Changed: $($row.SiteUrl)"
        }
        catch {
            Write-Warning "Failed on $($row.SiteUrl): $($_.Exception.Message)"
        }
    }
}
