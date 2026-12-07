#Requires -Version 7.4
#Requires -Modules PnP.PowerShell

function Get-MttSitePermission {
    <#
    .SYNOPSIS
        Lists who has access at the top level of a SharePoint site: groups, direct user grants and the owners.
    .DESCRIPTION
        Reads the role assignments on the site's root web. Returns one row per user or group that holds a
        permission level other than Limited Access, with the member count of each SharePoint group and a
        flag for the site's owners group.

        Use it to find direct user grants (access given to a person instead of a group), sites where
        "Everyone except external users" is in a site group, and sites with fewer owners than your policy
        needs.

        The function is read-only. It doesn't connect and doesn't export: sign in with Connect-PnPOnline first,
        and pipe the result to Export-Csv. It reads the root web only. Use Get-MttUniquePermission for
        libraries, folders and items with their own permissions.
    .PARAMETER SiteUrl
        Site to report on. It must be the site the current PnP connection is signed in to. Accepts pipeline
        input from Get-MttSite.
    .EXAMPLE
        Get-MttSitePermission -SiteUrl https://contoso.sharepoint.com/sites/HR

        Lists every group and user with access to the HR site.
    .EXAMPLE
        Get-MttSitePermission -SiteUrl https://contoso.sharepoint.com/sites/HR | Where-Object IsDirectUserGrant

        Shows only people who were given access directly, not through a group.
    .EXAMPLE
        Get-MttSitePermission -SiteUrl https://contoso.sharepoint.com/sites/HR | Where-Object IsOwnerGroup | Select-Object SiteUrl, MemberCount, Members

        Shows how many owners the site has and who they are.
    .EXAMPLE
        Get-MttSite | Get-MttSitePermission | Export-Csv .\SitePermissions.csv -NoTypeInformation -Encoding UTF8

        Takes sites from the pipeline. A site the current PnP connection isn't signed in to is skipped with a warning.
    .OUTPUTS
        MSTechTalk.SitePermission

        SiteUrl             Site the row belongs to
        Principal           Display name of the user or group
        PrincipalType       User, SharePointGroup, SecurityGroup or DistributionList
        LoginName           Claims login name
        PermissionLevels    Permission levels, Limited Access and Web-Only Limited Access left out, separated by "; "
        IsDirectUserGrant   True when a single user holds the permission directly
        IsOwnerGroup        True for the site's associated owners group
        MemberCount         Members of a SharePoint group; empty for other principals
        Members             Member names of a SharePoint group, separated by "; "
        IncludesEveryone    True when the group holds "Everyone except external users" or "Everyone"
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      PnP.PowerShell 3.x
        Requires:    PnP
        Permissions: Site collection admin on the site; your own Entra app registration for Connect-PnPOnline
        Level:       Site
        Tested:      6 December 2026 on six sites of the author's demo tenant (PowerShell 7.6, PnP.PowerShell 3.5.0)
    .LINK
        https://mstechtalk.com/sharepoint-permissions-governance-direct-access/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.SitePermission')]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('Url')]
        [string]$SiteUrl
    )

    begin {
        $connectHint = 'Connect-PnPOnline -Url <site URL> -Interactive -ClientId <your Entra app client ID>'
        try { $connection = Get-PnPConnection -ErrorAction Stop -Verbose:$false } catch { $connection = $null }
        if (-not $connection) {
            throw "Get-MttSitePermission needs a PnP PowerShell connection. Run: $connectHint"
        }
        # Claims for "Everyone except external users" and "Everyone"
        $everyonePatterns = @('spo-grid-all-users', 'c:0(.s|true')
    }

    process {
        $site = $SiteUrl.TrimEnd('/')
        $connectedUrl = "$((Get-PnPConnection -Verbose:$false).Url)".TrimEnd('/')
        if ($connectedUrl -ne $site) {
            Write-Warning "Skipped ${site}: the PnP connection is signed in to $connectedUrl. Run: $($connectHint.Replace('<site URL>', $site))"
            return
        }

        try {
            $web = Get-PnPWeb -Includes RoleAssignments -ErrorAction Stop -Verbose:$false
            $ownerGroup = Get-PnPGroup -AssociatedOwnerGroup -ErrorAction SilentlyContinue -Verbose:$false
        }
        catch {
            Write-Warning "Skipped ${site}: $($_.Exception.Message)"
            return
        }

        foreach ($assignment in $web.RoleAssignments) {
            try {
                Get-PnPProperty -ClientObject $assignment -Property Member, RoleDefinitionBindings -ErrorAction Stop -Verbose:$false | Out-Null
                $member = $assignment.Member
                $levels = @($assignment.RoleDefinitionBindings | ForEach-Object Name | Where-Object { $_ -notlike '*Limited Access*' })
                if (-not $levels) { continue }   # Limited Access only: created by item-level sharing, not a real grant

                $type = "$($member.PrincipalType)"
                $memberCount = $null
                $memberNames = $null
                $includesEveryone = $false

                if ($type -eq 'SharePointGroup') {
                    $groupMembers = @(Get-PnPGroupMember -Group $member.Title -ErrorAction Stop -Verbose:$false)
                    $memberCount = $groupMembers.Count
                    $memberNames = ($groupMembers | ForEach-Object Title) -join '; '
                    foreach ($gm in $groupMembers) {
                        foreach ($pattern in $everyonePatterns) {
                            if ("$($gm.LoginName)".Contains($pattern)) { $includesEveryone = $true }
                        }
                    }
                }
                else {
                    foreach ($pattern in $everyonePatterns) {
                        if ("$($member.LoginName)".Contains($pattern)) { $includesEveryone = $true }
                    }
                }

                [PSCustomObject]@{
                    PSTypeName        = 'MSTechTalk.SitePermission'
                    SiteUrl           = $site
                    Principal         = $member.Title
                    PrincipalType     = $type
                    LoginName         = $member.LoginName
                    PermissionLevels  = $levels -join '; '
                    IsDirectUserGrant = ($type -eq 'User' -and -not $includesEveryone)
                    IsOwnerGroup      = [bool]($ownerGroup -and $member.Id -eq $ownerGroup.Id)
                    MemberCount       = $memberCount
                    Members           = $memberNames
                    IncludesEveryone  = $includesEveryone
                }
            }
            catch {
                Write-Warning "Skipped one role assignment on ${site}: $($_.Exception.Message)"
            }
        }
    }
}
