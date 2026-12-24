# SharePoint version history limits and storage

`Get-MttVersionStorageReport.ps1` shows which version history limit applies to each SharePoint Online site and its libraries, how many versions the site holds and how much storage they use. It is read-only and module-ready: it doesn't connect and doesn't export.

## Requirements

| | |
|---|---|
| **Requires** | SPO |
| **Level** | Site, Library |
| **PowerShell** | 7.4 or later |
| **Module** | Microsoft.Online.SharePoint.PowerShell (tested with 16.0.27814) |
| **Sign-in** | `Connect-SPOService` to your tenant admin URL |
| **Permissions** | SharePoint Administrator |

In PowerShell 7 on Windows, load the module first with `Import-Module Microsoft.Online.SharePoint.PowerShell`.

## How to run it

```powershell
Connect-SPOService -Url 'https://contoso-admin.sharepoint.com'
. .\Get-MttVersionStorageReport.ps1
Get-SPOSite -Limit All |
    Get-MttVersionStorageReport |
    Export-Csv .\version-limits.csv -NoTypeInformation
```

It checks the `Documents` library by default. Name other libraries with `-Library`:

```powershell
$site = 'https://contoso.sharepoint.com/sites/HR'
Get-MttVersionStorageReport -SiteUrl $site `
    -Library 'Documents', 'Policies'
```

## Output columns

`SiteUrl`, `StorageUsedMB`, `VersionCount`, `VersionMB`, `VersionPercent`, `OrgDefault`, `SiteLimit`, `Library`, `LibraryLimit`

`SiteLimit` is `Organization` when the site follows the tenant default. Limits read `Automatic` or `Manual: <versions>, <expiry>`.

Tested on 22 December 2026 on 16 sites with PowerShell 7.6.11 and SPO module 16.0.27814.

Blog post: [SharePoint version history limits: report and set them](https://mstechtalk.com/sharepoint-version-history-limits/)
