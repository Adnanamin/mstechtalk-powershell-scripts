#Requires -Version 5.1

function Get-MttRestrictedSearchSite {
    <#
    .SYNOPSIS
        Shows which SharePoint sites are on the Restricted SharePoint Search allow list, and which ones can appear in search and Copilot when it retires.
    .DESCRIPTION
        Returns one row per site. OpensAtRetirement is True for a site that is not on the allow list and doesn't
        have Restricted Content Discovery on, so its content can be found in organization-wide search and Copilot
        (by people who have permission) after Restricted SharePoint Search stops on 31 January 2027.

        Sites that belong to a hub on the allow list count as allowed, the same way the feature works.

        The function is read-only. It doesn't connect and doesn't export: sign in with Connect-SPOService first,
        and pipe the result to Export-Csv.

        In PowerShell 7, load the SharePoint Online Management Shell with
        Import-Module Microsoft.Online.SharePoint.PowerShell -UseWindowsPowerShell before you connect.
    .PARAMETER SiteUrl
        Site to report on. Accepts pipeline input from Get-SPOSite or Get-MttSite.
    .PARAMETER AllowList
        Site URLs to use as the allow list, for example from a CSV file you saved earlier. Without it, the function
        reads the allow list from the tenant. Use it after 28 February 2027, when Microsoft retires those cmdlets.
    .EXAMPLE
        Get-MttRestrictedSearchSite -SiteUrl https://contoso.sharepoint.com/sites/Projects

        One site.
    .EXAMPLE
        Get-SPOSite -Limit All | Get-MttRestrictedSearchSite | Export-Csv .\RestrictedSearchSites.csv -NoTypeInformation -Encoding UTF8

        Every site, saved as a CSV file.
    .EXAMPLE
        Get-SPOSite -Limit All | Get-MttRestrictedSearchSite -AllowList (Import-Csv .\AllowList.csv).Url | Where-Object OpensAtRetirement

        Only the sites to review, compared with an allow list you saved before.
    .OUTPUTS
        MSTechTalk.RestrictedSearchSite

        SiteUrl                     Site URL
        Title                       Site title
        AllowedBy                   AllowList, Hub or NotAllowed
        RestrictedContentDiscovery  True when the site is already hidden from organization-wide search and Copilot
        OpensAtRetirement           True when the site is not allowed today and not hidden
        SharingCapability           External sharing setting of the site
        LastContentModified         Date of the last content change
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      Microsoft.Online.SharePoint.PowerShell (SharePoint Online Management Shell)
        Requires:    SPO (one Get-SPOSite call per site)
        Permissions: SharePoint Administrator
        Level:       Site, Tenant (through the pipeline)
        Tested:      1 January 2027, 154 sites, Windows PowerShell 5.1
        No #Requires -Modules line: in PowerShell 7 that line would load the module without
        -UseWindowsPowerShell, so the function checks for it in begin instead.
    .LINK
        https://mstechtalk.com/restricted-sharepoint-search-retirement/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.RestrictedSearchSite')]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('Url')]
        [string]$SiteUrl,

        [string[]]$AllowList
    )

    begin {
        $connectHint = 'Connect-SPOService -Url https://<tenant>-admin.sharepoint.com'
        if (-not (Get-Command Get-SPOHubSite -ErrorAction SilentlyContinue)) {
            throw "Get-MttRestrictedSearchSite needs the SharePoint Online Management Shell. In PowerShell 7 run: Import-Module Microsoft.Online.SharePoint.PowerShell -UseWindowsPowerShell, then $connectHint"
        }
        try {
            $hubs = @(Get-SPOHubSite -ErrorAction Stop -Verbose:$false)
        }
        catch {
            throw "Get-MttRestrictedSearchSite could not read the hub sites. Check the connection: $connectHint. Error: $($_.Exception.Message)"
        }

        if (-not $PSBoundParameters.ContainsKey('AllowList')) {
            try {
                # The cmdlet returns text, also for an empty list, so keep only the URLs
                $text = Get-SPOTenantRestrictedSearchAllowedList -ErrorAction Stop -Verbose:$false | Out-String -Width 4096
                $AllowList = @([regex]::Matches($text, 'https://[^\s,;"]+') | ForEach-Object { $_.Value })
            }
            catch {
                throw "Get-MttRestrictedSearchSite could not read the allow list. Pass a saved list with -AllowList. Error: $($_.Exception.Message)"
            }
        }

        # Compare URLs without the trailing slash and letter case
        $allowed = @{}
        foreach ($url in $AllowList) {
            if ($url) { $allowed[$url.Trim().TrimEnd('/').ToLowerInvariant()] = $true }
        }
        $allowedHubs = @{}
        foreach ($hub in $hubs) {
            if ($allowed.ContainsKey("$($hub.SiteUrl)".TrimEnd('/').ToLowerInvariant())) { $allowedHubs["$($hub.ID)"] = $true }
        }
        Write-Verbose "Allow list: $($allowed.Count) sites, $($allowedHubs.Count) of them hubs"
    }

    process {
        try {
            # -Identity is needed: some properties are not filled when -Limit or -Filter is used
            $site = Get-SPOSite -Identity $SiteUrl -ErrorAction Stop -Verbose:$false
        }
        catch {
            Write-Warning "Skipped ${SiteUrl}: $($_.Exception.Message)"
            return
        }

        $allowedBy = if ($allowed.ContainsKey("$($site.Url)".TrimEnd('/').ToLowerInvariant())) { 'AllowList' }
        elseif ($allowedHubs.ContainsKey("$($site.HubSiteId)")) { 'Hub' }
        else { 'NotAllowed' }
        $hidden = "$($site.RestrictContentOrgWideSearch)" -eq 'True'

        [PSCustomObject]@{
            PSTypeName                 = 'MSTechTalk.RestrictedSearchSite'
            SiteUrl                    = "$($site.Url)"
            Title                      = "$($site.Title)"
            AllowedBy                  = $allowedBy
            RestrictedContentDiscovery = $hidden
            OpensAtRetirement          = $allowedBy -eq 'NotAllowed' -and -not $hidden
            SharingCapability          = "$($site.SharingCapability)"
            LastContentModified        = [datetime]$site.LastContentModifiedDate
        }
    }
}
