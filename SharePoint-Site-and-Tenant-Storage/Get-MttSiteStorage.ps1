#Requires -Version 5.1

function Get-MttSiteStorage {
    <#
    .SYNOPSIS
        Lists SharePoint sites by the storage they use, largest
        first, with quota use, share of the tenant storage and
        the last content change.
    .DESCRIPTION
        Reads every site in the tenant with Get-SPOSite, or only
        the sites you give it, and returns them sorted by storage
        used. Big sites with a high DaysSinceLastChange are
        archive candidates. TenantSharePct shows how much of the
        organization's SharePoint storage each site takes.

        Read only. It doesn't connect and doesn't export: sign in
        with Connect-SPOService first and pipe to Export-Csv.
        In PowerShell 7, run Import-Module
        Microsoft.Online.SharePoint.PowerShell before you connect.
    .PARAMETER SiteUrl
        One or more sites to report on. Accepts pipeline input.
        Leave it out to report on every site in the tenant.
    .PARAMETER Top
        Return only this many sites, the largest first.
    .PARAMETER IncludeOneDrive
        Also include OneDrive accounts when reading all sites.
    .EXAMPLE
        Get-MttSiteStorage -Top 25
    .EXAMPLE
        Get-MttSiteStorage |
            Export-Csv .\SiteStorage.csv -NoTypeInformation
    .EXAMPLE
        Get-MttSiteStorage | Where-Object {
            $_.StorageUsedGB -gt 100 -and
            $_.DaysSinceLastChange -gt 365 }
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Requires:    SharePoint Online Management Shell
        Permissions: SharePoint Administrator
        Level:       Tenant, Site
        Version:     2.0 (adds TenantSharePct, -IncludeOneDrive)
        Tested:      22 Dec 2026 in my tenant
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.SiteStorage')]
    param(
        [Parameter(ValueFromPipeline,
            ValueFromPipelineByPropertyName)]
        [Alias('Url')]
        [string[]]$SiteUrl,

        [ValidateRange(1, 1000000)]
        [int]$Top,

        [switch]$IncludeOneDrive
    )

    begin {
        if (-not (Get-Command Get-SPOSite -EA SilentlyContinue)) {
            throw ('Load the SharePoint Online Management ' +
                'Shell first: Import-Module ' +
                'Microsoft.Online.SharePoint.PowerShell')
        }
        try { $tenant = Get-SPOTenant -ErrorAction Stop }
        catch {
            throw 'Not connected. Run Connect-SPOService first.'
        }
        # Organization storage, in MB
        $poolMB = [double]$tenant.StorageQuota
        $sites = New-Object System.Collections.ArrayList
        $checkedAny = $false
    }

    process {
        foreach ($url in $SiteUrl) {
            if (-not $url) { continue }
            $checkedAny = $true
            try {
                $s = Get-SPOSite -Identity $url.TrimEnd('/') `
                    -ErrorAction Stop
                $null = $sites.Add($s)
            }
            catch {
                $msg = $_.Exception.Message
                Write-Warning "Skipped ${url}: $msg"
            }
        }
    }

    end {
        if (-not $checkedAny) {
            # -IncludePersonalSite takes $true or $false here
            $all = Get-SPOSite -Limit All `
                -IncludePersonalSite $IncludeOneDrive.IsPresent
            foreach ($s in $all) { $null = $sites.Add($s) }
        }

        # StorageUsageCurrent and StorageQuota are in MB
        $totalMB = ($sites |
            Measure-Object StorageUsageCurrent -Sum).Sum
        $msg = 'Sites: {0}. Used: {1:N1} GB of {2:N1} GB' -f
            $sites.Count, ($totalMB / 1KB), ($poolMB / 1KB)
        Write-Verbose $msg

        $sorted = $sites |
            Sort-Object { [double]$_.StorageUsageCurrent } `
                -Descending
        if ($Top) {
            $sorted = $sorted | Select-Object -First $Top
        }

        $now = Get-Date
        foreach ($site in $sorted) {
            $usedMB = [double]$site.StorageUsageCurrent
            $quotaMB = [double]$site.StorageQuota
            $modified = $site.LastContentModifiedDate
            $days = $null
            if ($modified -gt [datetime]'1900-01-01') {
                $days = [int]($now - $modified).TotalDays
            }
            $pct = $null
            if ($quotaMB -gt 0) {
                $pct = [math]::Round($usedMB / $quotaMB * 100, 1)
            }
            $share = $null
            if ($poolMB -gt 0) {
                $share = [math]::Round($usedMB / $poolMB * 100, 2)
            }

            [PSCustomObject]@{
                PSTypeName          = 'MSTechTalk.SiteStorage'
                SiteUrl             = "$($site.Url)"
                Title               = "$($site.Title)"
                Template            = "$($site.Template)"
                StorageUsedGB       = [math]::Round(
                    $usedMB / 1KB, 2)
                StorageQuotaGB      = [math]::Round(
                    $quotaMB / 1KB, 2)
                PercentUsed         = $pct
                TenantSharePct      = $share
                LastContentModified = $modified
                DaysSinceLastChange = $days
            }
        }
    }
}
