# Restricted SharePoint Search

`Get-MttRestrictedSearchSite` compares every site with the Restricted SharePoint Search allow list and shows which ones can appear in organization-wide search and Copilot after Microsoft retires the feature on 31 January 2027. Use it to decide where to turn on Restricted Content Discovery before that date.

It is a read-only report function for the planned **MSTechTalk.M365** module (see [CONVENTIONS.md](../CONVENTIONS.md)). The allow list is only exposed by the SharePoint Online Management Shell, so the function needs an SPO sign-in.

## Requirements

| | |
|---|---|
| **Requires** | SPO |
| **Level** | Site, Tenant |
| **Module** | Microsoft.Online.SharePoint.PowerShell (tested with 16.0.27814.12015; in PowerShell 7 import it with `-UseWindowsPowerShell`) |
| **Sign-in** | `Connect-SPOService -Url https://contoso-admin.sharepoint.com` |
| **Permissions** | SharePoint Administrator |

## How to run it

```powershell
Connect-SPOService -Url https://contoso-admin.sharepoint.com
. .\Get-MttRestrictedSearchSite.ps1
Get-SPOSite -Limit All | Get-MttRestrictedSearchSite | Export-Csv .\RestrictedSearchSites.csv -NoTypeInformation -Encoding UTF8
```

Microsoft stops the allow list cmdlets on 28 February 2027. After that, pass a list you saved earlier with `-AllowList`.

## Parameters

| Parameter | Description |
|---|---|
| `-SiteUrl` | Site to report on. Accepts pipeline input from `Get-SPOSite`. |
| `-AllowList` | Site URLs to use as the allow list. Without it, the list is read from the tenant. |

## Output columns

`SiteUrl`, `Title`, `AllowedBy` (AllowList, Hub or NotAllowed), `RestrictedContentDiscovery`, `OpensAtRetirement`, `SharingCapability`, `LastContentModified`. Start with the rows where `OpensAtRetirement` is True.

Tested on 1 January 2027 on the author's tenant (154 sites, Windows PowerShell 5.1, SharePoint Online Management Shell 16.0.27814.12015).

## Blog post

- [Restricted SharePoint Search: what to use instead](https://mstechtalk.com/restricted-sharepoint-search-retirement/)
