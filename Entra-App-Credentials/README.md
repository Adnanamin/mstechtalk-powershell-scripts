# Entra app credentials

One read-only report function that lists the client secrets and certificates on every app in a Microsoft Entra tenant, for the planned **MSTechTalk.M365** module (see [CONVENTIONS.md](../CONVENTIONS.md)). Run it to find apps that still sign in with a client secret, secrets with a very long life, and credentials that are about to expire. It doesn't sign in and doesn't write files: you connect with `Connect-MgGraph` first and pipe the result to `Export-Csv`.

| Function | What it returns |
|---|---|
| `Get-MttAppCredential.ps1` | One row per client secret, certificate and SAML signing certificate, from app registrations and enterprise apps, with the end date, days left, owners and (optional) last use |

Blog post: [Entra app client secrets: find them all with PowerShell](https://mstechtalk.com/entra-app-client-secrets-report/)

## Requirements

| | |
|---|---|
| **Requires** | Graph |
| **PowerShell** | 7.4 or later |
| **Module** | Microsoft.Graph.Authentication 2.x (tested with 2.42.0) |
| **Level** | Tenant |
| **Delegated scopes** | `Application.Read.All`, plus `AuditLog.Read.All` for `-IncludeLastUsed` |

```powershell
Install-Module Microsoft.Graph.Authentication -Scope CurrentUser
```

## How to run it

```powershell
$Tenant = "mstalk.onmicrosoft.com"  # Replace with your own

Connect-MgGraph -TenantId $Tenant -Scopes Application.Read.All, AuditLog.Read.All
. .\Get-MttAppCredential.ps1
Get-MttAppCredential -IncludeLastUsed | Export-Csv .\AppCredentials.csv -NoTypeInformation -Encoding UTF8
```

Only the client secrets that still work:

```powershell
Get-MttAppCredential | Where-Object { $_.CredentialType -eq 'Client secret' -and $_.Status -ne 'Expired' }
```

Totals by type and status:

```powershell
Get-MttAppCredential | Group-Object Source, CredentialType, Status -NoElement
```

| Parameter | Description |
|---|---|
| `-DisplayName` | Filter on the app's display name. Wildcards allowed. Default: all apps. |
| `-WarningDays` | A credential that ends within this number of days gets the status `Expires soon`. Default: 30. |
| `-IncludeLastUsed` | Adds the last sign-in date of each credential. Uses a Microsoft Graph beta report. If the report can't be read, the function warns and continues. |

## Output

One `MSTechTalk.AppCredential` object per credential:

| Property | Description |
|---|---|
| `AppDisplayName` | App name |
| `AppId` | Application (client) ID |
| `Source` | `App registration` or `Enterprise app` |
| `CredentialType` | `Client secret`, `Certificate` or `SAML signing certificate` |
| `CredentialName` | Description given to the secret or certificate |
| `StartDate`, `EndDate` | Dates in UTC |
| `DaysLeft` | Days until the end date. Negative when it has expired |
| `LifetimeDays` | Days between the start and end date |
| `Status` | `Valid`, `Expires soon`, `Expired` or `No end date` |
| `LastUsed` | Last sign-in with this credential in UTC, only with `-IncludeLastUsed` |
| `OwnerCount`, `Owners` | Owners of the app registration. Empty for enterprise apps |
| `KeyId` | ID of the credential |

On the MST tenant the function found 18 credentials on 12 apps in 4.2 seconds.

## Important notes

- The secret value can't be read from Entra, and the function doesn't return the hint (first characters) either.
- An empty `LastUsed` doesn't prove that a secret is unused. In the test, one app that is in use had no date. Ask the app owner before you delete a secret.
- **SharePoint Online Client Extensibility Web Application Principal** is managed by SharePoint. [According to Microsoft Learn](https://learn.microsoft.com/en-us/sharepoint/dev/spfx/use-aadhttpclient), changing it directly in the Entra admin center is not supported.
- Microsoft's own enterprise apps and managed identities are not included.
- The CSV lists app names, IDs and owners from your tenant. Store it according to your policies.

## Author

Adnan Amin, [MSTechTalk](https://mstechtalk.com)
