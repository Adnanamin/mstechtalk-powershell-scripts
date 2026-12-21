#Requires -Version 7.4
#Requires -Modules PnP.PowerShell

function Get-MttSitePermissionReport {
    <#
    .SYNOPSIS
        Reports who has access to a SharePoint site, and how they got it.
    .DESCRIPTION
        Returns one row per user or group and permission: site collection
        admins, SharePoint groups and their members, and direct grants on the
        site and on libraries and lists with unique permissions. Add
        -IncludeItem to cover folders, files and items, with sharing links.

        The function is read-only. It doesn't connect and doesn't export:
        sign in with Connect-PnPOnline first, and pipe to Export-Csv.

        Members of Microsoft 365 and security groups are not expanded.
        Subsites, hidden lists and Limited Access are left out.
    .PARAMETER SiteUrl
        Site to report on. It must be the site the current PnP connection is
        signed in to. Accepts pipeline input.
    .PARAMETER IncludeItem
        Also report folders, files and list items with unique permissions.
    .EXAMPLE
        $site = 'https://contoso.sharepoint.com/sites/HR'
        $site | Get-MttSitePermissionReport

        Reports on the site, its libraries and its lists.
    .EXAMPLE
        $site | Get-MttSitePermissionReport -IncludeItem |
            Export-Csv .\SitePermissions.csv -Encoding utf8BOM

        Adds folders, files, items and sharing links, and saves a CSV.
    .OUTPUTS
        MSTechTalk.SitePermissionReport

        SiteUrl         Site the row belongs to
        Scope           Site, Library, List, Folder, File or Item
        ObjectUrl       Address of the object the permission is set on
        Principal       Display name of the user, group, app or link
        PrincipalType   User, SharePointGroup, SecurityGroup,
                        Microsoft365Group, DistributionList, App or
                        SharingLink
        Role            Permission levels, separated by "; "
        GrantedThrough  Direct, Site collection admin, or the group or link
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      PnP.PowerShell 3.x
        Requires:    PnP
        Permissions: Site collection admin on the site; your own Entra app
                     registration for Connect-PnPOnline
        Level:       Site, Library, Item
        Tested:      19 December 2026 in my tenant
                     (PowerShell 7.6.11, PnP.PowerShell 3.5.0)
    .LINK
        https://mstechtalk.com/sharepoint-site-permissions-report/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.SitePermissionReport')]
    param(
        [Parameter(Mandatory, ValueFromPipeline,
            ValueFromPipelineByPropertyName)]
        [Alias('Url')]
        [string]$SiteUrl,

        [switch]$IncludeItem
    )

    begin {
        try { $null = Get-PnPConnection -ErrorAction Stop }
        catch { throw 'Not connected. Run Connect-PnPOnline first.' }

        # GET one REST address, wait and retry when throttled
        function Invoke-MttGet([string]$Url) {
            for ($try = 1; ; $try++) {
                try {
                    return Invoke-PnPSPRestMethod -Url $Url -ErrorAction Stop
                }
                catch {
                    $busy = "$_" -match '429|503|throttl|too many requests'
                    if (-not $busy -or $try -ge 5) { throw }
                    Start-Sleep -Seconds (10 * $try)
                }
            }
        }

        # Follow the next-page link until every row is read
        function Get-MttPage([string]$Url) {
            while ($Url) {
                $page = Invoke-MttGet $Url
                $page.value
                $Url = $page.'odata.nextLink'
            }
        }

        function Get-MttType($Member) {
            $login = "$($Member.LoginName)"
            if ($login -like '*federateddirectoryclaimprovider*') {
                return 'Microsoft365Group'
            }
            if ($Member.Title -like 'SharingLinks.*') { return 'SharingLink' }
            switch ($Member.PrincipalType) {
                1 { 'User' }
                2 { 'DistributionList' }
                4 { 'SecurityGroup' }
                8 { 'SharePointGroup' }
                32 { 'App' }
                default { "$_" }
            }
        }

        function New-MttRow($Scope, $Url, $Member, $Role, $Through) {
            $type = Get-MttType $Member
            $name = $Member.Title
            if ($type -eq 'SharingLink') {
                # SharingLinks.<item id>.<link type>.<link id>
                $name = "Sharing link: $(($name -split '\.')[2])"
            }
            if ($type -eq 'App' -and $name -match '\|([0-9a-f-]{36})@') {
                $name = "App: $($Matches[1])"   # client ID, no tenant ID
            }
            [PSCustomObject]@{
                PSTypeName     = 'MSTechTalk.SitePermissionReport'
                SiteUrl        = $site
                Scope          = $Scope
                ObjectUrl      = $Url
                Principal      = $name
                PrincipalType  = $type
                Role           = $Role
                GrantedThrough = $Through
            }
        }

        # One row per principal on an object, then one per group member
        function Get-MttGrant($Scope, $Url, $Api) {
            $query = '$expand=Member,RoleDefinitionBindings'
            foreach ($a in Get-MttPage "$Api/roleassignments?$query") {
                $role = @($a.RoleDefinitionBindings.Name |
                    Where-Object { $_ -notlike '*Limited Access*' }) -join '; '
                if (-not $role) { continue }

                $row = New-MttRow $Scope $Url $a.Member $role 'Direct'
                $row
                if ($a.Member.PrincipalType -ne 8) { continue }

                $id = $a.Member.Id
                if (-not $members.ContainsKey($id)) {
                    $usersUrl = "$webApi/sitegroups($id)/users"
                    $members[$id] = @(Get-MttPage $usersUrl)
                }
                foreach ($user in $members[$id]) {
                    New-MttRow $Scope $Url $user $role $row.Principal
                }
            }
        }
    }

    process {
        $site = $SiteUrl.TrimEnd('/')
        $connected = "$((Get-PnPConnection).Url)".TrimEnd('/')
        if ($connected -ne $site) {
            Write-Warning "Skipped ${site}: connected to $connected."
            return
        }

        $root = ([uri]$site).GetLeftPart('Authority')
        $webApi = "$site/_api/web"
        $members = @{}   # members of each SharePoint group, read once

        try {
            $filter = '$filter=IsSiteAdmin eq true'
            foreach ($admin in Get-MttPage "$webApi/siteusers?$filter") {
                New-MttRow 'Site' $site $admin 'Full Control' `
                    'Site collection admin'
            }
            Get-MttGrant 'Site' $site $webApi

            $select = '$select=Id,Title,BaseType,ItemCount,' +
                'HasUniqueRoleAssignments,RootFolder/ServerRelativeUrl'
            $lists = @(Get-MttPage ("$webApi/lists?$select" +
                '&$expand=RootFolder&$filter=Hidden eq false'))
        }
        catch {
            Write-Warning "Stopped on ${site}: $($_.Exception.Message)"
            return
        }

        foreach ($list in $lists) {
            $isLibrary = $list.BaseType -eq 1
            $listApi = "$webApi/lists(guid'$($list.Id)')"
            Write-Verbose "$($list.Title): $($list.ItemCount) items"
            try {
                if ($list.HasUniqueRoleAssignments) {
                    $scope = $isLibrary ? 'Library' : 'List'
                    $url = $root + $list.RootFolder.ServerRelativeUrl
                    Get-MttGrant $scope $url $listApi
                }
                if (-not $IncludeItem) { continue }

                # 500 items per call, so large lists stay under the limit
                $select = '$select=Id,FileRef,FileSystemObjectType,' +
                    'HasUniqueRoleAssignments&$top=500'
                Get-MttPage "$listApi/items?$select" |
                    Where-Object HasUniqueRoleAssignments |
                    ForEach-Object {
                        $scope = $isLibrary ? 'File' : 'Item'
                        if ($_.FileSystemObjectType -eq 1) {
                            $scope = 'Folder'
                        }
                        Get-MttGrant $scope ($root + $_.FileRef) `
                            "$listApi/items($($_.Id))"
                    }
            }
            catch {
                $reason = $_.Exception.Message
                Write-Warning "Skipped $($list.Title): $reason"
            }
        }
    }
}
