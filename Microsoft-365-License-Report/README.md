# Microsoft 365 license report

Two read-only report functions that show which Microsoft 365 licenses nobody is using, and which licensed users haven't signed in for a while, for the planned **MSTechTalk.M365** module (see [CONVENTIONS.md](../CONVENTIONS.md)). Run them before a renewal. They don't sign in and don't write files: you connect with `Connect-MgGraph` first and pipe the result to `Export-Csv`.

| Script | What it does |
|---|---|
| `Get-MttLicenseUsage.ps1` | One row per license product with purchased, assigned and unassigned counts |
| `Get-MttUserLicense.ps1` | One row per user and license, with the last successful sign-in and a status |
| `Connect-GraphWithCode.ps1` | Optional sign-in helper, for PCs where the `Connect-MgGraph` window doesn't work (see below) |

Blog post: [Microsoft 365 license report with PowerShell](https://mstechtalk.com/microsoft-365-license-report-powershell/)

## Requirements

| | |
|---|---|
| **Requires** | Graph |
| **PowerShell** | 7.4 or later |
| **Modules** | Microsoft.Graph.Users and Microsoft.Graph.Identity.DirectoryManagement 2.x |
| **Level** | `Get-MttLicenseUsage`: Tenant. `Get-MttUserLicense`: Tenant, User |

| Function | Delegated scopes | Licence |
|---|---|---|
| `Get-MttLicenseUsage` | `Organization.Read.All` | None |
| `Get-MttUserLicense` | `User.Read.All`, `Organization.Read.All`, `AuditLog.Read.All` | Microsoft Entra ID P1 or P2 for the last sign-in |

```powershell
Install-Module Microsoft.Graph.Users, Microsoft.Graph.Identity.DirectoryManagement -Scope CurrentUser
```

If `Install-Module` still asks for administrator rights, save the modules to a folder and load them from there:

```powershell
New-Item -ItemType Directory -Path C:\Temp\GraphModules -Force
Save-Module Microsoft.Graph.Users, Microsoft.Graph.Identity.DirectoryManagement -Path C:\Temp\GraphModules
$env:PSModulePath = "C:\Temp\GraphModules;$env:PSModulePath"
```

## Get-MttLicenseUsage

```powershell
Connect-MgGraph -Scopes Organization.Read.All
. .\Get-MttLicenseUsage.ps1
Get-MttLicenseUsage | Export-Csv .\LicenseUsage.csv -NoTypeInformation -Encoding UTF8
```

| Parameter | Description |
|---|---|
| `-SkuPartNumber` | Only these products, for example `SPE_E5`. Wildcards allowed. Default: all products. |

One `MSTechTalk.LicenseUsage` object per product:

| Property | Description |
|---|---|
| `SkuPartNumber` | Product name in Microsoft Graph |
| `CapabilityStatus` | Status of the product, such as `Enabled` or `Suspended` |
| `Purchased` | Licenses in the subscription |
| `Assigned` | Licenses assigned to users |
| `Unassigned` | `Purchased` minus `Assigned` |
| `SkuId` | Product ID |

## Get-MttUserLicense

```powershell
Connect-MgGraph -Scopes User.Read.All, Organization.Read.All, AuditLog.Read.All
. .\Get-MttUserLicense.ps1
Get-MttUserLicense | Export-Csv .\UserLicenses.csv -NoTypeInformation -Encoding UTF8
```

Users with no successful sign-in in the last 60 days, and one user:

```powershell
Get-MttUserLicense -Days 60 | Where-Object Status -ne 'Active'
Get-MttUserLicense -User megan@contoso.com
```

| Parameter | Description |
|---|---|
| `-User` | One user, by user principal name. Default: all users. |
| `-Days` | A user with no successful sign-in in this number of days is `Inactive`. Default: 90. |
| `-SkuPartNumber` | Only these licenses. Wildcards allowed. Default: all licenses. |

One `MSTechTalk.UserLicense` object per user and license:

| Property | Description |
|---|---|
| `UserPrincipalName`, `DisplayName` | The user |
| `License` | Product name, or the product ID when the product is no longer in the tenant |
| `AssignedBy` | `Direct`, `Group` or `Direct + Group` |
| `AccountEnabled` | `False` when sign-in is blocked |
| `LastSignIn` | Last successful sign-in |
| `DaysInactive` | Days since the last successful sign-in |
| `Status` | `Active`, `Inactive`, `No sign-in found` or `Account disabled` |
| `SkuId` | Product ID |

On the MST demo tenant the functions returned 14 products and 36 user license rows in under 2 seconds (30 December 2026, Microsoft Graph PowerShell 2.42.0).

## If Connect-MgGraph doesn't work

Use the helper when `Connect-MgGraph` stops with "User canceled authentication", or when `-UseDeviceCode` signs in but the next command fails with "Object reference not set to an instance of an object". It shows a code to enter in the browser and connects with the token. The token stays in memory.

```powershell
.\Connect-GraphWithCode.ps1 -Tenant contoso.onmicrosoft.com -Scope User.Read.All, Organization.Read.All, AuditLog.Read.All
```

> **Consent page on the first run.** Leave **Consent on behalf of your organization** unticked if you only want the consent for yourself.

## Important notes

- `No sign-in found` isn't proof that an account is unused. Microsoft records the last successful sign-in only from 1 December 2023, and the date can be up to 24 hours behind.
- Free and trial products can show 10,000 licenses or more, so don't add up the `Unassigned` column.
- Check shared mailboxes and service accounts before you remove a license.
- The CSV lists users from your tenant. Store it according to your policies.

## Author

Adnan Amin, [MSTechTalk](https://mstechtalk.com)
