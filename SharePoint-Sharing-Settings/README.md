# SharePoint sharing settings

`Get-MttSharingSetting` reads 14 tenant sharing settings from `Get-SPOTenant` and returns each one with its current value, a recommended value and whether it meets the recommendation. Use it as the starting point for an external sharing review.

It is a read-only report function for the planned **MSTechTalk.M365** module (see [CONVENTIONS.md](../CONVENTIONS.md)). These settings are only exposed by the SharePoint Online Management Shell, so the function needs an SPO sign-in.

## Requirements

| | |
|---|---|
| **Requires** | SPO |
| **Level** | Tenant |
| **Module** | Microsoft.Online.SharePoint.PowerShell (tested with 16.0.27814.12015; in PowerShell 7 import it with `-UseWindowsPowerShell`) |
| **Sign-in** | `Connect-SPOService -Url https://contoso-admin.sharepoint.com` |
| **Permissions** | SharePoint Administrator |

## How to run it

```powershell
Import-Module Microsoft.Online.SharePoint.PowerShell -UseWindowsPowerShell
Connect-SPOService -Url https://contoso-admin.sharepoint.com
. .\Get-MttSharingSetting.ps1
Get-MttSharingSetting | Export-Csv .\SharingSettings.csv -NoTypeInformation -Encoding UTF8
```

## Output columns

`Setting`, `TenantProperty`, `CurrentValue`, `RecommendedValue`, `MeetsRecommendation`. The recommended values are a starting point; agree your own in the governance plan.

Tested on 6 December 2026 on the author's demo tenant (PowerShell 7.6, SharePoint Online Management Shell 16.0.27814.12015).

## Default sharing link per site: Get-MttDefaultSharingLink

`Get-MttDefaultSharingLink` shows which link the Share dialog selects first on each site, and whether the value is set on the site or taken from the organization. `DefaultsToAnyone` is True only when the default is Anyone and the site also allows Anyone links. It is read-only and uses the same sign-in, module and role as above.

```powershell
Connect-SPOService -Url https://contoso-admin.sharepoint.com
. .\Get-MttDefaultSharingLink.ps1
Get-SPOSite -Limit All | Get-MttDefaultSharingLink | Export-Csv .\DefaultSharingLinks.csv -NoTypeInformation -Encoding UTF8
```

Output columns: `SiteUrl`, `Title`, `SharingCapability`, `LinkType`, `LinkTypeFrom`, `LinkPermission`, `PermissionFrom`, `DefaultsToAnyone`.

Tested on 31 December 2026 on the author's tenant (Windows PowerShell 5.1, SharePoint Online Management Shell 16.0.27814.12015).

## Change script: Set-SiteSharing.ps1 (changes data)

> **Warning:** with `-Apply` this script changes the external sharing setting of the sites you name. Lowering a site from Anyone stops its Anyone links working. Run it without `-Apply` first.

It writes a plan CSV with each site's current and new setting. A row that would make a site more open than the tenant allows is marked Blocked and skipped. With `-Apply` it asks you to confirm each site.

```powershell
.\Set-SiteSharing.ps1 -AdminUrl https://contoso-admin.sharepoint.com -SiteUrl https://contoso.sharepoint.com/sites/Projects -SharingCapability ExternalUserSharingOnly
.\Set-SiteSharing.ps1 -AdminUrl https://contoso-admin.sharepoint.com -SiteUrl https://contoso.sharepoint.com/sites/Projects -SharingCapability ExternalUserSharingOnly -Apply
```

To undo, run it again with the `CurrentValue` from the plan CSV.

Tested in plan mode (no `-Apply`) on 6 December 2026 on the author's demo tenant.

## Blog posts

- [SharePoint external sharing governance: settings and links](https://mstechtalk.com/sharepoint-external-sharing-governance/)
- [Change the default sharing link in SharePoint and OneDrive](https://mstechtalk.com/change-default-sharing-link-sharepoint-onedrive/)
