#Requires -Version 7.4
#Requires -Modules PnP.PowerShell

function Get-MttExternalSharingReport {
    <#
    .SYNOPSIS
        Reports what a SharePoint site shares outside your organization.
    .DESCRIPTION
        Returns one row per external share on a site: Anyone links,
        Specific people links sent to guests, and guests given access
        directly or through a SharePoint group. Each link row shows who
        created it, when, its permission and its expiry date.

        The function is read-only. It doesn't connect and doesn't export:
        sign in with Connect-PnPOnline first, and pipe to Export-Csv.

        Guests inside Microsoft 365 group membership are not listed.
        Subsites and hidden lists are left out.
    .PARAMETER SiteUrl
        Site to report on. It must be the site the current PnP connection is
        signed in to. Accepts pipeline input.
    .EXAMPLE
        $site = 'https://contoso.sharepoint.com/sites/Extranet'
        $site | Get-MttExternalSharingReport

        Lists every external share on the site.
    .EXAMPLE
        $site | Get-MttExternalSharingReport |
            Export-Csv .\ExternalSharing.csv -Encoding utf8BOM

        Saves the report as a CSV that opens cleanly in Excel.
    .OUTPUTS
        MSTechTalk.ExternalSharingReport

        SiteUrl         Site the row belongs to
        Scope           Site, Library, List, Folder, File or Item
        ObjectUrl       Address of the shared object
        ShareType       Anyone link, Specific people link or Guest
        SharedWith      Guest email, or "Anyone with the link"
        Role            View, Edit, or the permission levels
        Expires         Link expiry date, empty when it never expires
        CreatedBy       Who created the link
        Created         When the link was created
        GrantedThrough  Link, Direct, or the SharePoint group
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      PnP.PowerShell 3.x
        Requires:    PnP
        Permissions: Site collection admin on the site; your own Entra app
                     registration for Connect-PnPOnline
        Level:       Site, Library, Item
        Tested:      21 December 2026 in my tenant
                     (PowerShell 7.6.11, PnP.PowerShell 3.5.0)
    .LINK
        https://mstechtalk.com/sharepoint-external-sharing-report/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.ExternalSharingReport')]
    param(
        [Parameter(Mandatory, ValueFromPipeline,
            ValueFromPipelineByPropertyName)]
        [Alias('Url')]
        [string]$SiteUrl
    )

    begin {
        try { $null = Get-PnPConnection -ErrorAction Stop }
        catch { throw 'Not connected. Run Connect-PnPOnline first.' }

        # Call one REST address, wait and retry when throttled
        function Invoke-MttRest([string]$Url, $Body) {
            $call = @{ Url = $Url; ErrorAction = 'Stop' }
            if ($Body) { $call.Method = 'Post'; $call.Content = $Body }
            for ($try = 1; ; $try++) {
                try { return Invoke-PnPSPRestMethod @call }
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
                $page = Invoke-MttRest $Url
                $page.value
                $Url = $page.'odata.nextLink'
            }
        }

        function Test-MttGuest($User) {
            "$($User.LoginName)" -match '#ext#|urn%3aspo%3aguest' -or
                $User.IsShareByEmailGuestUser
        }

        function New-MttRow {
            param($Scope, $Url, $Type, $With, $Role,
                $Expires, $By, $Created, $Through)
            [PSCustomObject]@{
                PSTypeName     = 'MSTechTalk.ExternalSharingReport'
                SiteUrl        = $site
                Scope          = $Scope
                ObjectUrl      = $Url
                ShareType      = $Type
                SharedWith     = $With
                Role           = $Role
                Expires        = $Expires
                CreatedBy      = $By
                Created        = $Created
                GrantedThrough = $Through
            }
        }

        # Guests granted access on a site, library or list
        function Get-MttGuestGrant($Scope, $Url, $Api) {
            $query = '$expand=Member,RoleDefinitionBindings'
            foreach ($a in Get-MttPage "$Api/roleassignments?$query") {
                $role = @($a.RoleDefinitionBindings.Name |
                    Where-Object { $_ -notlike '*Limited Access*' }) -join '; '
                $m = $a.Member
                if (-not $role -or $m.Title -like 'SharingLinks.*') {
                    continue
                }
                if ($m.PrincipalType -eq 1 -and (Test-MttGuest $m)) {
                    New-MttRow $Scope $Url 'Guest' $m.Email $role `
                        -Through 'Direct'
                    continue
                }
                if ($m.PrincipalType -ne 8) { continue }

                if (-not $members.ContainsKey($m.Id)) {
                    $usersUrl = "$webApi/sitegroups($($m.Id))/users"
                    $members[$m.Id] = @(Get-MttPage $usersUrl)
                }
                foreach ($user in $members[$m.Id]) {
                    if (-not (Test-MttGuest $user)) { continue }
                    New-MttRow $Scope $Url 'Guest' $user.Email $role `
                        -Through $m.Title
                }
            }
        }

        # Links and direct guest grants on one folder, file or item
        function Get-MttItemShare($Scope, $Url, $Api) {
            $body = @{ request = @{
                    maxPrincipalsToReturn  = 100
                    maxLinkMembersToReturn = 100
                } }
            $info = Invoke-MttRest ("$Api/GetSharingInformation" +
                '?$expand=permissionsInformation') $body
            $perm = $info.permissionsInformation

            foreach ($link in $perm.links) {
                $d = $link.linkDetails
                # Scope -1 is a link type the item offers, not a link
                if (-not $d.ShareId -or $d.Scope -eq -1) { continue }
                $role = $d.IsEditLink ? 'Edit' : 'View'
                $expires = $d.Expiration ? ([datetime]$d.Expiration) : $null
                $by = $d.CreatedBy.email
                $created = [datetime]$d.Created

                if ($d.AllowsAnonymousAccess) {
                    New-MttRow $Scope $Url 'Anyone link' `
                        'Anyone with the link' $role $expires $by $created `
                        'Link'
                    continue
                }
                foreach ($m in $link.linkMembers) {
                    if (-not $m.isExternal) { continue }
                    $with = $m.email ? $m.email : $m.name
                    New-MttRow $Scope $Url 'Specific people link' $with `
                        $role $expires $by $created 'Link'
                }
            }

            foreach ($p in $perm.principals) {
                $who = $p.principal
                if ($p.isInherited -or -not $who.isExternal) { continue }
                $role = switch ($p.role) {
                    1 { 'View' } 2 { 'Edit' } 3 { 'Owner' }
                    default { "$_" }
                }
                $with = $who.email ? $who.email : $who.name
                New-MttRow $Scope $Url 'Guest' $with $role `
                    -Through 'Direct'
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
            Get-MttGuestGrant 'Site' $site $webApi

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
                    Get-MttGuestGrant $scope $url $listApi
                }

                # Sharing breaks inheritance, so only unique items count.
                # 500 items per call keeps large lists under the limit.
                $select = '$select=Id,FileRef,FileSystemObjectType,' +
                    'HasUniqueRoleAssignments&$top=500'
                Get-MttPage "$listApi/items?$select" |
                    Where-Object HasUniqueRoleAssignments |
                    ForEach-Object {
                        $scope = $isLibrary ? 'File' : 'Item'
                        if ($_.FileSystemObjectType -eq 1) {
                            $scope = 'Folder'
                        }
                        Get-MttItemShare $scope ($root + $_.FileRef) `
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
