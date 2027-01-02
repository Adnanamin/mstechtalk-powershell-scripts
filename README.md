# MSTechTalk PowerShell Scripts

A collection of practical PowerShell scripts published alongside technical articles on [MSTechTalk](https://mstechtalk.com).

Browse every script by area, with its step-by-step guide, in the **[Microsoft 365 PowerShell scripts library](https://mstechtalk.com/microsoft-365-powershell-scripts/)** on MSTechTalk.

These scripts help IT professionals, Microsoft 365 administrators, consultants, and technology teams automate administrative tasks, generate reports, and better understand their Microsoft environments.

## Script Catalogue

| Script | Folder | Level | Requires | Blog post |
|---|---|---|---|---|
| `Get-MttCopilotUsage.ps1` | [Copilot-and-Agents-Usage](./Copilot-and-Agents-Usage/) | Tenant, User | Graph | [Monitor Copilot and agents usage](https://mstechtalk.com/how-to-monitor-microsoft-365-copilot-and-agents-usage-in-your-organization/) |
| `Get-MttCopilotAgent.ps1` | [Copilot-and-Agents-Usage](./Copilot-and-Agents-Usage/) | Tenant | Graph | [Monitor Copilot and agents usage](https://mstechtalk.com/how-to-monitor-microsoft-365-copilot-and-agents-usage-in-your-organization/) |
| `Get-MttAppCredential.ps1` | [Entra-App-Credentials](./Entra-App-Credentials/) | Tenant | Graph | [Entra app client secrets: find them all with PowerShell](https://mstechtalk.com/entra-app-client-secrets-report/) |
| `Get-MttEnterpriseAppPermission.ps1` | [Entra-App-Permissions](./Entra-App-Permissions/) | Tenant | Graph | [What can Gemini Enterprise do in your Microsoft 365 tenant?](https://mstechtalk.com/gemini-enterprise-microsoft-365-permissions/) |
| `Get-MttLicenseUsage.ps1` | [Microsoft-365-License-Report](./Microsoft-365-License-Report/) | Tenant | Graph | [Microsoft 365 license report with PowerShell](https://mstechtalk.com/microsoft-365-license-report-powershell/) |
| `Get-MttUserLicense.ps1` | [Microsoft-365-License-Report](./Microsoft-365-License-Report/) | Tenant, User | Graph | [Microsoft 365 license report with PowerShell](https://mstechtalk.com/microsoft-365-license-report-powershell/) |
| `Connect-GraphWithCode.ps1` *(sign-in helper)* | [Microsoft-365-License-Report](./Microsoft-365-License-Report/) | Session | Graph | [Microsoft 365 license report with PowerShell](https://mstechtalk.com/microsoft-365-license-report-powershell/) |
| `Get-MttCopilotContainer.ps1` | [Copilot-Workspaces-Storage](./Copilot-Workspaces-Storage/) | Tenant | SPO | [Copilot Workspaces for admins](https://mstechtalk.com/copilot-workspaces-admin-storage-security/) |
| `Get-MttCopilotBlockedSite.ps1` | [SharePoint-Copilot-Blocked-Sites](./SharePoint-Copilot-Blocked-Sites/) | Tenant, Site | SPO | [Find SharePoint sites with Copilot blocked](https://mstechtalk.com/find-sharepoint-sites-copilot-blocked/) |
| `Start-MttRcdInsightsReport.ps1` | [SharePoint-Copilot-Blocked-Sites](./SharePoint-Copilot-Blocked-Sites/) | Tenant | SPO | [Find SharePoint sites with Copilot blocked](https://mstechtalk.com/find-sharepoint-sites-copilot-blocked/) |
| `Get-MttSiteStorage.ps1` | [SharePoint-Site-and-Tenant-Storage](./SharePoint-Site-and-Tenant-Storage/) | Tenant, Site | SPO | [SharePoint storage report with PowerShell for all sites](https://mstechtalk.com/sharepoint-storage-report-powershell/) |
| `Start-MttVersionStorageReport.ps1` | [SharePoint-Site-and-Tenant-Storage](./SharePoint-Site-and-Tenant-Storage/) | Site, Library | SPO | [Find what is filling a SharePoint site](https://mstechtalk.com/how-to-find-what-is-filling-a-sharepoint-site-and-free-up-tenant-storage/) |
| `Get-MttVersionStorageReportStatus.ps1` | [SharePoint-Site-and-Tenant-Storage](./SharePoint-Site-and-Tenant-Storage/) | Site, Library | SPO | [Find what is filling a SharePoint site](https://mstechtalk.com/how-to-find-what-is-filling-a-sharepoint-site-and-free-up-tenant-storage/) |
| `Measure-MttVersionStorage.ps1` | [SharePoint-Site-and-Tenant-Storage](./SharePoint-Site-and-Tenant-Storage/) | Site, Library, File | None | [Find what is filling a SharePoint site](https://mstechtalk.com/how-to-find-what-is-filling-a-sharepoint-site-and-free-up-tenant-storage/) |
| `Get-MttVersionStorageReport.ps1` | [SharePoint-Version-Storage](./SharePoint-Version-Storage/) | Site, Library | SPO | [SharePoint version history limits: report and set them](https://mstechtalk.com/sharepoint-version-history-limits/) |
| `Get-MttSite.ps1` | [SharePoint-Site-Inventory](./SharePoint-Site-Inventory/) | Tenant | SPO | [Build a SharePoint site inventory: admin center and PowerShell](https://mstechtalk.com/sharepoint-site-inventory-powershell/) |
| `Invoke-VersionTrim.ps1` *(changes data)* | [SharePoint-Site-and-Tenant-Storage](./SharePoint-Site-and-Tenant-Storage/) | Site, Library | SPO | [Find what is filling a SharePoint site](https://mstechtalk.com/how-to-find-what-is-filling-a-sharepoint-site-and-free-up-tenant-storage/) |
| `Get-MttOneDriveUsage.ps1` | [OneDrive-Storage-Quota](./OneDrive-Storage-Quota/) | Tenant, User | SPO | [Find OneDrive accounts near their quota](https://mstechtalk.com/find-onedrive-accounts-near-their-storage-quota-with-powershell/) |
| `Test-OneDriveKfmReadiness.ps1` | [OneDrive-Known-Folder-Move](./OneDrive-Known-Folder-Move/) | Local PC | None | [OneDrive Known Folder Move not working? How to fix it](https://mstechtalk.com/onedrive-known-folder-move-still-broken-heres-the-fix/) |
| `Get-MttBaselineSharePointSetting.ps1` | [SharePoint-Baseline-Security-Mode](./SharePoint-Baseline-Security-Mode/) | Tenant | SPO | [SharePoint Baseline Security Mode settings](https://mstechtalk.com/sharepoint-baseline-security-mode-2026/) |
| `Get-MttCustomScriptSite.ps1` | [SharePoint-Baseline-Security-Mode](./SharePoint-Baseline-Security-Mode/) | Tenant, Site | SPO | [SharePoint Baseline Security Mode settings](https://mstechtalk.com/sharepoint-baseline-security-mode-2026/) |
| `Get-MttArchivedFileStorage.ps1` | [SharePoint-File-Archive](./SharePoint-File-Archive/) | Tenant, Site | SPO | [Archive inactive SharePoint files](https://mstechtalk.com/sharepoint-archive-inactive-files/) |
| `Get-MttAnyoneSharingLink.ps1` | [SharePoint-Anyone-Sharing-Links](./SharePoint-Anyone-Sharing-Links/) | Site, Library | PnP | [Find Anyone links with PnP PowerShell](https://mstechtalk.com/find-anyone-links-sharepoint-pnp-powershell/) |
| `Get-MttExternalSharingReport.ps1` | [SharePoint-External-Sharing](./SharePoint-External-Sharing/) | Site, Library, Item | PnP | [SharePoint external sharing report with PnP PowerShell](https://mstechtalk.com/sharepoint-external-sharing-report/) |
| `Get-MttUniquePermission.ps1` | [SharePoint-Unique-Permissions](./SharePoint-Unique-Permissions/) | Site, Library | PnP | [SharePoint unique permissions report](https://mstechtalk.com/sharepoint-unique-permissions-report-pnp-powershell/) |
| `Get-MttListItem.ps1` | [SharePoint-Large-Lists](./SharePoint-Large-Lists/) | List | PnP | [Fix the 5,000-item list view threshold](https://mstechtalk.com/sharepoint-list-view-threshold-5000-fix/) |
| `Get-MttListItemCount.ps1` | [SharePoint-Large-Lists](./SharePoint-Large-Lists/) | Site | PnP | [SharePoint list item count](https://mstechtalk.com/sharepoint-difference-list-items-list-itemcount/) |
| `Get-MttLibrarySize.ps1` | [SharePoint-Library-Size](./SharePoint-Library-Size/) | Site | PnP | [Check SharePoint document library size](https://mstechtalk.com/sharepoint-storage-matrics-check-size-document-library/) |
| `Get-MttHiddenList.ps1` | [SharePoint-Hidden-Lists](./SharePoint-Hidden-Lists/) | Site | PnP | [Find hidden lists in SharePoint Online](https://mstechtalk.com/get-list-hidden-lists-sharepoint-site/) |
| `Get-MttClassicPublishingSite.ps1` | [SharePoint-Classic-Publishing](./SharePoint-Classic-Publishing/) | Site | PnP | [Find classic publishing sites](https://mstechtalk.com/find-classic-publishing-sites-sharepoint-online/) |
| `Get-MttSharePointAgentFile.ps1` | [SharePoint-Agents](./SharePoint-Agents/) | Tenant, Site | PnP | [Find SharePoint .agent files before March 2027](https://mstechtalk.com/find-sharepoint-agent-files/) |
| `Find-MttDeprecatedGraphEndpoint.ps1` | [Graph-SharedWithMe-Retirement](./Graph-SharedWithMe-Retirement/) | Local script files | None | [Graph sharedWithMe retirement](https://mstechtalk.com/graph-sharedwithme-recent-retired-search-api/) |
| `Get-MttRecentDocument.ps1` | [Graph-SharedWithMe-Retirement](./Graph-SharedWithMe-Retirement/) | User | Graph | [Graph sharedWithMe retirement](https://mstechtalk.com/graph-sharedwithme-recent-retired-search-api/) |
| `New-GuestInvitation.ps1` *(changes data)* | [SharePoint-OTP-Retirement](./SharePoint-OTP-Retirement/) | User | Graph | [SharePoint OTP retirement: guest access denied](https://mstechtalk.com/sharepoint-otp-retirement-guest-access-denied/) |
| `Invoke-GovernanceReport.ps1` | [SharePoint-Governance](./SharePoint-Governance/) | Tenant, Site | SPO, PnP (Graph optional) | [SharePoint governance: a complete plan in eight steps](https://mstechtalk.com/sharepoint-governance-plan-assessment/) |
| `Get-MttSitePermission.ps1` | [SharePoint-Site-Permissions](./SharePoint-Site-Permissions/) | Site | PnP | [SharePoint permissions governance: groups, not people](https://mstechtalk.com/sharepoint-permissions-governance-direct-access/) |
| `Get-MttSitePermissionReport.ps1` | [SharePoint-Site-Permissions](./SharePoint-Site-Permissions/) | Site, Library, Item | PnP | [SharePoint site permissions report with PnP PowerShell](https://mstechtalk.com/sharepoint-site-permissions-report/) |
| `Remove-DirectUserGrant.ps1` *(changes data)* | [SharePoint-Site-Permissions](./SharePoint-Site-Permissions/) | Site | PnP | [SharePoint permissions governance: groups, not people](https://mstechtalk.com/sharepoint-permissions-governance-direct-access/) |
| `Get-MttSiteOwner.ps1` | [SharePoint-Site-Owners](./SharePoint-Site-Owners/) | Site | PnP (Graph optional) | [SharePoint site owners: find sites nobody can manage](https://mstechtalk.com/sharepoint-site-owners-report-policy/) |
| `Set-SiteCollectionAdmin.ps1` *(changes data)* | [SharePoint-Site-Admins](./SharePoint-Site-Admins/) | Site | SPO | [Set-SPOUser: add a site collection admin with PowerShell](https://mstechtalk.com/setting-sharepoint-online-site-collection-administrator-with-powershell/) |
| `Get-MttSharingSetting.ps1` | [SharePoint-Sharing-Settings](./SharePoint-Sharing-Settings/) | Tenant | SPO | [SharePoint external sharing governance: settings and links](https://mstechtalk.com/sharepoint-external-sharing-governance/) |
| `Get-MttDefaultSharingLink.ps1` | [SharePoint-Sharing-Settings](./SharePoint-Sharing-Settings/) | Site, Tenant | SPO | [Change the default sharing link in SharePoint and OneDrive](https://mstechtalk.com/change-default-sharing-link-sharepoint-onedrive/) |
| `Get-MttRestrictedSearchSite.ps1` | [SharePoint-Restricted-Search](./SharePoint-Restricted-Search/) | Site, Tenant | SPO | [Restricted SharePoint Search: what to use instead](https://mstechtalk.com/restricted-sharepoint-search-retirement/) |
| `Set-SiteSharing.ps1` *(changes data)* | [SharePoint-Sharing-Settings](./SharePoint-Sharing-Settings/) | Site | SPO | [SharePoint external sharing governance: settings and links](https://mstechtalk.com/sharepoint-external-sharing-governance/) |
| `Remove-AnyoneSharingLink.ps1` *(changes data)* | [SharePoint-Anyone-Sharing-Links](./SharePoint-Anyone-Sharing-Links/) | Site | PnP | [SharePoint external sharing governance: settings and links](https://mstechtalk.com/sharepoint-external-sharing-governance/) |
| `Start-MttDagReport.ps1` | [SharePoint-Data-Access-Governance](./SharePoint-Data-Access-Governance/) | Tenant | SPO | [Find SharePoint oversharing before Copilot does](https://mstechtalk.com/sharepoint-oversharing-copilot-data-access-governance/) |
| `Set-SiteLockState.ps1` *(changes data)* | [SharePoint-Site-Lifecycle](./SharePoint-Site-Lifecycle/) | Site | SPO | [SharePoint site lifecycle: inactive sites and storage](https://mstechtalk.com/sharepoint-site-lifecycle-inactive-sites/) |
| `Copy-FolderToSharePoint.ps1` *(changes data)* | [SharePoint-Folder-Upload](./SharePoint-Folder-Upload/) | Library | PnP | [Upload a folder structure to SharePoint](https://mstechtalk.com/four-ways-to-upload-folder-structure-and-files-to-sharepoint/) |

**Level** is what a script reports on. **Requires** is the sign-in it needs:

- **PnP:** PnP.PowerShell 3.x with your own Entra app registration.
- **Graph:** Microsoft Graph PowerShell.
- **SPO:** SharePoint Online Management Shell.
- **None:** no sign-in.

Scripts marked *(changes data)* create or change something in your tenant; read their README before running them. [CONVENTIONS.md](./CONVENTIONS.md) describes how scripts in this repository are written.

## Script Collections

### Microsoft Copilot and AI Agents

Tools for reporting on Microsoft 365 Copilot usage and discovering agents in your organization.

- **Scripts:** `Get-MttCopilotUsage.ps1` and `Get-MttCopilotAgent.ps1` (module-ready functions; replace `Get-CopilotAgentUsage.ps1`)
- **Features:** Copilot usage per user with last activity per app and prompt counts, and the agent catalog with owners and 30-day usage, returned as objects you can export to CSV.
- **Requirements:** PowerShell 7.4 or later, Microsoft.Graph.Authentication and the Microsoft Graph permissions in the folder README. The agent catalog needs a Microsoft Agent 365 licence.
- **Documentation:** [Copilot and Agents Usage](./Copilot-and-Agents-Usage/README.md)

### Entra App Credentials

Tools for finding client secrets and certificates on the apps in your Microsoft Entra tenant.

- **Scripts:** `Get-MttAppCredential.ps1` (module-ready function)
- **Features:** One row for each client secret, certificate and SAML signing certificate on app registrations and enterprise apps, with end date, days left, lifetime, owners and last use, returned as objects you can export to CSV.
- **Requirements:** PowerShell 7.4 or later, Microsoft.Graph.Authentication, and the `Application.Read.All` and `AuditLog.Read.All` scopes.
- **Documentation:** [Entra App Credentials](./Entra-App-Credentials/README.md)

### Entra App Permissions

Tools for checking what enterprise apps, including AI tools such as Gemini Enterprise, are allowed to do in your Microsoft 365 tenant.

- **Scripts:** `Get-MttEnterpriseAppPermission.ps1` (module-ready function)
- **Features:** Application and delegated permissions for every non-Microsoft enterprise app, with a watch-list flag for mail, files, sites and Teams message permissions, returned as objects you can export to CSV.
- **Requirements:** PowerShell 7.4 or later, Microsoft.Graph.Applications, and the `Application.Read.All` and `Directory.Read.All` scopes.
- **Documentation:** [Entra App Permissions](./Entra-App-Permissions/README.md)

### Microsoft 365 License Report

Tools for finding Microsoft 365 licenses that nobody uses before a renewal.

- **Scripts:** `Get-MttLicenseUsage.ps1` and `Get-MttUserLicense.ps1` (module-ready functions), and the sign-in helper `Connect-GraphWithCode.ps1`
- **Features:** Purchased, assigned and unassigned licenses per product, and the licenses of every user with the last successful sign-in, returned as objects you can export to CSV.
- **Requirements:** PowerShell 7.4 or later, Microsoft.Graph.Users, Microsoft.Graph.Identity.DirectoryManagement, and the scopes in the folder README. The last sign-in needs Microsoft Entra ID P1 or P2.
- **Documentation:** [Microsoft 365 License Report](./Microsoft-365-License-Report/README.md)

### SharePoint Sites with Copilot Blocked

Tools for listing the SharePoint sites where Copilot is blocked by Restricted Content Discovery (RCD).

- **Scripts:** `Get-MttCopilotBlockedSite.ps1` and `Start-MttRcdInsightsReport.ps1` (module-ready functions; replace `Get-CopilotBlockedSites.ps1` and `Get-RCDInsightsReport.ps1`)
- **Features:** Per-site RCD check for the whole tenant or the sites you give it, and Microsoft's RCD insights report queued, waited for and downloaded, both returned as objects you can export to CSV.
- **Requirements:** SharePoint Online Management Shell and the SharePoint Administrator role.
- **Documentation:** [SharePoint Sites with Copilot Blocked](./SharePoint-Copilot-Blocked-Sites/README.md)

### SharePoint Site Inventory

The starting point for tenant-wide reports: every SharePoint site in one call.

- **Script:** `Get-MttSite.ps1` (module-ready function)
- **Features:** Site type, owner, storage, hub, last change date, Teams connection, lock and archive state for every site, and external sharing with `-IncludeSharing`, returned as objects you can filter or pipe into other `Mtt` functions.
- **Requirements:** SharePoint Online Management Shell and the SharePoint Administrator role.
- **Documentation:** [SharePoint Site Inventory](./SharePoint-Site-Inventory/README.md)

### SharePoint Site and Tenant Storage

Tools for finding what is filling a SharePoint site, measuring version history storage and trimming old versions.

- **Scripts:** `Get-MttSiteStorage.ps1` (module-ready function; replaces `Get-TopSitesByStorage.ps1`), `Start-MttVersionStorageReport.ps1` and `Get-MttVersionStorageReportStatus.ps1` (module-ready functions; replace `Start-VersionStorageReport.ps1`), `Measure-MttVersionStorage.ps1` (module-ready function; replaces `Measure-VersionStorageReport.ps1`), `Invoke-VersionTrim.ps1`
- **Features:** Sites by storage with their share of the tenant (OneDrive optional), version storage report jobs, version history analysis per file, library and user, what-if estimates, version limits and trim jobs.
- **Requirements:** SharePoint Online Management Shell and the SharePoint Administrator role. `Measure-MttVersionStorage.ps1` needs no module.
- **Documentation:** [SharePoint Site and Tenant Storage](./SharePoint-Site-and-Tenant-Storage/README.md)

### SharePoint Version History Limits

Tools for checking how many versions SharePoint keeps and what they cost in storage.

- **Script:** `Get-MttVersionStorageReport.ps1` (module-ready function)
- **Features:** Organization, site and library version limits side by side, with the version count, version storage and its share of the site, returned as objects you can export to CSV.
- **Requirements:** SharePoint Online Management Shell and the SharePoint Administrator role.
- **Documentation:** [SharePoint Version Storage](./SharePoint-Version-Storage/README.md)

### OneDrive Storage Quota

Tools for finding OneDrive accounts near their quota or above the storage their licence includes.

- **Script:** `Get-MttOneDriveUsage.ps1` (module-ready function)
- **Features:** Storage used, quota, percentage of quota and storage above the licensed amount for every OneDrive or the users you give it, returned as objects you can export to CSV.
- **Requirements:** SharePoint Online Management Shell and the SharePoint Administrator role.
- **Documentation:** [OneDrive Storage Quota](./OneDrive-Storage-Quota/README.md)

### OneDrive Known Folder Move

A read-only check that shows why OneDrive Known Folder Move (folder backup) fails on a Windows PC.

- **Script:** `Test-OneDriveKfmReadiness.ps1` (standalone, read-only), with a double-click launcher `Run-KfmCheck.cmd`
- **Features:** Where Desktop, Documents and Pictures point, the OneDrive KFM policies that are set, the redirect-block policy, and files that block folder backup.
- **Blog post:** [OneDrive Known Folder Move not working? How to fix it](https://mstechtalk.com/onedrive-known-folder-move-still-broken-heres-the-fix/)
- **Documentation:** [OneDrive Known Folder Move](./OneDrive-Known-Folder-Move/README.md)

### SharePoint and Baseline Security Mode

Tools for checking the SharePoint settings in Microsoft 365 Baseline Security Mode.

- **Scripts:** `Get-MttBaselineSharePointSetting.ps1` and `Get-MttCustomScriptSite.ps1` (module-ready functions)
- **Features:** Each SharePoint baseline setting with its tenant property and whether it meets the baseline, and the sites that allow custom script, returned as objects you can export to CSV.
- **Requirements:** SharePoint Online Management Shell 16.0.27814.12015 or later and the SharePoint Administrator role.
- **Documentation:** [SharePoint and Baseline Security Mode](./SharePoint-Baseline-Security-Mode/README.md)

### SharePoint File Archive

Tools for checking file-level archive in SharePoint after Microsoft Ignite 2026.

- **Script:** `Get-MttArchivedFileStorage.ps1` (module-ready function)
- **Features:** Storage used, storage held by file-level archived files and the archive setting for every site or the sites you give it, returned as objects you can export to CSV.
- **Requirements:** SharePoint Online Management Shell 16.0.27814.12015 or later and the SharePoint Administrator role.
- **Documentation:** [SharePoint File Archive](./SharePoint-File-Archive/README.md)

### Anyone Links on a SharePoint Site

Tools for finding every Anyone (anonymous) sharing link on a SharePoint site.

- **Script:** `Get-MttAnyoneSharingLink.ps1` (module-ready function; replaces `Get-AnyoneSharingLink.ps1`)
- **Features:** Every file and folder an Anyone link opens, with view or edit, the expiry date and a link ID to count the links themselves, for one site or one library, returned as objects you can export to CSV.
- **Requirements:** PowerShell 7.4 or later, PnP.PowerShell 3.x and your own Entra app registration.
- **Documentation:** [Anyone Links on a SharePoint Site](./SharePoint-Anyone-Sharing-Links/README.md)

### SharePoint External Sharing Report

Tools for seeing what a SharePoint site shares outside your organization.

- **Script:** `Get-MttExternalSharingReport.ps1` (module-ready function)
- **Features:** Anyone links, Specific people links sent to guests, and guests with direct or group access, with permission, expiry date, creator and created date, one row per share, returned as objects you can export to CSV.
- **Requirements:** PowerShell 7.4 or later, PnP.PowerShell 3.x and your own Entra app registration.
- **Documentation:** [SharePoint External Sharing](./SharePoint-External-Sharing/README.md)

### SharePoint Unique Permissions

Tools for listing everything on a SharePoint site that has stopped inheriting permissions.

- **Script:** `Get-MttUniquePermission.ps1` (module-ready function; replaces `Get-UniquePermissionReport.ps1`)
- **Features:** Libraries, lists, folders, files and list items with unique permissions, for one site or one library, returned as objects you can export to CSV.
- **Requirements:** PowerShell 7.4 or later, PnP.PowerShell 3.x and your own Entra app registration.
- **Documentation:** [SharePoint Unique Permissions](./SharePoint-Unique-Permissions/README.md)

### SharePoint Site Permissions Report

Tools for seeing who has access to a SharePoint site, and how they got it.

- **Script:** `Get-MttSitePermissionReport.ps1` (module-ready function)
- **Features:** Site collection admins, SharePoint group members, direct grants, and unique permissions on libraries, lists, folders, files, items and sharing links, one row per grant, returned as objects you can export to CSV.
- **Requirements:** PowerShell 7.4 or later, PnP.PowerShell 3.x and your own Entra app registration.
- **Documentation:** [SharePoint Site Permissions](./SharePoint-Site-Permissions/README.md)

### SharePoint Site Collection Admins

Tools for adding or removing site collection admins across sites.

- **Script:** `Set-SiteCollectionAdmin.ps1` (change script, supports `-WhatIf`)
- **Features:** Adds or removes one user as site collection admin on one or many sites (pipeline or CSV input), skips sites that need no change, and returns the result and the admins after the change for each site.
- **Requirements:** PowerShell 7.4 or later (or Windows PowerShell 5.1), Microsoft.Online.SharePoint.PowerShell and the SharePoint Administrator role.
- **Documentation:** [SharePoint Site Admins](./SharePoint-Site-Admins/README.md)

### SharePoint Large Lists

Tools for reading SharePoint lists over the 5,000-item list view threshold.

- **Scripts:** `Get-MttListItem.ps1` (module-ready function; replaces `Get-LargeListItem.ps1`) and `Get-MttListItemCount.ps1` (item count of every list on a site)
- **Features:** Paged reads of every item, or only the items with one value in an indexed column, returned as objects you can export to CSV; warns before filtering on a column that isn't indexed.
- **Requirements:** PowerShell 7.4 or later, PnP.PowerShell 3.x and your own Entra app registration.
- **Documentation:** [SharePoint Large Lists](./SharePoint-Large-Lists/README.md)

### SharePoint Hidden Lists

Tools for finding the lists and libraries that don't show in Site contents.

- **Script:** `Get-MttHiddenList.ps1` (module-ready function; replaces the CSOM script in the 2019 post)
- **Features:** Every hidden list on a site or on every site you pipe in, with item count and system-list flags; `-ExcludeSystemList` shows only lists someone hid.
- **Requirements:** PowerShell 7.4 or later, PnP.PowerShell 3.x and your own Entra app registration.
- **Documentation:** [SharePoint Hidden Lists](./SharePoint-Hidden-Lists/README.md)

### SharePoint Classic Publishing

Tools for finding classic publishing sites before SharePoint Online blocks them on 1 March 2027.

- **Script:** `Get-MttClassicPublishingSite.ps1` (module-ready function)
- **Features:** Publishing infrastructure and publishing feature status plus blocked templates for a site collection and every subsite, returned as objects you can export to CSV.
- **Requirements:** PnP.PowerShell 3.x with your own Entra app, the SharePoint Administrator role and read access to each site.
- **Documentation:** [SharePoint Classic Publishing](./SharePoint-Classic-Publishing/README.md)

### SharePoint Agents (.agent files)

Tools for finding SharePoint and OneDrive agents saved as .agent files before they stop working after March 2027.

- **Script:** `Get-MttSharePointAgentFile.ps1` (module-ready function)
- **Features:** Every .agent file found by a `FileType:agent` search, tenant-wide or in one site, with author, dates and days since last change, returned as objects you can export to CSV.
- **Requirements:** PnP.PowerShell 3.x with your own Entra app and read access to the sites you want covered.
- **Documentation:** [SharePoint Agents](./SharePoint-Agents/README.md)

### SharePoint HTML Pages

Reports on SharePoint HTML pages and Dashboard (HTML) views, plus sample HTML pages to upload.

- **Scripts:** `Get-MttHtmlPage.ps1` and `Get-MttHtmlView.ps1` (module-ready functions); sample pages `mst-it-service-desk-help.html` and `mst-new-starter-first-30-days.html`
- **Features:** HTML pages per site with publish state, size, author and unique permissions, the Allow HTML files (HtmlPages feature) state, and every Dashboard view with item count and the columns its live data reads.
- **Requirements:** PowerShell 7.4 or later, PnP.PowerShell 3.x with your own Entra app, and read access to the site.
- **Documentation:** [SharePoint HTML Pages](./SharePoint-HTML-Pages/README.md)

### SharePoint Governance

Scripts for the MSTechTalk SharePoint governance series: a read-only runner that produces every governance report, the report functions it uses, and change scripts that plan first and change only with `-Apply`.

- **Scripts:** `Invoke-GovernanceReport.ps1` (read-only runner), `Get-MttSitePermission.ps1`, `Get-MttSiteOwner.ps1`, `Get-MttSharingSetting.ps1` and `Start-MttDagReport.ps1` (module-ready functions); change scripts `Remove-DirectUserGrant.ps1`, `Set-SiteSharing.ps1`, `Remove-AnyoneSharingLink.ps1` and `Set-SiteLockState.ps1`
- **Features:** Sites, sharing settings, baseline settings, storage, site permissions, owners and Anyone links saved as CSV files, with a per-site summary of what needs attention.
- **Requirements:** PowerShell 7.4 or later, SharePoint Online Management Shell, PnP.PowerShell 3.x with your own Entra app registration, Microsoft Graph optional.
- **Documentation:** [SharePoint Governance](./SharePoint-Governance/README.md)
- **Series:** [SharePoint governance: a complete plan in eight steps](https://mstechtalk.com/sharepoint-governance-plan-assessment/), [SharePoint site owners: find sites nobody can manage](https://mstechtalk.com/sharepoint-site-owners-report-policy/), [Control SharePoint site creation and site structure](https://mstechtalk.com/sharepoint-site-creation-governance/), [SharePoint permissions governance: groups, not people](https://mstechtalk.com/sharepoint-permissions-governance-direct-access/), [SharePoint external sharing governance: settings and links](https://mstechtalk.com/sharepoint-external-sharing-governance/), [Find SharePoint oversharing before Copilot does](https://mstechtalk.com/sharepoint-oversharing-copilot-data-access-governance/), [SharePoint site lifecycle: inactive sites and storage](https://mstechtalk.com/sharepoint-site-lifecycle-inactive-sites/), [A monthly SharePoint governance review in 30 minutes](https://mstechtalk.com/sharepoint-governance-monthly-review/)

### Microsoft Graph sharedWithMe Retirement

Tools for moving off the Graph file endpoints that stop returning data after November 2026.

- **Scripts:** `Find-MttDeprecatedGraphEndpoint.ps1` and `Get-MttRecentDocument.ps1` (module-ready functions; replace `Find-DeprecatedGraphEndpoint.ps1` and `Get-RecentDocumentBySearch.ps1`)
- **Features:** Finds old calls in your scripts, and lists recent documents with the Microsoft Search API.
- **Requirements:** Microsoft.Graph.Authentication for the Search API script.
- **Documentation:** [Microsoft Graph sharedWithMe Retirement](./Graph-SharedWithMe-Retirement/README.md)

### SharePoint OTP Retirement

Tools for giving external users access back after SharePoint one-time passcode retirement.

- **Script:** `New-GuestInvitation.ps1`
- **Features:** Creates the Entra B2B guest account an external user needs to open old specific people links.
- **Requirements:** Microsoft.Graph.Identity.SignIns and the `User.Invite.All` permission.
- **Documentation:** [SharePoint OTP Retirement](./SharePoint-OTP-Retirement/README.md)

## Getting Started

1. Open the folder for the script you want to use.
2. Read its README for prerequisites, permissions, installation instructions, and examples.
3. Review the PowerShell code before running it.
4. Test in a suitable environment before using it in production.

Requirements and permissions vary by script. Refer to each project's documentation.

## Important Notes

- Scripts are provided for educational and administrative purposes.
- Review the code and validate permissions before execution.
- Never commit passwords, access tokens, client secrets, or sensitive organizational data.
- Microsoft Graph APIs, permissions, licensing, and product capabilities may change over time.

## About the Author

**Adnan Amin** is a Microsoft MVP since 2015 and a Microsoft technology consultant with over 20 years of experience in Microsoft technologies.

Through [MSTechTalk](https://mstechtalk.com), he shares technical articles, implementation guidance, and practical resources covering Microsoft 365, SharePoint, Microsoft Teams, Power Platform, Microsoft Copilot, and AI agents.

- **Blog:** [MSTechTalk](https://mstechtalk.com)
- **GitHub:** [adnanamin](https://github.com/adnanamin)

### How these scripts are built

Every script is written, tested and published by Adnan Amin. Claude (Anthropic) assists with code review and testing. Each function is run on a demo tenant before it is published, and its help block records when it was last tested.

## Disclaimer

These scripts are provided as-is, without warranties. You are responsible for reviewing and testing them and for ensuring that their use complies with your organization's policies and security requirements.
