# Entra app permissions

One read-only report function that lists the permissions granted to every non-Microsoft enterprise app in a Microsoft Entra tenant, for the planned **MSTechTalk.M365** module (see [CONVENTIONS.md](../CONVENTIONS.md)). Run it before you connect an AI tool such as Gemini Enterprise to Microsoft 365, or to find old migration and reporting apps that still hold broad access. It doesn't sign in and doesn't write files: you connect with `Connect-MgGraph` first and pipe the result to `Export-Csv`.

| Function | What it returns |
|---|---|
| `Get-MttEnterpriseAppPermission.ps1` | One row per granted permission per enterprise app: application permissions (app role assignments) and delegated permissions (OAuth2 grants), with a watch-list flag for mail, files, sites and Teams message permissions |

Blog post: [What can Gemini Enterprise do in your Microsoft 365 tenant?](https://mstechtalk.com/gemini-enterprise-microsoft-365-permissions/)

## Requirements

| | |
|---|---|
| **Requires** | Graph |
| **PowerShell** | 7.4 or later |
| **Module** | Microsoft.Graph.Applications 2.x (tested with 2.42.0) |
| **Level** | Tenant |
| **Delegated scopes** | `Application.Read.All`, `Directory.Read.All` |
| **Role** | Cloud Application Administrator or Application Administrator, per Microsoft Learn's [review permissions](https://learn.microsoft.com/entra/identity/enterprise-apps/manage-application-permissions) page |

```powershell
Install-Module Microsoft.Graph.Applications -Scope CurrentUser
```

If an older Microsoft Graph version is installed for all users on the PC, `Install-Module -Scope CurrentUser` can still ask for administrator rights. In that case save the module to a folder and load it from there:

```powershell
Save-Module Microsoft.Graph.Applications -Path C:\PSModules
$env:PSModulePath = 'C:\PSModules;' + $env:PSModulePath
```

## How to run it

```powershell
Connect-MgGraph -Scopes Application.Read.All, Directory.Read.All
. .\Get-MttEnterpriseAppPermission.ps1
Get-MttEnterpriseAppPermission | Where-Object OnWatchList | Export-Csv .\AppPermissions.csv -NoTypeInformation -Encoding UTF8
```

One app, for example an AI tool's app registration:

```powershell
Get-MttEnterpriseAppPermission -DisplayName '*Gemini*'
```

> **Consent prompt on the first run.** `Connect-MgGraph` asks you to consent to the scopes for Microsoft Graph Command Line Tools. For an admin, **Consent on behalf of your organization** is ticked by default. Untick it if you only want the consent for yourself.

| Parameter | Description |
|---|---|
| `-DisplayName` | Filter on the app's display name. Wildcards allowed. Default: all apps. |
| `-WatchList` | Permissions to flag in `OnWatchList`. Default: Mail.Read, Mail.ReadWrite, Mail.Send, Calendars.ReadWrite, MailboxSettings.ReadWrite, Sites.FullControl.All, Sites.ReadWrite.All, Sites.Manage.All, Sites.Selected, Files.ReadWrite.All, AllSites.FullControl, AllSites.Write, ChannelMessage.Send, ChatMessage.Send. |
| `-IncludeMicrosoftApps` | Include Microsoft first-party apps (slow on large tenants). |

## Output

One `MSTechTalk.EnterpriseAppPermission` object per permission:

| Property | Description |
|---|---|
| `AppDisplayName` | Enterprise app name |
| `AppId` | Application (client) ID |
| `PermissionType` | `Application` (no user signs in) or `Delegated` (acts as the signed-in user) |
| `Resource` | The API the permission is for, such as Microsoft Graph or Office 365 SharePoint Online |
| `Permission` | Permission name, such as `Sites.FullControl.All` |
| `ConsentType` | `Admin (application)`, `All users (admin)` or `Single user` |
| `OnWatchList` | `True` when the permission is on the watch list |

On the MST demo tenant the function read 33 apps and returned 335 permission rows in 17 seconds. 38 rows across 14 apps were on the watch list, mostly migration, backup and reporting tools with `Sites.FullControl.All`.

## Important notes

- Application permissions apply to the whole tenant. Delegated permissions are limited to what the signed-in user can reach.
- The report shows that an app has `Sites.Selected`, not which sites it was given. Use `Get-PnPAzureADAppSitePermission` on the sites you care about.
- Permissions granted through Exchange Online RBAC for Applications don't appear in Entra and are not in this report.
- A delegated grant made by a single user appears once per user.
- The CSV lists app names and IDs from your tenant. Store it according to your policies.

## Author

Adnan Amin, [MSTechTalk](https://mstechtalk.com)
