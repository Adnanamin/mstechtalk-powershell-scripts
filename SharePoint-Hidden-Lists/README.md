# Find hidden lists on a SharePoint Online site

`Get-MttHiddenList` returns every list and library on a SharePoint Online site whose `Hidden` property is true. Hidden lists never show in Site contents. Most are system lists SharePoint creates itself (User Information List, Master Page Gallery, TaxonomyHiddenList, Access Requests). Others were hidden on purpose by an owner, an app or a script; `-ExcludeSystemList` shows only those.

It is a read-only report function for the planned **MSTechTalk.M365** module (see [CONVENTIONS.md](../CONVENTIONS.md)). It doesn't sign in and doesn't write files: you connect first, and pipe the result to `Export-Csv`.

> **Replaces** the old CSOM script in the original 2019 blog post, which signed in with `SharePointOnlineCredentials` (user name and password). That sign-in fails with MFA.

## Requirements

| | |
|---|---|
| **Requires** | PnP |
| **Level** | Site |
| **PowerShell** | 7.4 or later |
| **Module** | PnP.PowerShell 3.x (tested with 3.5.0) |
| **Sign-in** | `Connect-PnPOnline` with your own Entra app registration (`-ClientId`) |
| **Permissions** | Read access to each site. The SharePoint Administrator role to list sites with `Get-PnPTenantSite`. |

## How to run it

```powershell
Connect-PnPOnline -Url $SiteUrl -Interactive -ClientId $ClientId
. .\Get-MttHiddenList.ps1
Get-MttHiddenList -SiteUrl $SiteUrl | Format-Table Title, ItemCount, IsSystemList, ListUrl
```

Only the lists someone hid (no system lists or catalogs):

```powershell
Get-MttHiddenList -SiteUrl $SiteUrl -ExcludeSystemList
```

Every site in the tenant (connect to the admin URL first):

```powershell
Get-PnPTenantSite | Get-MttHiddenList -ExcludeSystemList | Export-Csv .\HiddenLists.csv -NoTypeInformation -Encoding UTF8
```

## Parameters

| Parameter | Description |
|---|---|
| `-SiteUrl` | Site (web) to check (alias `Url`). Accepts pipeline input, for example from `Get-PnPTenantSite` or `Get-MttSite`. |
| `-ExcludeSystemList` | Leave out lists SharePoint marks as system lists or catalogs. |

## Output

One `MSTechTalk.HiddenList` object per hidden list: `SiteUrl`, `Title`, `ListUrl`, `BaseTemplate`, `ItemCount`, `IsSystemList`, `IsCatalog`, `Created`, `LastItemUserModifiedDate`, `ListId`.

On the root site of the MST demo tenant it returned 35 hidden lists, all system lists, so `-ExcludeSystemList` returned nothing. That is what a clean site looks like.

## Unhide a list

The function only reads. To unhide a list you know someone hid (never a system list):

```powershell
Set-PnPList -Identity "Project Archive" -Hidden:$false
```

Hiding a list is not security: anyone with permission can still open its URL, and search and Copilot still find its content for them.

## Author

**Adnan Amin** is a Microsoft MVP since 2015 and a Microsoft technology consultant with over 20 years of experience in Microsoft technologies.

- **Blog:** https://mstechtalk.com
- **GitHub:** https://github.com/adnanamin

## Disclaimer

These scripts are provided as-is, without warranties. Review the code and test it in a suitable environment before production use.

## Related article

- [How to find hidden lists in SharePoint Online (and unhide them)](https://mstechtalk.com/get-list-hidden-lists-sharepoint-site/)
