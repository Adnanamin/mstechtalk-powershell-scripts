#Requires -Version 7.4
#Requires -Modules PnP.PowerShell

function Get-MttListItemCount {
    <#
    .SYNOPSIS
        Lists the item count of every list and library on a SharePoint Online site.
    .DESCRIPTION
        Returns one row per list with its ItemCount, the same number List.ItemCount gives in CSOM.
        ItemCount includes folders and isn't security trimmed, so it can be higher than the number
        of items a user sees. Lists over the 5,000-item list view threshold are flagged.
        Hidden lists are left out unless you use -IncludeHidden. Read-only: it changes nothing.
    .PARAMETER SiteUrl
        Site (web) to check. Accepts pipeline input, for example from Get-PnPTenantSite or Get-MttSite.
    .PARAMETER IncludeHidden
        Also return hidden lists (most are system lists).
    .PARAMETER MinimumItemCount
        Only return lists with at least this many items. Defaults to 0.
    .EXAMPLE
        Get-MttListItemCount -SiteUrl https://contoso.sharepoint.com/sites/Projects | Sort-Object ItemCount -Descending
    .EXAMPLE
        Get-MttListItemCount -SiteUrl https://contoso.sharepoint.com/sites/Projects -MinimumItemCount 5000
    .EXAMPLE
        Get-PnPTenantSite | Get-MttListItemCount -MinimumItemCount 5000 | Export-Csv .\LargeLists.csv -NoTypeInformation -Encoding UTF8
    .OUTPUTS
        MSTechTalk.ListItemCount
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      PnP.PowerShell 3.x
        Requires:    PnP
        Permissions: Delegated SharePoint AllSites.Read on your own Entra app; read access to each site;
                     SharePoint Administrator role to list sites with Get-PnPTenantSite
        Level:       Site
        Tested:      22 Dec 2026, PnP.PowerShell 3.5.0 on PowerShell 7.6.11 (MST demo tenant root site: 29 visible lists)
    .LINK
        https://mstechtalk.com/sharepoint-difference-list-items-list-itemcount/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.ListItemCount')]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('Url')]
        [string]$SiteUrl,

        [switch]$IncludeHidden,

        [ValidateRange(0, [int]::MaxValue)]
        [int]$MinimumItemCount = 0
    )

    begin {
        try {
            $null = Get-PnPConnection -ErrorAction Stop
        }
        catch {
            throw 'Get-MttListItemCount needs a PnP PowerShell connection. Run: Connect-PnPOnline -Url https://contoso.sharepoint.com -Interactive -ClientId <your app id>'
        }
        $select = 'Id,Title,BaseType,BaseTemplate,ItemCount,Hidden,IsSystemList,LastItemUserModifiedDate,RootFolder/ServerRelativeUrl'
    }

    process {
        $SiteUrl = $SiteUrl.TrimEnd('/')
        Write-Verbose "Checking $SiteUrl"
        try {
            $uri = "$SiteUrl/_api/web/lists?`$select=$select&`$expand=RootFolder&`$top=5000"
            $lists = (Invoke-PnPSPRestMethod -Url $uri -ErrorAction Stop).value
        }
        catch {
            Write-Warning "Skipped $SiteUrl : $($_.Exception.Message)"
            return
        }

        foreach ($list in $lists) {
            if (-not $IncludeHidden -and $list.Hidden) { continue }
            if ([int]$list.ItemCount -lt $MinimumItemCount) { continue }
            [PSCustomObject]@{
                PSTypeName               = 'MSTechTalk.ListItemCount'
                SiteUrl                  = $SiteUrl
                Title                    = $list.Title
                ListUrl                  = $list.RootFolder.ServerRelativeUrl
                Type                     = if ([int]$list.BaseType -eq 1) { 'Library' } else { 'List' }
                ItemCount                = [int]$list.ItemCount
                OverThreshold            = ([int]$list.ItemCount -gt 5000)
                Hidden                   = [bool]$list.Hidden
                IsSystemList             = [bool]$list.IsSystemList
                LastItemUserModifiedDate = [datetime]$list.LastItemUserModifiedDate
                ListId                   = [guid]$list.Id
            }
        }
    }
}
