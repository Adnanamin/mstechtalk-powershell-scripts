#Requires -Version 7.4
#Requires -Modules PnP.PowerShell

<#
.SYNOPSIS
    Runs the MSTechTalk SharePoint governance reports in one go and saves each one as a CSV file.

.DESCRIPTION
    Read-only. It loads the Mtt report functions from this repository, signs in, runs the tenant reports, then
    signs in to each site in turn for the site reports. Run it every month and compare the folders.

    Tenant reports (SharePoint Online Management Shell):
      Sites.csv              Get-MttSite -IncludeSharing
      SharingSettings.csv    Get-MttSharingSetting
      BaselineSettings.csv   Get-MttBaselineSharePointSetting
      SiteStorage.csv        Get-MttSiteStorage

    Site reports (PnP PowerShell, one sign-in per site):
      SitePermissions.csv    Get-MttSitePermission
      SiteOwners.csv         Get-MttSiteOwner
      AnyoneLinks.csv        Get-MttAnyoneSharingLink
      UniquePermissions.csv  Get-MttUniquePermission (only with -IncludeUniquePermissions: it is slow)

    Summary.csv has one row per site with the counts that need attention.

    Module : SharePoint Online Management Shell, PnP.PowerShell 3.x with your own Entra app registration,
             Microsoft.Graph.Authentication (optional, for the owner account columns)
    Role   : SharePoint Administrator, and site collection admin on each site reported on

.PARAMETER AdminUrl
    SharePoint admin center URL, for example https://contoso-admin.sharepoint.com.
.PARAMETER ClientId
    Client ID of your own Entra app registration for PnP PowerShell.
.PARAMETER RepoPath
    Folder of the mstechtalk-powershell-scripts repository. Defaults to the parent of this script's folder.
.PARAMETER SiteFilter
    Wildcard for the site URLs to run the site reports on. Defaults to every site.
.PARAMETER SiteUrl
    Optional: run the site reports only on these site URLs (the tenant reports still cover every site).
.PARAMETER ExcludeSiteUrl
    Optional: site URLs to leave out of the site reports.
.PARAMETER OutputFolder
    Folder for the CSV files. Defaults to GovernanceReport-<yyyyMMdd-HHmm> in the current folder.
.PARAMETER IncludeUniquePermissions
    Also run Get-MttUniquePermission on each site. About 9,000 items took 30 minutes.
.PARAMETER UseGraph
    Sign in to Microsoft Graph so SiteOwners.csv shows which owners are disabled or unlicensed.

.EXAMPLE
    .\Invoke-GovernanceReport.ps1 -AdminUrl https://contoso-admin.sharepoint.com -ClientId <client id> -SiteFilter "*/sites/Project*"

.EXAMPLE
    .\Invoke-GovernanceReport.ps1 -AdminUrl https://contoso-admin.sharepoint.com -ClientId <client id> -UseGraph -IncludeUniquePermissions

.NOTES
    Author:      Adnan Amin (MSTechTalk.com)
    PowerShell:  7.4 or later
    Permissions: SharePoint Administrator; site collection admin on each site; Graph User.Read.All and
                 GroupMember.Read.All with -UseGraph
    Tested:      Read-only run on 6 December 2026 on six sites of the author's demo tenant (PowerShell 7.6, PnP.PowerShell 3.5.0); about 50 minutes for 79 sites in the tenant reports and six sites in the site reports
.LINK
    https://mstechtalk.com/sharepoint-governance-plan-assessment/
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$AdminUrl,

    [Parameter(Mandatory)]
    [string]$ClientId,

    [string]$RepoPath = (Split-Path -Parent $PSScriptRoot),

    [string]$SiteFilter = '*',

    [string[]]$SiteUrl,

    [string[]]$ExcludeSiteUrl,

    [string]$OutputFolder = (Join-Path (Get-Location) ("GovernanceReport-{0:yyyyMMdd-HHmm}" -f (Get-Date))),

    [switch]$IncludeUniquePermissions,

    [switch]$UseGraph
)

$ErrorActionPreference = 'Stop'

# Load the report functions
$functionFiles = @(
    'SharePoint-Site-Inventory/Get-MttSite.ps1'
    'SharePoint-Sharing-Settings/Get-MttSharingSetting.ps1'
    'SharePoint-Baseline-Security-Mode/Get-MttBaselineSharePointSetting.ps1'
    'SharePoint-Site-and-Tenant-Storage/Get-MttSiteStorage.ps1'
    'SharePoint-Site-Permissions/Get-MttSitePermission.ps1'
    'SharePoint-Site-Owners/Get-MttSiteOwner.ps1'
    'SharePoint-Anyone-Sharing-Links/Get-MttAnyoneSharingLink.ps1'
    'SharePoint-Unique-Permissions/Get-MttUniquePermission.ps1'
)
foreach ($file in $functionFiles) {
    $path = Join-Path $RepoPath $file
    if (-not (Test-Path -LiteralPath $path)) { throw "Function file not found: $path. Set -RepoPath to the repository folder." }
    . $path
}

