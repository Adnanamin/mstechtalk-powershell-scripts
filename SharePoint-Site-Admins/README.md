# SharePoint site collection admins

`Set-SiteCollectionAdmin.ps1` adds or removes a site collection admin on one or more SharePoint Online sites with `Set-SPOUser`. For each site it reads the current admins, skips sites where nothing needs to change, makes the change and returns one row per site with the result and the admins after the change.

It is a change script (plain `Verb-Noun.ps1`, standalone). Run it with `-WhatIf` first: it then only reports what it would change.

## Requirements

| | |
|---|---|
| **Requires** | SPO |
| **Level** | Site |
| **PowerShell** | 7.4 or later, or Windows PowerShell 5.1 |
| **Module** | Microsoft.Online.SharePoint.PowerShell (tested with 16.0.27814) |
| **Sign-in** | `Connect-SPOService` to your tenant admin URL |
| **Permissions** | SharePoint Administrator |

In PowerShell 7 on Windows, load the module first with `Import-Module Microsoft.Online.SharePoint.PowerShell`.

## How to run it

```powershell
$admin = 'https://contoso-admin.sharepoint.com'
$site  = 'https://contoso.sharepoint.com/sites/HR'
Connect-SPOService -Url $admin

# See what would change
.\Set-SiteCollectionAdmin.ps1 -SiteUrl $site `
    -User 'megan@contoso.com' -WhatIf

# Add, then remove
.\Set-SiteCollectionAdmin.ps1 -SiteUrl $site `
    -User 'megan@contoso.com'
.\Set-SiteCollectionAdmin.ps1 -SiteUrl $site `
    -User 'megan@contoso.com' -Remove
```

Many sites at once, from a CSV with a `Url` column:

```powershell
Import-Csv .\sites.csv |
    .\Set-SiteCollectionAdmin.ps1 -User 'megan@contoso.com' |
    Export-Csv .\AdminChanges.csv -NoTypeInformation
```

## Output columns

`SiteUrl`, `User`, `Action`, `Result`, `AdminsAfter`

`Result` is `Done`, `No change needed`, `WhatIf: would change` or `Failed: <message>`.

Tested on 22 December 2026 on two sites (add, then remove) with PowerShell 7.6.11 and SPO module 16.0.27814.

Blog post: [Set-SPOUser: add a site collection admin with PowerShell](https://mstechtalk.com/setting-sharepoint-online-site-collection-administrator-with-powershell/)
