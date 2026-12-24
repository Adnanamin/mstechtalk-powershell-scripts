#Requires -Modules Microsoft.Online.SharePoint.PowerShell

function Get-MttVersionStorageReport {
    <#
    .SYNOPSIS
        Reports version history limits and storage for
        SharePoint Online sites and their libraries.
    .DESCRIPTION
        For each site, the function reads the site's version
        history limits, how many versions it holds and how much
        storage they use, and the limits on the libraries you
        name. Next to the organization default, it shows
        which sites keep 500 versions of every file and
        which ones trim.
        Read only: it changes nothing.

        Sign in with Connect-SPOService before you run it.
    .PARAMETER SiteUrl
        One or more site URLs. Accepts pipeline input,
        including objects from Get-SPOSite.
    .PARAMETER Library
        Library titles to check on each site.
        Default: Documents.
    .EXAMPLE
        Get-SPOSite -Limit All |
            Get-MttVersionStorageReport |
            Export-Csv .\version-limits.csv -NoTypeInformation
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Requires:    SPO Management Shell
        Permissions: SharePoint Administrator
        Level:       Site and library
        Tested:      22 Dec 2026 in my tenant
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline,
            ValueFromPipelineByPropertyName)]
        [Alias('Url')]
        [string[]]$SiteUrl,

        [string[]]$Library = @('Documents')
    )

    begin {
        try { $tenant = Get-SPOTenant -ErrorAction Stop }
        catch {
            throw 'Not connected. Run Connect-SPOService first.'
        }

        # Turns trim settings into one readable label
        function Get-LimitLabel($Auto, $Major, $Days) {
            if ($Auto) { return 'Automatic' }
            if ($null -eq $Major) { return 'Unknown' }
            if ($Days -gt 0) {
                return "Manual: $Major versions, $Days days"
            }
            "Manual: $Major versions, never expire"
        }

        $orgLimit = Get-LimitLabel `
            $tenant.EnableAutoExpirationVersionTrim `
            $tenant.MajorVersionLimit `
            $tenant.ExpireVersionsAfterDays
        Write-Verbose "Organization default: $orgLimit"
    }

    process {
        foreach ($url in $SiteUrl) {
            try {
                $site = Get-SPOSite -Identity $url `
                    -ErrorAction Stop
            }
            catch {
                $msg = $_.Exception.Message
                Write-Warning "Skipped $url : $msg"
                continue
            }

            $siteLimit = Get-LimitLabel `
                $site.EnableAutoExpirationVersionTrim `
                $site.MajorVersionLimit `
                $site.ExpireVersionsAfterDays
            if ($site.InheritVersionPolicyFromTenant) {
                $siteLimit = 'Organization'
            }

            # Version storage, in MB, and its share of the site
            $verMB = [math]::Round($site.VersionSize / 1MB, 1)
            $share = if ($site.StorageUsageCurrent -gt 0) {
                [math]::Round(
                    100 * $verMB / $site.StorageUsageCurrent, 1)
            } else { 0 }

            foreach ($lib in $Library) {
                $libLimit = 'Library not found'
                try {
                    $pol = Get-SPOListVersionPolicy -Site $url `
                        -List $lib -ErrorAction Stop
                    $libLimit = Get-LimitLabel `
                        $pol.EnableAutoExpirationVersionTrim `
                        $pol.MajorVersionLimit `
                        $pol.ExpireVersionsAfterDays
                }
                catch {
                    $msg = $_.Exception.Message
                    Write-Verbose "$url / $lib : $msg"
                }

                [pscustomobject]@{
                    SiteUrl        = $site.Url
                    StorageUsedMB  = $site.StorageUsageCurrent
                    VersionCount   = $site.VersionCount
                    VersionMB      = $verMB
                    VersionPercent = $share
                    OrgDefault     = $orgLimit
                    SiteLimit      = $siteLimit
                    Library        = $lib
                    LibraryLimit   = $libLimit
                }
            }
        }
    }
}
