# SharePoint data access governance reports

`Start-MttDagReport` queues a SharePoint data access governance (DAG) report, waits until it is ready and returns its rows, so you can export them to CSV. It wraps `Start-`, `Get-` and `Export-SPODataAccessGovernanceInsight`. Use it to find the sites shared with the most people, with Everyone except external users, or through Anyone, organisation or guest links, before Copilot surfaces that content.

It is a report function for the planned **MSTechTalk.M365** module (see [CONVENTIONS.md](../CONVENTIONS.md)). It doesn't sign in.

## Requirements

| | |
|---|---|
| **Requires** | SPO |
| **Level** | Tenant |
| **Module** | Microsoft.Online.SharePoint.PowerShell 16.0.25409 or later |
| **Sign-in** | `Connect-SPOService -Url https://contoso-admin.sharepoint.com` |
| **Permissions** | SharePoint Administrator |
| **Licence** | SharePoint Advanced Management (included when the tenant has at least one Microsoft 365 Copilot licence) |

## How to run it

```powershell
Connect-SPOService -Url https://contoso-admin.sharepoint.com
. .\Start-MttDagReport.ps1
Start-MttDagReport -ReportEntity SharingLinks_Anyone | Export-Csv .\Dag-AnyoneLinks.csv -NoTypeInformation -Encoding UTF8
Start-MttDagReport -ReportEntity EveryoneExceptExternalUsersAtSite -UseExisting | Export-Csv .\Dag-EEEU.csv -NoTypeInformation -Encoding UTF8
```

`-ReportEntity`: `PermissionedUsers`, `EveryoneExceptExternalUsersAtSite`, `EveryoneExceptExternalUsersForItems`, `SharingLinks_Anyone`, `SharingLinks_PeopleInYourOrg`, `SharingLinks_Guests`. `-UseExisting` returns the latest finished report instead of queuing a new one. The `PermissionedUsers` snapshot can take up to five days the first time and can be run again every 30 days.

## "Audit data collection has not started"

The sharing link and Everyone except external users activity reports need audit data collection. If it is not running (or was paused), the function stops with that message and names the command to start it. Note the spelling difference: the collection cmdlet takes the entity without the underscore.

```powershell
Start-SPOAuditDataCollectionForActivityInsights -ReportEntity SharingLinksAnyone
Get-SPOAuditDataCollectionStatusForActivityInsights -ReportEntity All
```

Starting collection changes a tenant setting. Reports have data about 24 hours later, and they only cover activity while collection was on: a day after a restart, the Anyone links report can return no sites even when old Anyone links exist.

## Other messages

| Message | What it means |
|---|---|
| Each report can only run once every 24 hours | The report was started in the last day. Collect it with `-UseExisting`. |
| Still 'InProgress' after N minutes | The report is still building in the tenant. Run the same command with `-UseExisting` later. |
| The newest report is still 'InQueue'. Returning the last finished report | `-UseExisting` returned an older report. Check its Report date column before you act on it. |

Tested on 7-8 December 2026 on the author's demo tenant (PowerShell 7.6, SharePoint Online Management Shell 16.0.27814.12015).

## Blog post

[Find SharePoint oversharing before Copilot does](https://mstechtalk.com/sharepoint-oversharing-copilot-data-access-governance/)
