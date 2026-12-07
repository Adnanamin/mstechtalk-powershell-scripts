# SharePoint site lifecycle: lock and unlock sites

`Set-SiteLockState.ps1` locks or unlocks SharePoint sites: `ReadOnly` keeps the content readable but stops changes, `NoAccess` blocks the site, and `Unlock` returns it to normal. Use it for a site you are about to archive or delete, or to freeze a project site at the end of a project.

> **Warning:** this is a change script. With `-Apply` people lose edit access (`ReadOnly`) or all access (`NoAccess`) to the site. Run it without `-Apply` first and tell the site owners before you lock a site.

## Requirements

| | |
|---|---|
| **Module** | Microsoft.Online.SharePoint.PowerShell |
| **Sign-in** | `Connect-SPOService` to the admin URL (the script connects with `-AdminUrl`) |
| **Permissions** | SharePoint Administrator |

## How to run it

```powershell
# Plan only: writes the plan CSV and changes nothing
.\Set-SiteLockState.ps1 -AdminUrl https://contoso-admin.sharepoint.com -SiteUrl https://contoso.sharepoint.com/sites/OldProject -LockState ReadOnly
# Apply, asking to confirm each site
.\Set-SiteLockState.ps1 -AdminUrl https://contoso-admin.sharepoint.com -SiteUrl https://contoso.sharepoint.com/sites/OldProject -LockState ReadOnly -Apply
```

To undo, run it with `-LockState Unlock -Apply`. Find inactive sites first with `Get-MttSite` ([SharePoint-Site-Inventory](../SharePoint-Site-Inventory/)) and check storage with `Get-MttSiteStorage` ([SharePoint-Site-and-Tenant-Storage](../SharePoint-Site-and-Tenant-Storage/)).

Tested in plan mode (no `-Apply`) on 6 December 2026 on the author's demo tenant.

## Blog post

[SharePoint site lifecycle: inactive sites and storage](https://mstechtalk.com/sharepoint-site-lifecycle-inactive-sites/)
