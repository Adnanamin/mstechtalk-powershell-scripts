#Requires -Version 7.4
#Requires -Modules PnP.PowerShell

function Get-MttLibrarySize {
    <#
    .SYNOPSIS
        Shows the size of every document library on a SharePoint Online site, the same numbers as Storage Metrics.
    .DESCRIPTION
        Returns one row per document library with its total size (current files plus version history),
        file count and last modified date, from Get-PnPFolderStorageMetric. These are the numbers the
        Storage Metrics page (/_layouts/15/storman.aspx) shows. Hidden and system libraries are left out
        unless you use -IncludeHidden. Read-only: it changes nothing.
    .PARAMETER SiteUrl
        Site (web) to check. Accepts pipeline input, for example from Get-PnPTenantSite or Get-MttSite.
    .PARAMETER IncludeHidden
        Also return hidden libraries such as Form Templates and Style Library.
    .EXAMPLE
        Get-MttLibrarySize -SiteUrl https://contoso.sharepoint.com/sites/Projects | Sort-Object TotalSizeMB -Descending
    .EXAMPLE
        Get-PnPTenantSite | Get-MttLibrarySize | Export-Csv .\LibrarySizes.csv -NoTypeInformation -Encoding UTF8
    .OUTPUTS
        MSTechTalk.LibrarySize
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      PnP.PowerShell 3.x
        Requires:    PnP
        Permissions: Delegated SharePoint AllSites.Read on your own Entra app; read access to each site;
                     SharePoint Administrator role to list sites with Get-PnPTenantSite
        Level:       Site
        Tested:      23 Dec 2026, PnP.PowerShell 3.5.0 on PowerShell 7.6.11 (my tenant: Software Library 1,393 MB, same as Storage Metrics)
    .LINK
        https://mstechtalk.com/sharepoint-storage-matrics-check-size-document-library/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.LibrarySize')]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('Url')]
        [string]$SiteUrl,

        [switch]$IncludeHidden
    )

    begin {
        try {
            $current = Get-PnPConnection -ErrorAction Stop
        }
        catch {
            throw 'Get-MttLibrarySize needs a PnP PowerShell connection. Run: Connect-PnPOnline -Url https://contoso.sharepoint.com -Interactive -ClientId <your app id>'
        }
    }

    process {
        $SiteUrl = $SiteUrl.TrimEnd('/')
        Write-Verbose "Checking $SiteUrl"
        # Reuse the current connection for its own site; open a connection (same app, cached sign-in) for other sites.
        if ($SiteUrl -eq $current.Url.TrimEnd('/')) { $conn = $current }
        else {
            try { $conn = Connect-PnPOnline -Url $SiteUrl -ClientId $current.ClientId -Interactive -ReturnConnection -ErrorAction Stop }
            catch { Write-Warning "Skipped $SiteUrl : $($_.Exception.Message)"; return }
        }
        try {
            $libraries = Get-PnPList -Connection $conn -Includes RootFolder.ServerRelativeUrl, Hidden, IsSystemList -ErrorAction Stop |
                Where-Object { $_.BaseType -eq 'DocumentLibrary' }
        }
        catch {
            Write-Warning "Skipped $SiteUrl : $($_.Exception.Message)"
            return
        }

        foreach ($library in $libraries) {
            if (-not $IncludeHidden -and ($library.Hidden -or $library.IsSystemList)) { continue }
            try {
                $m = Get-PnPFolderStorageMetric -List $library -Connection $conn -ErrorAction Stop
            }
            catch {
                Write-Warning "Skipped $($library.Title) on $SiteUrl : $($_.Exception.Message)"
                continue
            }
            [PSCustomObject]@{
                PSTypeName     = 'MSTechTalk.LibrarySize'
                SiteUrl        = $SiteUrl
                Title          = $library.Title
                LibraryUrl     = $library.RootFolder.ServerRelativeUrl
                TotalSizeMB    = [math]::Round($m.TotalSize / 1MB, 1)
                TotalFileCount = $m.TotalFileCount
                LastModified   = $m.LastModified
                Hidden         = $library.Hidden
            }
        }
    }
}
