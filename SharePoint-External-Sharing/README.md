# SharePoint external sharing report

`Get-MttExternalSharingReport` lists everything a SharePoint site shares outside your organization: Anyone links, Specific people links sent to guests, and guests given access directly or through a SharePoint group. Each link row shows its permission, its expiry date, who created it and when.

It is a read-only report function for the planned **MSTechTalk.M365** module (see [CONVENTIONS.md](../CONVENTIONS.md)). It doesn't sign in and doesn't write files: you connect first, and pipe the result to `Export-Csv`.

## Requirements

| | |
|---|---|
| **Requires** | PnP |
| **Level** | Site, Library, Item |
| **PowerShell** | 7.4 or later |
| **Module** | PnP.PowerShell 3.x (tested with 3.5.0) |
| **Sign-in** | `Connect-PnPOnline` with your own Entra app registration (`-ClientId`) |
| **Permissions** | Site collection admin on the site |

## How to run it

```powershell
$site = 'https://contoso.sharepoint.com/sites/Extranet'
$clientId = '<your Entra app client ID>'
$csv = '.\ExternalSharing.csv'

Connect-PnPOnline -Url $site -Interactive `
    -ClientId $clientId
. .\Get-MttExternalSharingReport.ps1
$site | Get-MttExternalSharingReport |
    Export-Csv $csv -Encoding utf8BOM
```

## Output columns

`SiteUrl`, `Scope`, `ObjectUrl`, `ShareType`, `SharedWith`, `Role`, `Expires`, `CreatedBy`, `Created`, `GrantedThrough`

An Anyone link made on a folder is listed on the folder row, not on each file inside it. Guests inside Microsoft 365 group membership are not listed. Subsites and hidden lists are left out.

Tested on 21 December 2026 on four sites (14, 2, 12 and 4 rows) with PowerShell 7.6.11 and PnP.PowerShell 3.5.0.

Blog post: [SharePoint external sharing report with PnP PowerShell](https://mstechtalk.com/sharepoint-external-sharing-report/)
