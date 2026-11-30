# SharePoint HTML pages: report functions and sample pages

Two report functions and two sample HTML pages from the MSTechTalk series on SharePoint HTML pages. Upload either sample page to the **Site Pages** library of a SharePoint site where HTML pages are enabled, then open it from the library to see how SharePoint renders it.

| File | What it shows |
|---|---|
| [mst-it-service-desk-help.html](./sample-pages/mst-it-service-desk-help.html) | IT service desk help page: quick links, contact cards, a searchable FAQ and an opening-hours panel |
| [mst-new-starter-first-30-days.html](./sample-pages/mst-new-starter-first-30-days.html) | New starter page: a first-30-days checklist with progress, split into week one, weeks two to three and week four |

Both pages are a single file with inline CSS and JavaScript and no external scripts, fonts or images, so they work inside the sandboxed frame SharePoint uses for HTML pages. The checklist ticks are kept only in the browser tab; nothing is saved back to SharePoint.

Meridian Summit Technologies (MST) is a fictional company used on the author's demo tenant. Change the text, links and colours to match your own organisation before you use a page.

## Report functions (PnP PowerShell, read-only)

| Script | What it returns |
|---|---|
| `Get-MttHtmlPage.ps1` | Every .html/.htm page in Site Pages, with version, published or draft, size, author, dates and (with `-IncludePermission`) unique permissions. Each row also says whether the HtmlPages feature (Allow HTML files) is on for the site. |
| `Get-MttHtmlView.ps1` | Every Dashboard (HTML) view on the site's lists and libraries, with item count, default view flag, stored HTML size and the columns its live data reads. A list over 5,000 items is the one to check first. |

Requirements: PowerShell 7.4 or later, PnP.PowerShell 3.x, your own Entra app registration, and read access to the site (site collection admin to see every page and view). Neither function connects or exports: sign in first, then pipe to `Export-Csv`.

```powershell
$SiteURL  = "https://contoso.sharepoint.com/sites/Projects"   # Replace with your own
$ClientId = "<your-entra-app-client-id>"                       # Replace with your own
Connect-PnPOnline -Url $SiteURL -Interactive -ClientId $ClientId
. .\Get-MttHtmlPage.ps1
. .\Get-MttHtmlView.ps1
Get-MttHtmlPage -SiteUrl $SiteURL -IncludePermission | Export-Csv .\HtmlPages.csv -NoTypeInformation -Encoding UTF8
Get-MttHtmlView -SiteUrl $SiteURL | Export-Csv .\HtmlViews.csv -NoTypeInformation -Encoding UTF8
```

Tested on 30 November 2026 with PowerShell 7.6 and PnP.PowerShell 3.5.0 on five sites of the author's demo tenant.

## Sample pages: how to use them

1. Download the `.html` file (open it on GitHub and choose **Download raw file**).
2. In your SharePoint site, go to **Site contents** > **Site Pages**.
3. Choose **Upload** > **Files** and pick the file. If the upload is refused, a site owner needs to check that HTML files are allowed for the library (**Site Pages** > **...** > **File types**).
4. Open the page from the library. Visitors need at least Read permission on the page.

Prefer to let Copilot build the page? The blog post covers both routes.

## Blog posts

- [How to create HTML pages in SharePoint with Copilot or your own file](https://mstechtalk.com/create-html-pages-sharepoint-copilot/)
- [Copilot prompts that build better SharePoint HTML pages](https://mstechtalk.com/copilot-prompts-sharepoint-html-pages/)

- [SharePoint HTML pages and views: admin controls, security and PowerShell](https://mstechtalk.com/sharepoint-html-pages-admin-governance-powershell/)
