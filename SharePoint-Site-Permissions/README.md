# SharePoint site permissions

`Get-MttSitePermission` lists who has access at the top level of a SharePoint site: every group and user with a permission level on the root web, the members of each group, whether a user was granted access directly instead of through a group, and whether a group includes Everyone or Everyone except external users.

It is a read-only report function for the planned **MSTechTalk.M365** module (see [CONVENTIONS.md](../CONVENTIONS.md)). It doesn't sign in and doesn't write files: you connect first, and pipe the result to `Export-Csv`. Limited Access entries (added automatically when something inside the site is shared) are left out; use `Get-MttUniquePermission` for item-level access.

## Requirements

| | |
|---|---|
| **Requires** | PnP |
| **Level** | Site |
| **PowerShell** | 7.4 or later |
| **Module** | PnP.PowerShell 3.x (tested with 3.5.0) |
| **Sign-in** | `Connect-PnPOnline` with your own Entra app registration (`-ClientId`) |
| **Permissions** | Site collection admin on the site |

## How to run it

```powershell
$SiteUrl  = "https://contoso.sharepoint.com/sites/Projects"   # Replace with your own
$ClientId = "<your-entra-app-client-id>"                       # Replace with your own
Connect-PnPOnline -Url $SiteUrl -Interactive -ClientId $ClientId
. .\Get-MttSitePermission.ps1
Get-MttSitePermission -SiteUrl $SiteUrl | Export-Csv .\SitePermissions.csv -NoTypeInformation -Encoding UTF8
```

## Output columns

`SiteUrl`, `Principal`, `PrincipalType`, `LoginName`, `PermissionLevels`, `IsDirectUserGrant`, `IsOwnerGroup`, `MemberCount`, `Members`, `IncludesEveryone`

Tested on 6 December 2026 on six sites of the author's demo tenant (PowerShell 7.6, PnP.PowerShell 3.5.0).

## Full report: Get-MttSitePermissionReport

`Get-MttSitePermissionReport` goes further than `Get-MttSitePermission`. It returns one row per grant: site collection admins, SharePoint groups and each of their members, direct grants on the site, and unique permissions on libraries and lists. With `-IncludeItem` it also covers folders, files and list items with unique permissions, including sharing links. It is read-only and module-ready.

| | |
|---|---|
| **Requires** | PnP |
| **Level** | Site, Library, Item |
| **PowerShell** | 7.4 or later |
| **Module** | PnP.PowerShell 3.x (tested with 3.5.0) |
| **Sign-in** | `Connect-PnPOnline` with your own Entra app registration (`-ClientId`) |
| **Permissions** | Site collection admin on the site |

```powershell
$site = 'https://contoso.sharepoint.com/sites/HR'
$clientId = '<your Entra app client ID>'
$csv = '.\SitePermissions.csv'

Connect-PnPOnline -Url $site -Interactive `
    -ClientId $clientId
. .\Get-MttSitePermissionReport.ps1
$site | Get-MttSitePermissionReport -IncludeItem |
    Export-Csv $csv -Encoding utf8BOM
```

Output columns: `SiteUrl`, `Scope`, `ObjectUrl`, `Principal`, `PrincipalType`, `Role`, `GrantedThrough`

Members of Microsoft 365 and security groups are not expanded. Subsites, hidden lists and Limited Access are left out.

Tested on 19 December 2026 on three sites (446, 374 and 885 rows) with PowerShell 7.6.11 and PnP.PowerShell 3.5.0.

Blog post: [SharePoint site permissions report with PnP PowerShell](https://mstechtalk.com/sharepoint-site-permissions-report/)

## Change script: Remove-DirectUserGrant.ps1 (changes data)

> **Warning:** with `-Apply` this script changes who has access to the site. Run it without `-Apply` first, read the plan CSV, and test on one site.

It replaces each direct user grant on the site with membership of the matching site group: Full Control goes to the Owners group, Edit or Contribute to Members, Read to Visitors. Then it removes the direct grant. `-RemoveOnly` removes the grant without adding the user to a group, and `-User` limits the run to one account.

```powershell
# Plan only: writes the plan CSV and changes nothing
.\Remove-DirectUserGrant.ps1 -SiteUrl $SiteUrl -ClientId $ClientId
# Apply, asking to confirm each change
.\Remove-DirectUserGrant.ps1 -SiteUrl $SiteUrl -ClientId $ClientId -Apply
```

To undo, give the user back the permission level shown in the plan CSV (site **Settings** > **Site permissions** > **Advanced permissions settings** > **Grant permissions**) and remove them from the group.

Tested in plan mode (no `-Apply`) on 6 December 2026 on the author's demo tenant.

## Blog post

[SharePoint permissions governance: groups, not people](https://mstechtalk.com/sharepoint-permissions-governance-direct-access/)

[SharePoint site permissions report with PnP PowerShell](https://mstechtalk.com/sharepoint-site-permissions-report/)
