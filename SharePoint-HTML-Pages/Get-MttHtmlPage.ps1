#Requires -Version 7.4
#Requires -Modules PnP.PowerShell

function Get-MttHtmlPage {
    <#
    .SYNOPSIS
        Lists the HTML pages in a site's Site Pages library, with publish state, size, author and permissions.
    .DESCRIPTION
        SharePoint can render .html files stored in the Site Pages library as pages (MC1479517). This function
        reports every .html and .htm file in Site Pages on the connected site, so an admin can see who is
        creating HTML pages, which ones are still drafts, which have unique permissions and how large they are.

        Each row also carries HtmlPagesFeature: whether the HtmlPages feature (ID b35f1374-dbc0-454a-973c-2a0ab62d5afa)
        is active on the site, which is how Microsoft says to check the "Allow HTML files" setting with PowerShell.
        A site with the feature off and no HTML files returns one row with PageName empty, so the CSV still shows
        every site that was checked.

        The function is read-only. It doesn't connect and doesn't export: sign in with Connect-PnPOnline first,
        and pipe the result to Export-Csv.
    .PARAMETER SiteUrl
        Site to report on. It must be the site the current PnP connection is signed in to. Accepts pipeline
        input from Get-MttSite.
    .PARAMETER Library
        Title of the pages library. Defaults to "Site Pages".
    .PARAMETER IncludePermission
        Also checks whether each page has unique permissions. Adds one request per page, so it's slower.
    .EXAMPLE
        Get-MttHtmlPage -SiteUrl https://contoso.sharepoint.com/sites/ServiceDesk

        Lists the HTML pages on the Service Desk site.
    .EXAMPLE
        Get-MttHtmlPage -SiteUrl https://contoso.sharepoint.com/sites/ServiceDesk -IncludePermission | Export-Csv .\HtmlPages.csv -NoTypeInformation -Encoding UTF8

        Saves the HTML pages, with a HasUniquePermission column, as a CSV file.
    .OUTPUTS
        MSTechTalk.HtmlPage

        SiteUrl              Site the row belongs to
        HtmlPagesFeature     True when the HtmlPages feature is active on the site
        PageName             File name of the HTML page
        PageUrl              Full URL of the page
        Title                Page title
        Version              Current version label (for example 0.3 or 2.0)
        IsPublished          True when the current version is a major (published) version
        SizeKB               File size of the HTML file in KB (supporting assets in Site Assets are not counted)
        CreatedBy            Display name of the creator
        Created              Created date
        ModifiedBy           Display name of the last editor
        Modified             Modified date
        HasUniquePermission  True or False with -IncludePermission, otherwise empty
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      PnP.PowerShell 3.x
        Requires:    PnP
        Permissions: Read access to the site (site collection admin to report every page); your own Entra app registration for Connect-PnPOnline
        Level:       Site
        Tested:      30 Nov 2026, PowerShell 7.6.10, PnP.PowerShell 3.5.0, MST demo tenant (5 sites)
    .LINK
        https://mstechtalk.com/sharepoint-html-pages-admin-governance-powershell/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.HtmlPage')]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('Url')]
        [string]$SiteUrl,

        [string]$Library = 'Site Pages',

        [switch]$IncludePermission
    )

    begin {
        $connectHint = 'Connect-PnPOnline -Url <site URL> -Interactive -ClientId <your Entra app client ID>'
        try { $connection = Get-PnPConnection -ErrorAction Stop -Verbose:$false } catch { $connection = $null }
        if (-not $connection) {
            throw "Get-MttHtmlPage needs a PnP PowerShell connection. Run: $connectHint"
        }
        $featureId = 'b35f1374-dbc0-454a-973c-2a0ab62d5afa'
    }

    process {
        $site = $SiteUrl.TrimEnd('/')
        $connectedUrl = "$((Get-PnPConnection -Verbose:$false).Url)".TrimEnd('/')
        if ($connectedUrl -ne $site) {
            Write-Warning "Skipped ${site}: the PnP connection is signed in to $connectedUrl. Run: $($connectHint.Replace('<site URL>', $site))"
            return
        }

        # The feature is web-scoped: turning "Allow HTML files" off removes it at web scope (checked on the MST
        # demo tenant, 24 Nov 2026). Site scope is checked too in case Microsoft changes this.
        $featureOn = $false
        foreach ($scope in 'Web', 'Site') {
            try {
                if (Get-PnPFeature -Identity $featureId -Scope $scope -ErrorAction Stop -Verbose:$false) { $featureOn = $true }
            }
            catch { Write-Verbose "Feature check at $scope scope failed: $($_.Exception.Message)" }
        }

        try {
            $list = Get-PnPList -Identity $Library -ErrorAction Stop -Verbose:$false
            if (-not $list) {
                Write-Warning "Skipped ${site}: no library named '$Library'."
                return
            }
            $query = "<View Scope='RecursiveAll'><Query><Where><Or>" +
                "<Eq><FieldRef Name='File_x0020_Type'/><Value Type='Text'>html</Value></Eq>" +
                "<Eq><FieldRef Name='File_x0020_Type'/><Value Type='Text'>htm</Value></Eq>" +
                "</Or></Where></Query><RowLimit Paged='TRUE'>500</RowLimit></View>"
            $items = @(Get-PnPListItem -List $list -Query $query -PageSize 500 -ErrorAction Stop -Verbose:$false)
        }
        catch {
            Write-Warning "Skipped ${site}: $($_.Exception.Message)"
            return
        }

        if ($items.Count -eq 0) {
            [PSCustomObject]@{
                PSTypeName = 'MSTechTalk.HtmlPage'; SiteUrl = $site; HtmlPagesFeature = $featureOn
                PageName = $null; PageUrl = $null; Title = $null; Version = $null; IsPublished = $null
                SizeKB = $null; CreatedBy = $null; Created = $null; ModifiedBy = $null; Modified = $null
                HasUniquePermission = $null
            }
            return
        }

        $root = ([uri]$site).GetLeftPart([UriPartial]::Authority)
        $i = 0
        foreach ($item in $items) {
            $i++
            Write-Progress -Activity "HTML pages on $site" -Status $item['FileLeafRef'] -PercentComplete ($i / $items.Count * 100)
            try {
                $unique = $null
                if ($IncludePermission) {
                    $unique = [bool](Get-PnPProperty -ClientObject $item -Property HasUniqueRoleAssignments -Verbose:$false)
                }
                $version = "$($item['_UIVersionString'])"
                [PSCustomObject]@{
                    PSTypeName          = 'MSTechTalk.HtmlPage'
                    SiteUrl             = $site
                    HtmlPagesFeature    = $featureOn
                    PageName            = $item['FileLeafRef']
                    PageUrl             = $root + $item['FileRef']
                    Title               = $item['Title']
                    Version             = $version
                    IsPublished         = $version.EndsWith('.0') -and $version -ne '0.0'
                    SizeKB              = [math]::Round(([double]$item['File_x0020_Size']) / 1KB, 1)
                    CreatedBy           = $item['Author'].LookupValue
                    Created             = [datetime]$item['Created']
                    ModifiedBy          = $item['Editor'].LookupValue
                    Modified            = [datetime]$item['Modified']
                    HasUniquePermission = $unique
                }
            }
            catch {
                Write-Warning "Skipped $($item['FileRef']): $($_.Exception.Message)"
            }
        }
        Write-Progress -Activity "HTML pages on $site" -Completed
    }
}
