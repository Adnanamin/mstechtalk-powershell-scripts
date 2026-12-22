#Requires -Version 7.4
#Requires -Modules PnP.PowerShell

function Get-MttHiddenList {
    <#
    .SYNOPSIS
        Lists the hidden lists and libraries on a SharePoint Online site.
    .DESCRIPTION
        Returns every list and library on a site whose Hidden property is true, filtered on the
        server. Hidden lists don't show in Site contents. Most are system lists that SharePoint
        creates itself (User Information List, Style Library, form templates); others were hidden
        on purpose by an owner, an app or a script. Use -ExcludeSystemList to see only those.
        Read-only: it changes nothing.
    .PARAMETER SiteUrl
        Site (web) to check. Accepts pipeline input, for example from Get-PnPTenantSite or Get-MttSite.
    .PARAMETER ExcludeSystemList
        Leave out lists SharePoint marks as system lists or catalogs.
    .EXAMPLE
        Get-MttHiddenList -SiteUrl https://contoso.sharepoint.com/sites/Projects
    .EXAMPLE
        Get-MttHiddenList -SiteUrl https://contoso.sharepoint.com/sites/Projects -ExcludeSystemList
    .EXAMPLE
        Get-PnPTenantSite | Get-MttHiddenList -ExcludeSystemList | Export-Csv .\HiddenLists.csv -NoTypeInformation -Encoding UTF8
    .OUTPUTS
        MSTechTalk.HiddenList
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      PnP.PowerShell 3.x
        Requires:    PnP
        Permissions: Delegated SharePoint AllSites.Read on your own Entra app; read access to each site;
                     SharePoint Administrator role to list sites with Get-PnPTenantSite
        Level:       Site
        Tested:      19 Dec 2026, PnP.PowerShell 3.5.0 on PowerShell 7.6.11 (MST demo tenant root site: 35 hidden lists, all system lists)
    .LINK
        https://mstechtalk.com/get-list-hidden-lists-sharepoint-site/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.HiddenList')]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('Url')]
        [string]$SiteUrl,

        [switch]$ExcludeSystemList
    )

    begin {
        try {
            $null = Get-PnPConnection -ErrorAction Stop
        }
        catch {
            throw 'Get-MttHiddenList needs a PnP PowerShell connection. Run: Connect-PnPOnline -Url https://contoso.sharepoint.com -Interactive -ClientId <your app id>'
        }
        $select = 'Id,Title,BaseTemplate,BaseType,ItemCount,Created,LastItemUserModifiedDate,IsSystemList,IsCatalog,RootFolder/ServerRelativeUrl'
    }

    process {
        $SiteUrl = $SiteUrl.TrimEnd('/')
        Write-Verbose "Checking $SiteUrl"
        try {
            $uri = "$SiteUrl/_api/web/lists?`$select=$select&`$expand=RootFolder&`$filter=Hidden eq true&`$top=5000"
            $lists = (Invoke-PnPSPRestMethod -Url $uri -ErrorAction Stop).value
        }
        catch {
            Write-Warning "Skipped $SiteUrl : $($_.Exception.Message)"
            return
        }

        foreach ($list in $lists) {
            if ($ExcludeSystemList -and ($list.IsSystemList -or $list.IsCatalog)) { continue }
            [PSCustomObject]@{
                PSTypeName               = 'MSTechTalk.HiddenList'
                SiteUrl                  = $SiteUrl
                Title                    = $list.Title
                ListUrl                  = $list.RootFolder.ServerRelativeUrl
                BaseTemplate             = [int]$list.BaseTemplate
                ItemCount                = [int]$list.ItemCount
                IsSystemList             = [bool]$list.IsSystemList
                IsCatalog                = [bool]$list.IsCatalog
                Created                  = [datetime]$list.Created
                LastItemUserModifiedDate = [datetime]$list.LastItemUserModifiedDate
                ListId                   = [guid]$list.Id
            }
        }
    }
}
