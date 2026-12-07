# SharePoint site owners

`Get-MttSiteOwner` lists the owners and site collection admins of a SharePoint site. For a group-connected site it expands the Microsoft 365 group owners. Signed in to Microsoft Graph as well, it adds whether each account is enabled, licensed and a member or guest, and a `CanAct` column that is False for an owner who can't actually manage the site.

It is a read-only report function for the planned **MSTechTalk.M365** module (see [CONVENTIONS.md](../CONVENTIONS.md)). It doesn't sign in and doesn't write files.

## Requirements

| | |
|---|---|
| **Requires** | PnP (Graph optional) |
| **Level** | Site |
| **PowerShell** | 7.4 or later |
| **Modules** | PnP.PowerShell 3.x; Microsoft.Graph.Authentication for the account columns |
| **Sign-in** | `Connect-PnPOnline` with your own Entra app; optionally `Connect-MgGraph -Scopes User.Read.All, GroupMember.Read.All` |
| **Permissions** | Site collection admin on the site |

## How to run it

```powershell
$SiteUrl  = "https://contoso.sharepoint.com/sites/Projects"   # Replace with your own
$ClientId = "<your-entra-app-client-id>"                       # Replace with your own
Connect-PnPOnline -Url $SiteUrl -Interactive -ClientId $ClientId
Connect-MgGraph -Scopes User.Read.All, GroupMember.Read.All   # optional
. .\Get-MttSiteOwner.ps1
Get-MttSiteOwner -SiteUrl $SiteUrl | Export-Csv .\SiteOwners.csv -NoTypeInformation -Encoding UTF8
```

## Output columns

`SiteUrl`, `Owner`, `UserPrincipalName`, `Source` (owners group, site admin or group owner), `PrincipalType`, `AccountEnabled`, `IsLicensed`, `UserType`, `CanAct`. The account columns are empty without a Graph sign-in.

Tested on 6 December 2026 on six sites of the author's demo tenant (PowerShell 7.6, PnP.PowerShell 3.5.0), with Graph.

## Blog post

[SharePoint governance: a complete plan in eight steps](https://mstechtalk.com/sharepoint-governance-plan-assessment/)
