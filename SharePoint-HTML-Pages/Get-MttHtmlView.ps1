#Requires -Version 7.4
#Requires -Modules PnP.PowerShell

function Get-MttHtmlView {
    <#
    .SYNOPSIS
        Lists the HTML (Dashboard) views on the lists and libraries of a site.
    .DESCRIPTION
        Copilot in SharePoint can build a Dashboard view on a list or library. SharePoint stores it as a view with
        ViewType2 = CUSTOMHTML and the HTML inside the view's formatter JSON (viewOverlayFormatter.customHtml).
        This function finds those views on every visible list and library of the connected site, so an admin can see
        where HTML views exist, whether one is the default view, how large the stored HTML is, and which columns its
        live-data manifest reads.

        Dashboard views are always public: SharePoint offers no "personal view" option for them. Anyone who can open
        the list can switch to the view, and the data in it is trimmed to what that person can see.

        The function is read-only. It doesn't connect and doesn't export: sign in with Connect-PnPOnline first,
        and pipe the result to Export-Csv.
    .PARAMETER SiteUrl
        Site to report on. It must be the site the current PnP connection is signed in to. Accepts pipeline
        input from Get-MttSite.
    .PARAMETER Library
        Title of one list or library to check. Omit to check every visible list and library on the site.
    .EXAMPLE
        Get-MttHtmlView -SiteUrl https://contoso.sharepoint.com/sites/Projects

        Lists the HTML views on every list and library of the Projects site.
    .EXAMPLE
        Get-MttHtmlView -SiteUrl https://contoso.sharepoint.com/sites/Projects -Library "Risk Register" | Export-Csv .\HtmlViews.csv -NoTypeInformation -Encoding UTF8

        Saves the HTML views of one list as a CSV file.
    .OUTPUTS
        MSTechTalk.HtmlView

        SiteUrl          Site the row belongs to
        List             Title of the list or library
        ListItemCount    Items in the list
        ViewTitle        Name of the HTML view
        ViewId           View ID
        ViewUrl          Link that opens the view
        IsDefaultView    True when the HTML view is the list's default view
        HtmlSizeKB       Size of the HTML stored in the view formatter, in KB
        LiveDataColumns  Columns named in the view's live-data manifest, joined with "; "
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      PnP.PowerShell 3.x
        Requires:    PnP
        Permissions: Read access to the site's lists; your own Entra app registration for Connect-PnPOnline
        Level:       Site, List
        Tested:      30 Nov 2026, PowerShell 7.6.10, PnP.PowerShell 3.5.0, MST demo tenant (5 sites)
    .LINK
        https://mstechtalk.com/sharepoint-html-pages-admin-governance-powershell/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.HtmlView')]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('Url')]
        [string]$SiteUrl,

        [Alias('List')]
        [string]$Library
    )

    begin {
        $connectHint = 'Connect-PnPOnline -Url <site URL> -Interactive -ClientId <your Entra app client ID>'
        try { $connection = Get-PnPConnection -ErrorAction Stop -Verbose:$false } catch { $connection = $null }
        if (-not $connection) {
            throw "Get-MttHtmlView needs a PnP PowerShell connection. Run: $connectHint"
        }
    }

    process {
        $site = $SiteUrl.TrimEnd('/')
        $connectedUrl = "$((Get-PnPConnection -Verbose:$false).Url)".TrimEnd('/')
        if ($connectedUrl -ne $site) {
            Write-Warning "Skipped ${site}: the PnP connection is signed in to $connectedUrl. Run: $($connectHint.Replace('<site URL>', $site))"
            return
        }

        try {
            if ($Library) {
                $lists = @(Get-PnPList -Identity $Library -ErrorAction Stop -Verbose:$false)
            }
            else {
                $lists = @(Get-PnPList -ErrorAction Stop -Verbose:$false | Where-Object { -not $_.Hidden })
            }
        }
        catch {
            Write-Warning "Skipped ${site}: $($_.Exception.Message)"
            return
        }

        $root = ([uri]$site).GetLeftPart([UriPartial]::Authority)
        $i = 0
        foreach ($list in $lists) {
            $i++
            Write-Progress -Activity "HTML views on $site" -Status $list.Title -PercentComplete ($i / $lists.Count * 100)
            try {
                $views = Get-PnPView -List $list -Includes ViewType2, CustomFormatter, DefaultView, ServerRelativeUrl -ErrorAction Stop -Verbose:$false
            }
            catch {
                Write-Warning "Skipped $($list.Title): $($_.Exception.Message)"
                continue
            }

            foreach ($view in $views | Where-Object { $_.ViewType2 -eq 'CUSTOMHTML' }) {
                $html = ''
                $columns = $null
                try {
                    $html = (ConvertFrom-Json -InputObject $view.CustomFormatter).viewOverlayFormatter.customHtml
                    $match = [regex]::Match($html, '<script[^>]*class="ka-livedata-manifest"[^>]*>([\s\S]*?)</script>')
                    if ($match.Success) {
                        $manifest = ConvertFrom-Json -InputObject $match.Groups[1].Value
                        $columns = (@($manifest | ForEach-Object { $_.select }) | Select-Object -Unique) -join '; '
                    }
                }
                catch {
                    Write-Verbose "Couldn't read the formatter of '$($view.Title)': $($_.Exception.Message)"
                }

                [PSCustomObject]@{
                    PSTypeName      = 'MSTechTalk.HtmlView'
                    SiteUrl         = $site
                    List            = $list.Title
                    ListItemCount   = $list.ItemCount
                    ViewTitle       = $view.Title
                    ViewId          = $view.Id
                    ViewUrl         = $root + $view.ServerRelativeUrl + '?viewid=' + $view.Id
                    IsDefaultView   = [bool]$view.DefaultView
                    HtmlSizeKB      = [math]::Round(([Text.Encoding]::UTF8.GetByteCount("$html")) / 1KB, 1)
                    LiveDataColumns = $columns
                }
            }
        }
        Write-Progress -Activity "HTML views on $site" -Completed
    }
}
