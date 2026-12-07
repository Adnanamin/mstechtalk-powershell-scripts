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

## Blog post

[SharePoint governance: a complete plan in eight steps](https://mstechtalk.com/sharepoint-governance-plan-assessment/)
