#Requires -Version 5.1

function Get-MttDefaultSharingLink {
    <#
    .SYNOPSIS
        Shows which sharing link is selected by default on a SharePoint or OneDrive site, and where the setting comes from.
    .DESCRIPTION
        Returns one row per site with the default link type and permission, and whether they are set on the site
        or taken from the organization. DefaultsToAnyone is True only when the default is Anyone and the site
        also allows Anyone links, so you can filter for the sites to fix first.

        The function is read-only. It doesn't connect and doesn't export: sign in with Connect-SPOService first,
        and pipe the result to Export-Csv.

        In PowerShell 7, load the SharePoint Online Management Shell with
        Import-Module Microsoft.Online.SharePoint.PowerShell -UseWindowsPowerShell before you connect.
    .PARAMETER SiteUrl
        Site to report on. Accepts pipeline input from Get-SPOSite or Get-MttSite.
    .EXAMPLE
        Get-MttDefaultSharingLink -SiteUrl https://contoso.sharepoint.com/sites/Projects

        One site.
    .EXAMPLE
        Get-SPOSite -Limit All | Get-MttDefaultSharingLink | Export-Csv .\DefaultSharingLinks.csv -NoTypeInformation -Encoding UTF8

        Every site, saved as a CSV file. Add -IncludePersonalSite $true to Get-SPOSite for OneDrive.
    .EXAMPLE
        Get-SPOSite -Limit All | Get-MttDefaultSharingLink | Where-Object DefaultsToAnyone

        Only the sites where the Share dialog starts with an Anyone link.
    .OUTPUTS
        MSTechTalk.DefaultSharingLink

        SiteUrl            Site URL
        Title              Site title
        SharingCapability  External sharing setting of the site
        LinkType           Anyone, Organization, SpecificPeople, ExistingAccess or WidestAllowed
        LinkTypeFrom       Site or Organization
        LinkPermission     View, Edit or another role
        PermissionFrom     Site or Organization
        DefaultsToAnyone   True when the default is Anyone and the site allows Anyone links
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      Microsoft.Online.SharePoint.PowerShell (SharePoint Online Management Shell)
        Requires:    SPO (one Get-SPOTenant call, then one Get-SPOSite call per site)
        Permissions: SharePoint Administrator
        Level:       Site, Tenant (through the pipeline)
        Tested:      31 December 2026 on the author's tenant (Windows PowerShell 5.1, SPO module 16.0.27814.12015):
                     154 sites in 104 seconds. OneDrive sites and PowerShell 7 not tested yet
        No #Requires -Modules line: in PowerShell 7 that line would load the module without
        -UseWindowsPowerShell, so the function checks for it in begin instead.
    .LINK
        https://mstechtalk.com/change-default-sharing-link-sharepoint-onedrive/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.DefaultSharingLink')]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('Url')]
        [string]$SiteUrl
    )

    begin {
        $connectHint = 'Connect-SPOService -Url https://<tenant>-admin.sharepoint.com'
        if (-not (Get-Command Get-SPOTenant -ErrorAction SilentlyContinue)) {
            throw "Get-MttDefaultSharingLink needs the SharePoint Online Management Shell. In PowerShell 7 run: Import-Module Microsoft.Online.SharePoint.PowerShell -UseWindowsPowerShell, then $connectHint"
        }
        try {
            $tenant = Get-SPOTenant -ErrorAction Stop -Verbose:$false
        }
        catch {
            throw "Get-MttDefaultSharingLink needs a SharePoint Online Management Shell connection. Run: $connectHint"
        }

        # The older setting uses other names than the newer one, so return one set of names
        $typeNames = @{ AnonymousAccess = 'Anyone'; Internal = 'Organization'; Direct = 'SpecificPeople' }

        # Returns the link type set on this object, or nothing when it is not set
        function Get-LinkType {
            param($Source, [string]$ExistingAccess, [string]$Scope, [string]$Type)
            if ("$($Source.$ExistingAccess)" -eq 'True') { return 'ExistingAccess' }
            $value = "$($Source.$Scope)"
            if ($value -and $value -ne 'Uninitialized') { return $value }
            $value = "$($Source.$Type)"
            if ($value -and $value -ne 'None') { return $typeNames[$value] }
        }

        function Get-LinkRole {
            param($Source, [string]$Role, [string]$Permission)
            foreach ($name in $Role, $Permission) {
                $value = "$($Source.$name)"
                if ($value -and $value -ne 'None') { return $value }
            }
        }
    }

    process {
        try {
            $site = Get-SPOSite -Identity $SiteUrl -ErrorAction Stop -Verbose:$false
        }
        catch {
            Write-Warning "Skipped ${SiteUrl}: $($_.Exception.Message)"
            return
        }

        # SharePoint and OneDrive have separate organization settings in the newer parameters
        $prefix = if ($SiteUrl -match '-my\.sharepoint\.[^/]+/personal/') { 'OneDrive' } else { 'Core' }

        $typeFrom = 'Site'
        $type = Get-LinkType $site 'DefaultLinkToExistingAccess' 'DefaultShareLinkScope' 'DefaultSharingLinkType'
        if (-not $type) {
            $typeFrom = 'Organization'
            $type = Get-LinkType $tenant "${prefix}DefaultLinkToExistingAccess" "${prefix}DefaultShareLinkScope" 'DefaultSharingLinkType'
            if (-not $type) { $type = 'WidestAllowed' }
        }

        $roleFrom = 'Site'
        $role = Get-LinkRole $site 'DefaultShareLinkRole' 'DefaultLinkPermission'
        if (-not $role) {
            $roleFrom = 'Organization'
            $role = Get-LinkRole $tenant "${prefix}DefaultShareLinkRole" 'DefaultLinkPermission'
        }

        [PSCustomObject]@{
            PSTypeName        = 'MSTechTalk.DefaultSharingLink'
            SiteUrl           = "$($site.Url)"
            Title             = "$($site.Title)"
            SharingCapability = "$($site.SharingCapability)"
            LinkType          = $type
            LinkTypeFrom      = $typeFrom
            LinkPermission    = $role
            PermissionFrom    = $roleFrom
            DefaultsToAnyone  = $type -in 'Anyone', 'WidestAllowed' -and "$($site.SharingCapability)" -eq 'ExternalUserAndGuestSharing'
        }
    }
}
