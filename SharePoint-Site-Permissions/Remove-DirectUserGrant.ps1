#Requires -Version 7.4
#Requires -Modules PnP.PowerShell

<#
.SYNOPSIS
    Plans and, with -Apply, replaces direct user grants on a SharePoint site with site group membership.

.DESCRIPTION
    A direct grant is a permission level given to a person at the top of the site instead of through a group.
    This script finds them and, for each one, proposes the site group that matches the permission level:
    Full Control goes to the owners group, Edit or Contribute to the members group and Read to the visitors
    group. Other levels get no group and are left for you to decide.

    Without -Apply the script changes nothing. It writes a plan CSV (user, permission levels, proposed group
    and action) and shows it. Review it with the site owner: a person who should not have the access at all
    should be removed, not moved. Use -RemoveOnly for that.

    With -Apply it adds the user to the proposed group, then removes the direct permission levels, and asks
    you to confirm each user. Use -WhatIf with -Apply to see the steps without running them.

    It works on the top level of the site only. Libraries, folders and items with their own permissions are
    not touched.

    Module : PnP.PowerShell 3.x with your own Entra app registration
    Role   : Site collection admin on the site

.PARAMETER SiteUrl
    Site to work on.
.PARAMETER ClientId
    Client ID of your own Entra app registration for PnP PowerShell.
.PARAMETER User
    Optional: user principal name of one user. Leave it out for every direct grant on the site.
.PARAMETER RemoveOnly
    Remove the direct grant without adding the user to a group.
.PARAMETER PlanPath
    Where to write the plan CSV. Defaults to DirectGrantPlan-<yyyyMMdd-HHmm>.csv in the current folder.
.PARAMETER Apply
    Make the changes. Without it the script only writes the plan.

.EXAMPLE
    # Plan only: nothing changes
    .\Remove-DirectUserGrant.ps1 -SiteUrl https://contoso.sharepoint.com/sites/HR -ClientId <client id>

.EXAMPLE
    # One user: see the steps, then run them
    .\Remove-DirectUserGrant.ps1 -SiteUrl https://contoso.sharepoint.com/sites/HR -ClientId <client id> -User megan@contoso.com -Apply -WhatIf
    .\Remove-DirectUserGrant.ps1 -SiteUrl https://contoso.sharepoint.com/sites/HR -ClientId <client id> -User megan@contoso.com -Apply

.EXAMPLE
    # Take the access away without adding the user to a group
    .\Remove-DirectUserGrant.ps1 -SiteUrl https://contoso.sharepoint.com/sites/HR -ClientId <client id> -User megan@contoso.com -RemoveOnly -Apply

.NOTES
    Author:      Adnan Amin (MSTechTalk.com)
    Module:      PnP.PowerShell 3.x
    PowerShell:  7.4 or later
    Permissions: Site collection admin on the site; your own Entra app registration for Connect-PnPOnline
    Tested:      Plan mode (no -Apply) on 6 December 2026 on the author's demo tenant
.LINK
    https://mstechtalk.com/sharepoint-permissions-governance-direct-access/
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [string]$SiteUrl,

    [Parameter(Mandatory)]
    [string]$ClientId,

    [string]$User,

    [switch]$RemoveOnly,

    [string]$PlanPath = (Join-Path (Get-Location) ("DirectGrantPlan-{0:yyyyMMdd-HHmm}.csv" -f (Get-Date))),

    [switch]$Apply
)

$ErrorActionPreference = 'Stop'
$SiteUrl = $SiteUrl.TrimEnd('/')

Connect-PnPOnline -Url $SiteUrl -Interactive -ClientId $ClientId

$web = Get-PnPWeb -Includes RoleAssignments
$owners = Get-PnPGroup -AssociatedOwnerGroup -ErrorAction SilentlyContinue
$members = Get-PnPGroup -AssociatedMemberGroup -ErrorAction SilentlyContinue
$visitors = Get-PnPGroup -AssociatedVisitorGroup -ErrorAction SilentlyContinue

$plan = New-Object System.Collections.Generic.List[object]
foreach ($assignment in $web.RoleAssignments) {
    Get-PnPProperty -ClientObject $assignment -Property Member, RoleDefinitionBindings | Out-Null
    $member = $assignment.Member
    if ("$($member.PrincipalType)" -ne 'User') { continue }
    if ("$($member.LoginName)" -notlike '*|membership|*') { continue }   # skips Everyone claims and system accounts

    $levels = @($assignment.RoleDefinitionBindings | ForEach-Object Name | Where-Object { $_ -notlike '*Limited Access*' })
    if (-not $levels) { continue }

    $upn = ("$($member.LoginName)" -split '\|')[-1]
    if ($User -and $upn -ne $User) { continue }

    $target = $null
    if (-not $RemoveOnly) {
        if ($levels -contains 'Full Control') { $target = $owners }
        elseif ($levels -contains 'Edit' -or $levels -contains 'Contribute') { $target = $members }
        elseif ($levels -contains 'Read') { $target = $visitors }
    }

    if ($RemoveOnly) { $action = 'Remove direct grant' }
    elseif ($target) { $action = 'Add to group, then remove direct grant' }
    else { $action = 'Manual: no matching site group' }

    $plan.Add([PSCustomObject]@{
        SiteUrl           = $SiteUrl
        User              = $member.Title
        UserPrincipalName = $upn
        PermissionLevels  = $levels -join '; '
        TargetGroup       = if ($target) { $target.Title } else { '' }
        Action            = $action
    })
}

if (-not $plan.Count) {
    Write-Host "No direct user grants found on $SiteUrl."
    return
}

$plan | Export-Csv -Path $PlanPath -NoTypeInformation -Encoding UTF8
$plan | Format-Table User, PermissionLevels, TargetGroup, Action -AutoSize
Write-Host "Plan written to $PlanPath"

if (-not $Apply) {
    Write-Host 'Nothing was changed. Review the plan with the site owner, then run again with -Apply.'
    return
}

foreach ($row in $plan | Where-Object { $_.Action -notlike 'Manual*' }) {
    if ($PSCmdlet.ShouldProcess("$($row.UserPrincipalName) on $SiteUrl", $row.Action)) {
        try {
            if ($row.TargetGroup) {
                Add-PnPGroupMember -LoginName $row.UserPrincipalName -Group $row.TargetGroup
            }
            Set-PnPWebPermission -User $row.UserPrincipalName -RemoveRole ($row.PermissionLevels -split '; ')
            Write-Host "Done: $($row.UserPrincipalName)"
        }
        catch {
            Write-Warning "Failed on $($row.UserPrincipalName): $($_.Exception.Message)"
        }
    }
}
