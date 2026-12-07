# SharePoint governance report runner

`Invoke-GovernanceReport.ps1` runs the read-only SharePoint governance reports from this repository in one go and saves each one as a CSV file, plus a `Summary.csv` with one row per site and the counts that need attention. Run it once to get a baseline, then every month and compare the folders.

It is the script behind the MSTechTalk series **SharePoint governance: a complete plan in eight steps** (https://mstechtalk.com/sharepoint-governance-plan-assessment/). Each report it runs has its own folder and README.

| CSV | Report function | Folder |
|---|---|---|
| Sites.csv | `Get-MttSite -IncludeSharing` | [SharePoint-Site-Inventory](../SharePoint-Site-Inventory/) |
| SharingSettings.csv | `Get-MttSharingSetting` | [SharePoint-Sharing-Settings](../SharePoint-Sharing-Settings/) |
| BaselineSettings.csv | `Get-MttBaselineSharePointSetting` | [SharePoint-Baseline-Security-Mode](../SharePoint-Baseline-Security-Mode/) |
| SiteStorage.csv | `Get-MttSiteStorage` | [SharePoint-Site-and-Tenant-Storage](../SharePoint-Site-and-Tenant-Storage/) |
| SitePermissions.csv | `Get-MttSitePermission` | [SharePoint-Site-Permissions](../SharePoint-Site-Permissions/) |
| SiteOwners.csv | `Get-MttSiteOwner` | [SharePoint-Site-Owners](../SharePoint-Site-Owners/) |
| AnyoneLinks.csv | `Get-MttAnyoneSharingLink` | [SharePoint-Anyone-Sharing-Links](../SharePoint-Anyone-Sharing-Links/) |
| UniquePermissions.csv | `Get-MttUniquePermission` (only with `-IncludeUniquePermissions`) | [SharePoint-Unique-Permissions](../SharePoint-Unique-Permissions/) |

`Summary.csv` columns: `SiteUrl`, `OwnerCount`, `OwnersWhoCannotAct`, `DirectUserGrants`, `GroupsWithEveryone`, `AnyoneLinks`, `AnyoneLinksNoExpiry`, `UniquePermissions`.

## Requirements

| | |
|---|---|
| **PowerShell** | 7.4 or later |
| **Modules** | SharePoint Online Management Shell, PnP.PowerShell 3.x with your own Entra app registration, Microsoft.Graph.Authentication (optional, for `-UseGraph`) |
| **Permissions** | SharePoint Administrator; site collection admin on each site in the site reports; Graph `User.Read.All` and `GroupMember.Read.All` with `-UseGraph` |

The runner is read-only: it signs in, reads and writes CSV files, and changes nothing in the tenant. Download the whole repository, because it loads the report functions from their folders (`-RepoPath`, default the parent of this folder).

## How to run it

```powershell
.\Invoke-GovernanceReport.ps1 -AdminUrl https://contoso-admin.sharepoint.com -ClientId <your-entra-app-client-id> -SiteFilter "*/sites/Project*"
.\Invoke-GovernanceReport.ps1 -AdminUrl https://contoso-admin.sharepoint.com -ClientId <your-entra-app-client-id> -UseGraph -IncludeUniquePermissions
```

| Parameter | Use |
|---|---|
| `-AdminUrl` | SharePoint admin center URL |
| `-ClientId` | Client ID of your own Entra app for PnP PowerShell |
| `-SiteFilter` | Wildcard for the sites in the site reports (default every site) |
| `-SiteUrl` / `-ExcludeSiteUrl` | Exact sites to include or leave out of the site reports |
| `-OutputFolder` | Where the CSV files go (default `GovernanceReport-<yyyyMMdd-HHmm>`) |
| `-IncludeUniquePermissions` | Also list unique permissions on each site (slow on large sites) |
| `-UseGraph` | Show which owners are disabled, unlicensed or guests |

The site reports sign in to each site in turn, so start with a filter or a short `-SiteUrl` list. On the author's demo tenant the tenant reports for 79 sites plus the site reports for six sites took about 50 minutes.

Tested on 6 December 2026 on six sites of the author's demo tenant (PowerShell 7.6, PnP.PowerShell 3.5.0).

## Blog posts

1. [SharePoint governance: a complete plan in eight steps](https://mstechtalk.com/sharepoint-governance-plan-assessment/)
2. [SharePoint site owners: find sites nobody can manage](https://mstechtalk.com/sharepoint-site-owners-report-policy/)
3. [Control SharePoint site creation and site structure](https://mstechtalk.com/sharepoint-site-creation-governance/)
4. [SharePoint permissions governance: groups, not people](https://mstechtalk.com/sharepoint-permissions-governance-direct-access/)
5. [SharePoint external sharing governance: settings and links](https://mstechtalk.com/sharepoint-external-sharing-governance/)
6. [Find SharePoint oversharing before Copilot does](https://mstechtalk.com/sharepoint-oversharing-copilot-data-access-governance/)
7. [SharePoint site lifecycle: inactive sites and storage](https://mstechtalk.com/sharepoint-site-lifecycle-inactive-sites/)
8. [A monthly SharePoint governance review in 30 minutes](https://mstechtalk.com/sharepoint-governance-monthly-review/)

