#Requires -Version 7.4
#Requires -Modules PnP.PowerShell

<#
.SYNOPSIS
    Plans and, with -Apply, deletes Anyone sharing links listed in a Get-MttAnyoneSharingLink report.

.DESCRIPTION
    Report first, then act. Run Get-MttAnyoneSharingLink, export it to CSV, review the file with the site owner
    and delete the rows for links that must stay. This script then removes the links that are left in the CSV.

    Without -Apply the script changes nothing. It writes a plan CSV with one row per link and shows it.
    With -Apply it asks you to confirm each link, then deletes it. Use -WhatIf with -Apply to see the steps
    without running them.

    A deleted link can't be restored. Anyone who has it gets an access error and must be sent a new link.
    The file or folder itself is not touched.

    Module : PnP.PowerShell 3.x with your own Entra app registration
    Role   : Site collection admin on the site

.PARAMETER SiteUrl
    Site the report was run on.
.PARAMETER ClientId
    Client ID of your own Entra app registration for PnP PowerShell.
.PARAMETER CsvPath
    CSV exported from Get-MttAnyoneSharingLink (columns SiteUrl, ItemType, Path, LinkType, Expires, LinkId).
.PARAMETER NoExpiryOnly
    Only links with no expiry date.
.PARAMETER EditOnly
    Only links that allow editing.
.PARAMETER PlanPath
    Where to write the plan CSV. Defaults to AnyoneLinkRemovalPlan-<yyyyMMdd-HHmm>.csv in the current folder.
.PARAMETER Apply
    Delete the links. Without it the script only writes the plan.

.EXAMPLE
    # Plan only: nothing changes
    .\Remove-AnyoneSharingLink.ps1 -SiteUrl https://contoso.sharepoint.com/sites/Sales -ClientId <client id> -CsvPath .\AnyoneLinks.csv -NoExpiryOnly

.EXAMPLE
    # Delete the Anyone links that allow editing
    .\Remove-AnyoneSharingLink.ps1 -SiteUrl https://contoso.sharepoint.com/sites/Sales -ClientId <client id> -CsvPath .\AnyoneLinks.csv -EditOnly -Apply

.NOTES
    Author:      Adnan Amin (MSTechTalk.com)
    Module:      PnP.PowerShell 3.x
    PowerShell:  7.4 or later
    Permissions: Site collection admin on the site; your own Entra app registration for Connect-PnPOnline
    Tested:      Plan mode (no -Apply) on 6 December 2026 on the author's demo tenant
.LINK
    https://mstechtalk.com/sharepoint-external-sharing-governance/
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [string]$SiteUrl,

    [Parameter(Mandatory)]
    [string]$ClientId,

    [Parameter(Mandatory)]
    [string]$CsvPath,

    [switch]$NoExpiryOnly,

    [switch]$EditOnly,

    [string]$PlanPath = (Join-Path (Get-Location) ("AnyoneLinkRemovalPlan-{0:yyyyMMdd-HHmm}.csv" -f (Get-Date))),

    [switch]$Apply
)

$ErrorActionPreference = 'Stop'
$SiteUrl = $SiteUrl.TrimEnd('/')

$rows = @(Import-Csv -LiteralPath $CsvPath | Where-Object { "$($_.SiteUrl)".TrimEnd('/') -eq $SiteUrl -and $_.LinkId })
if ($NoExpiryOnly) { $rows = @($rows | Where-Object { -not $_.Expires }) }
if ($EditOnly) { $rows = @($rows | Where-Object LinkType -eq 'Edit') }

# One link can open many rows (a folder link shows on the folder and what is inside it).
# Delete it once, on the folder it was created on: the folder row with the shortest path, else the file row.
$plan = New-Object System.Collections.Generic.List[object]
foreach ($group in $rows | Group-Object LinkId) {
    $anchor = $group.Group | Where-Object ItemType -eq 'Folder' | Sort-Object { $_.Path.Length } | Select-Object -First 1
    if (-not $anchor) { $anchor = $group.Group | Sort-Object { $_.Path.Length } | Select-Object -First 1 }
    $plan.Add([PSCustomObject]@{
        SiteUrl   = $SiteUrl
        ItemType  = $anchor.ItemType
        Path      = $anchor.Path
        LinkType  = $anchor.LinkType
        Expires   = $anchor.Expires
        LinkId    = $group.Name
        ItemsOpen = $group.Count
        Action    = 'Delete link'
    })
}

if (-not $plan.Count) {
    Write-Host "No matching Anyone links for $SiteUrl in $CsvPath."
    return
}

$plan | Export-Csv -Path $PlanPath -NoTypeInformation -Encoding UTF8
$plan | Format-Table ItemType, Path, LinkType, Expires, ItemsOpen -AutoSize
Write-Host "Plan written to $PlanPath ($($plan.Count) links)"

if (-not $Apply) {
    Write-Host 'Nothing was changed. Run again with -Apply to delete these links.'
    return
}

Connect-PnPOnline -Url $SiteUrl -Interactive -ClientId $ClientId

foreach ($row in $plan) {
    if ($PSCmdlet.ShouldProcess($row.Path, "Delete Anyone link ($($row.LinkType))")) {
        try {
            if ($row.ItemType -eq 'Folder') {
                Remove-PnPFolderSharingLink -Folder $row.Path -Identity $row.LinkId -Force
            }
            else {
                Remove-PnPFileSharingLink -FileUrl $row.Path -Identity $row.LinkId -Force
            }
            Write-Host "Deleted: $($row.Path)"
        }
        catch {
            Write-Warning "Failed on $($row.Path): $($_.Exception.Message)"
        }
    }
}
