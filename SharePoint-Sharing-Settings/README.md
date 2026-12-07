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

## Blog post

[SharePoint governance: a complete plan in eight steps](https://mstechtalk.com/sharepoint-governance-plan-assessment/)