$null = New-Item -ItemType Directory -Path $OutputFolder -Force
$csv = { param($Name) Join-Path $OutputFolder $Name }

# Tenant reports
Import-Module Microsoft.Online.SharePoint.PowerShell -UseWindowsPowerShell -WarningAction SilentlyContinue
try { $null = Get-SPOSite -Limit 1 -WarningAction SilentlyContinue }
catch { Connect-SPOService -Url $AdminUrl }

Write-Host 'Tenant reports...'
$sites = @(Get-MttSite -IncludeSharing)
$sites | Export-Csv (& $csv 'Sites.csv') -NoTypeInformation -Encoding UTF8
Get-MttSharingSetting | Export-Csv (& $csv 'SharingSettings.csv') -NoTypeInformation -Encoding UTF8
Get-MttBaselineSharePointSetting | Export-Csv (& $csv 'BaselineSettings.csv') -NoTypeInformation -Encoding UTF8
Get-MttSiteStorage | Export-Csv (& $csv 'SiteStorage.csv') -NoTypeInformation -Encoding UTF8

if ($UseGraph) {
    Connect-MgGraph -Scopes 'User.Read.All', 'GroupMember.Read.All' -NoWelcome
}

# Site reports
$norm = { param($u) "$u".TrimEnd('/').ToLowerInvariant() }
$only = @($SiteUrl | ForEach-Object { & $norm $_ })
$skip = @($ExcludeSiteUrl | ForEach-Object { & $norm $_ })
$targets = @($sites | Where-Object {
    $u = & $norm $_.SiteUrl
    ($_.SiteUrl -like $SiteFilter) -and ($only.Count -eq 0 -or $only -contains $u) -and ($skip -notcontains $u)
})
Write-Host "Site reports on $($targets.Count) of $($sites.Count) sites..."

$summary = New-Object System.Collections.Generic.List[object]
$number = 0
foreach ($site in $targets) {
    $number++
    Write-Progress -Activity 'Site governance reports' -Status "$($site.SiteUrl) ($number of $($targets.Count))" -PercentComplete (($number - 1) / $targets.Count * 100)
    try {
        Connect-PnPOnline -Url $site.SiteUrl -Interactive -ClientId $ClientId

        $permissions = @(Get-MttSitePermission -SiteUrl $site.SiteUrl)
        $owners = @(Get-MttSiteOwner -SiteUrl $site.SiteUrl)
        $links = @(Get-MttAnyoneSharingLink -SiteUrl $site.SiteUrl)

        $permissions | Export-Csv (& $csv 'SitePermissions.csv') -NoTypeInformation -Encoding UTF8 -Append
        $owners | Export-Csv (& $csv 'SiteOwners.csv') -NoTypeInformation -Encoding UTF8 -Append
        $links | Export-Csv (& $csv 'AnyoneLinks.csv') -NoTypeInformation -Encoding UTF8 -Append

        $uniqueCount = $null
        if ($IncludeUniquePermissions) {
            $unique = @(Get-MttUniquePermission -SiteUrl $site.SiteUrl)
            $unique | Export-Csv (& $csv 'UniquePermissions.csv') -NoTypeInformation -Encoding UTF8 -Append
            $uniqueCount = $unique.Count
        }

        $ownerUsers = @($owners | Where-Object PrincipalType -eq 'User' | Sort-Object UserPrincipalName -Unique)
        $summary.Add([PSCustomObject]@{
            SiteUrl             = $site.SiteUrl
            Title               = $site.Title
            SharingCapability   = $site.SharingCapability
            DaysSinceLastChange = $site.DaysSinceLastChange
            StorageUsedGB       = $site.StorageUsedGB
            OwnerCount          = $ownerUsers.Count
            OwnersWhoCannotAct  = @($ownerUsers | Where-Object { $_.CanAct -eq $false }).Count
            DirectUserGrants    = @($permissions | Where-Object IsDirectUserGrant).Count
            GroupsWithEveryone  = @($permissions | Where-Object IncludesEveryone).Count
            AnyoneLinks         = @($links | Sort-Object LinkId -Unique).Count
            AnyoneLinksNoExpiry = @($links | Where-Object { -not $_.Expires } | Sort-Object LinkId -Unique).Count
            UniquePermissions   = $uniqueCount
        })
    }
    catch {
        Write-Warning "Skipped $($site.SiteUrl): $($_.Exception.Message)"
    }
}
Write-Progress -Activity 'Site governance reports' -Completed

$summary | Export-Csv (& $csv 'Summary.csv') -NoTypeInformation -Encoding UTF8
$summary | Format-Table Title, SharingCapability, OwnerCount, OwnersWhoCannotAct, DirectUserGrants, AnyoneLinks -AutoSize
Write-Host "Reports saved to $OutputFolder"
