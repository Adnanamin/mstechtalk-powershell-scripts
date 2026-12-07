#Requires -Version 5.1

<#
.SYNOPSIS
    Plans and, with -Apply, changes the external sharing setting of one or more SharePoint sites.

.DESCRIPTION
    Without -Apply the script changes nothing. It reads the current sharing setting of each site, writes a plan
    CSV (current setting, new setting and the action it would take) and shows it. Keep that CSV: it is your
    record of the old settings if you need to set them back.

    With -Apply it writes the same plan, then asks you to confirm each site. Use -WhatIf with -Apply to see the
    steps without running them.

    A site can't be more open than the tenant. Those rows are marked "Blocked" and skipped.
    Lowering a site's setting stops links of the removed type from working. It doesn't delete them.

    In PowerShell 7 the script loads the SharePoint Online Management Shell with -UseWindowsPowerShell itself.
    It signs in with Connect-SPOService unless you are already connected.

    Module : SharePoint Online Management Shell (Microsoft.Online.SharePoint.PowerShell)
    Role   : SharePoint Administrator

.PARAMETER AdminUrl
    SharePoint admin center URL, for example https://contoso-admin.sharepoint.com.
.PARAMETER SiteUrl
    One or more site URLs.
.PARAMETER SharingCapability
    Disabled (only people in your organization), ExistingExternalUserSharingOnly (existing guests),
    ExternalUserSharingOnly (new and existing guests) or ExternalUserAndGuestSharing (Anyone).
.PARAMETER PlanPath
    Where to write the plan CSV. Defaults to SiteSharingPlan-<yyyyMMdd-HHmm>.csv in the current folder.
.PARAMETER Apply
    Make the changes. Without it the script only writes the plan.

.EXAMPLE
    # Plan only: nothing changes
    .\Set-SiteSharing.ps1 -AdminUrl https://contoso-admin.sharepoint.com -SiteUrl https://contoso.sharepoint.com/sites/Sales -SharingCapability ExternalUserSharingOnly

.EXAMPLE
    # See the steps, then run them
    .\Set-SiteSharing.ps1 -AdminUrl https://contoso-admin.sharepoint.com -SiteUrl https://contoso.sharepoint.com/sites/Sales -SharingCapability ExternalUserSharingOnly -Apply -WhatIf
    .\Set-SiteSharing.ps1 -AdminUrl https://contoso-admin.sharepoint.com -SiteUrl https://contoso.sharepoint.com/sites/Sales -SharingCapability ExternalUserSharingOnly -Apply

.NOTES
    Author:      Adnan Amin (MSTechTalk.com)
    Module:      Microsoft.Online.SharePoint.PowerShell
    PowerShell:  5.1, or 7.x with -UseWindowsPowerShell
    Permissions: SharePoint Administrator
    Tested:      Plan mode (no -Apply) on 6 December 2026 on the author's demo tenant
.LINK
    https://mstechtalk.com/sharepoint-external-sharing-governance/
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [string]$AdminUrl,

    [Parameter(Mandatory)]
    [string[]]$SiteUrl,

    [Parameter(Mandatory)]
    [ValidateSet('Disabled', 'ExistingExternalUserSharingOnly', 'ExternalUserSharingOnly', 'ExternalUserAndGuestSharing')]
    [string]$SharingCapability,

    [string]$PlanPath = (Join-Path (Get-Location) ("SiteSharingPlan-{0:yyyyMMdd-HHmm}.csv" -f (Get-Date))),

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

# Sharing levels from strictest to most open
$levels = 'Disabled', 'ExistingExternalUserSharingOnly', 'ExternalUserSharingOnly', 'ExternalUserAndGuestSharing'
$tenantSharing = "$((Get-SPOTenant).SharingCapability)"

$plan = New-Object System.Collections.Generic.List[object]
foreach ($url in $SiteUrl) {
    $url = $url.TrimEnd('/')
    try {
        $site = Get-SPOSite -Identity $url
        $current = "$($site.SharingCapability)"
        if ($current -eq $SharingCapability) { $action = 'No change' }
        elseif ($levels.IndexOf($SharingCapability) -gt $levels.IndexOf($tenantSharing)) { $action = 'Blocked: more open than the tenant setting' }
        else { $action = 'Change' }

        $plan.Add([PSCustomObject]@{
            SiteUrl        = $url
            Title          = $site.Title
            CurrentSharing = $current
            NewSharing     = $SharingCapability
            TenantSharing  = $tenantSharing
            Action         = $action
        })
    }
    catch {
        Write-Warning "Skipped ${url}: $($_.Exception.Message)"
    }
}

$plan | Export-Csv -Path $PlanPath -NoTypeInformation -Encoding UTF8
$plan | Format-Table SiteUrl, CurrentSharing, NewSharing, Action -AutoSize
Write-Host "Plan written to $PlanPath"

if (-not $Apply) {
    Write-Host 'Nothing was changed. Run again with -Apply to make the changes.'
    return
}

foreach ($row in $plan | Where-Object Action -eq 'Change') {
    if ($PSCmdlet.ShouldProcess($row.SiteUrl, "Set external sharing from $($row.CurrentSharing) to $($row.NewSharing)")) {
        try {
            Set-SPOSite -Identity $row.SiteUrl -SharingCapability $row.NewSharing
            Write-Host "Changed: $($row.SiteUrl)"
        }
        catch {
            Write-Warning "Failed on $($row.SiteUrl): $($_.Exception.Message)"
        }
    }
}
