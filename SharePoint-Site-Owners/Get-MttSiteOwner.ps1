#Requires -Version 7.4
#Requires -Modules PnP.PowerShell

function Get-MttSiteOwner {
    <#
    .SYNOPSIS
        Lists the owners and site admins of a SharePoint site, and whether each one can still sign in.
    .DESCRIPTION
        Returns one row per person in the site's owners group and per site collection admin. For a
        Microsoft 365 group site it also lists the group owners.

        A site can have two owners on paper and nobody who can act: an owner whose account is disabled or has
        no licence can't approve access requests or answer a site review. When a Microsoft Graph connection
        exists, the function adds AccountEnabled, IsLicensed and CanAct for each owner. Without Graph those
        columns are empty.

        The function is read-only. It doesn't connect and doesn't export: sign in with Connect-PnPOnline first
        (and Connect-MgGraph for the account columns), and pipe the result to Export-Csv.
    .PARAMETER SiteUrl
        Site to report on. It must be the site the current PnP connection is signed in to. Accepts pipeline
        input from Get-MttSite.
    .EXAMPLE
        Get-MttSiteOwner -SiteUrl https://contoso.sharepoint.com/sites/HR

        Lists the owners and site admins of the HR site.
    .EXAMPLE
        Get-MttSiteOwner -SiteUrl https://contoso.sharepoint.com/sites/HR | Where-Object { $_.CanAct -eq $false }

        Owners who are disabled or unlicensed (needs Connect-MgGraph first).
    .EXAMPLE
        Get-MttSite | Get-MttSiteOwner | Export-Csv .\SiteOwners.csv -NoTypeInformation -Encoding UTF8

        Takes sites from the pipeline. A site the current PnP connection isn't signed in to is skipped with a warning.
    .OUTPUTS
        MSTechTalk.SiteOwner

        SiteUrl            Site the row belongs to
        Owner              Display name
        UserPrincipalName  Sign-in name, or empty for a group
        Source             OwnersGroup, SiteAdmin or M365GroupOwner
        PrincipalType      User or Group
        AccountEnabled     True or False; empty without a Graph connection
        IsLicensed         True when the account has at least one licence; empty without Graph
        UserType           Member or Guest; empty without Graph
        CanAct             True when the account is enabled and licensed; empty without Graph
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      PnP.PowerShell 3.x; Microsoft.Graph.Authentication for the account columns (optional)
        Requires:    PnP (Graph optional)
        Permissions: Site collection admin on the site; your own Entra app registration for Connect-PnPOnline.
                     Graph delegated scopes User.Read.All and GroupMember.Read.All for the account columns
        Level:       Site, User
        Tested:      6 December 2026 on six sites of the author's demo tenant (PowerShell 7.6, PnP.PowerShell 3.5.0), with Graph
    .LINK
        https://mstechtalk.com/sharepoint-governance-plan-assessment/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.SiteOwner')]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('Url')]
        [string]$SiteUrl
    )

    begin {
        $connectHint = 'Connect-PnPOnline -Url <site URL> -Interactive -ClientId <your Entra app client ID>'
        try { $connection = Get-PnPConnection -ErrorAction Stop -Verbose:$false } catch { $connection = $null }
        if (-not $connection) {
            throw "Get-MttSiteOwner needs a PnP PowerShell connection. Run: $connectHint"
        }

        $useGraph = $false
        if (Get-Command Get-MgContext -ErrorAction SilentlyContinue) {
            if (Get-MgContext) { $useGraph = $true }
        }
        if (-not $useGraph) {
            Write-Verbose 'No Microsoft Graph connection: AccountEnabled, IsLicensed, UserType and CanAct stay empty. Run: Connect-MgGraph -Scopes User.Read.All, GroupMember.Read.All'
        }
        $userCache = @{}

        function Get-AccountState {
            param([string]$Upn)
            if (-not $useGraph -or -not $Upn) { return $null }
            if ($userCache.ContainsKey($Upn)) { return $userCache[$Upn] }
            try {
                $encoded = [uri]::EscapeDataString($Upn)
                $u = Invoke-MgGraphRequest -Method GET -Uri "v1.0/users/$($encoded)?`$select=accountEnabled,assignedLicenses,userType" -ErrorAction Stop
                $state = [PSCustomObject]@{
                    AccountEnabled = [bool]$u.accountEnabled
                    IsLicensed     = (@($u.assignedLicenses).Count -gt 0)
                    UserType       = "$($u.userType)"
                }
            }
            catch {
                Write-Warning "Could not read account state for ${Upn}: $($_.Exception.Message)"
                $state = $null
            }
            $userCache[$Upn] = $state
            return $state
        }

        function New-OwnerRow {
            param($Site, $Name, $Upn, $Source, $Type)
            $state = if ($Type -eq 'User') { Get-AccountState -Upn $Upn } else { $null }
            [PSCustomObject]@{
                PSTypeName        = 'MSTechTalk.SiteOwner'
                SiteUrl           = $Site
                Owner             = $Name
                UserPrincipalName = $Upn
                Source            = $Source
                PrincipalType     = $Type
                AccountEnabled    = if ($state) { $state.AccountEnabled } else { $null }
                IsLicensed        = if ($state) { $state.IsLicensed } else { $null }
                UserType          = if ($state) { $state.UserType } else { $null }
                CanAct            = if ($state) { ($state.AccountEnabled -and $state.IsLicensed) } else { $null }
            }
        }
    }

    process {
        $site = $SiteUrl.TrimEnd('/')
        $connectedUrl = "$((Get-PnPConnection -Verbose:$false).Url)".TrimEnd('/')
        if ($connectedUrl -ne $site) {
            Write-Warning "Skipped ${site}: the PnP connection is signed in to $connectedUrl. Run: $($connectHint.Replace('<site URL>', $site))"
            return
        }

        try {
            $ownerGroup = Get-PnPGroup -AssociatedOwnerGroup -ErrorAction Stop -Verbose:$false
            $ownerMembers = @(Get-PnPGroupMember -Group $ownerGroup.Title -ErrorAction Stop -Verbose:$false)
            $siteAdmins = @(Get-PnPSiteCollectionAdmin -ErrorAction Stop -Verbose:$false)
        }
        catch {
            Write-Warning "Skipped ${site}: $($_.Exception.Message)"
            return
        }

        $sets = @(
            @{ Source = 'OwnersGroup'; Members = $ownerMembers }
            @{ Source = 'SiteAdmin'; Members = $siteAdmins }
        )
        $expandedGroups = @{}

        foreach ($set in $sets) {
            foreach ($member in $set.Members) {
                $login = "$($member.LoginName)"
                if ($login -eq 'SHAREPOINT\system') { continue }

                if ($login -like '*|membership|*') {
                    New-OwnerRow -Site $site -Name $member.Title -Upn ($login -split '\|')[-1] -Source $set.Source -Type 'User'
                    continue
                }

                # A Microsoft 365 group's owners claim ends in <group id>_o
                New-OwnerRow -Site $site -Name $member.Title -Upn $null -Source $set.Source -Type 'Group'
                if ($useGraph -and $login -match 'federateddirectoryclaimprovider\|([0-9a-fA-F-]{36})_o$') {
                    $groupId = $Matches[1]
                    if ($expandedGroups.ContainsKey($groupId)) { continue }
                    $expandedGroups[$groupId] = $true
                    try {
                        $uri = "v1.0/groups/$groupId/owners?`$select=displayName,userPrincipalName"
                        while ($uri) {
                            $page = Invoke-MgGraphRequest -Method GET -Uri $uri -ErrorAction Stop
                            foreach ($o in $page.value) {
                                New-OwnerRow -Site $site -Name $o.displayName -Upn $o.userPrincipalName -Source 'M365GroupOwner' -Type 'User'
                            }
                            $uri = $page.'@odata.nextLink'
                        }
                    }
                    catch {
                        Write-Warning "Could not read the Microsoft 365 group owners for ${site}: $($_.Exception.Message)"
                    }
                }
            }
        }
    }
}
